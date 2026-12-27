// worker.js - the online high scores (a Cloudflare Worker over a D1 database; README.md). Everything is lines of
// tab-separated text: the launcher (src/scores_online.cpp) needs no more.
//
//   GET  /v1/game?g=gridrunner[,another]   the best 50 of each of their boards:
//                                          board <tab> score <tab> time <tab> player's public id <tab> name
//   POST /v1/scores   player <tab> key <tab> name                          first line
//                     score <tab> board <tab> score <tab> time <tab> version   ... up to 400
//                     -> "ok <tab> taken", then "refused <tab> board <tab> why" for each that was not
//   POST /v1/forget   player <tab> key      -> everything of that player's is gone
//   POST /v1/admin    (Authorization: Bearer ADMIN_KEY) a command; tools/scores_admin.py
//   GET  /            what is kept, in words
//
// A player is a random key the launcher made; we keep its SHA-256 alone, and show the first 12 letters of that.
import BOARDS from './boards.js';
import { goodName } from './names.js';

const SHOWN = 50, LINES = 400, BODY = 65536, POSTS_A_DAY = 300, NEW_A_DAY = 1000, CACHE = 30;

const ABOUT = `Llamasoft Museum - online high scores

Nothing is sent here unless you turn online high scores on. What is kept then: the name you chose, a random number
your copy made up to know its own scores by (scrambled), and for each board your best score, when it was played and
the version of the game. Names and scores are shown to everyone. No email address, no account; this service keeps no
network addresses.

To remove all of it: "Delete my online scores" in the launcher's online high scores page.
`;

const text = (body, status = 200, head = {}) =>
  new Response(body, { status, headers: { 'content-type': 'text/plain; charset=utf-8', 'x-content-type-options': 'nosniff', ...head } });
const today = () => Math.floor(Date.now() / 86400000);
async function sha256(s) {
  const b = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s)));
  return [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
}
async function body(req) {   // its lines, or null: too long
  if (Number(req.headers.get('content-length') || 0) > BODY) return null;
  const s = await req.text();
  return s.length > BODY ? null : s.split('\n').map((l) => l.replace(/\r$/, '').split('\t'));
}
const goodKey = (k) => /^[0-9a-f]{32,64}$/.test(k || '');

async function game(req, env, url, ctx) {
  const games = [...new Set((url.searchParams.get('g') || '').split(','))].sort();
  if (!games.length || games.length > 4 || !games.every((g) => /^[a-z0-9_]{1,40}$/.test(g))) return text('game?\n', 400);
  const cache = globalThis.caches?.default;   // (none in the tests)
  const key = new Request(url.origin + '/v1/game?g=' + games.join(','));
  const had = cache && await cache.match(key);
  if (had) return had;
  const { results } = await env.DB.prepare(
    `SELECT board, score, time, id, name FROM (
       SELECT s.board, s.score, s.time, s.rank, substr(p.id, 1, 12) AS id, p.name,
              ROW_NUMBER() OVER (PARTITION BY s.board ORDER BY s.rank DESC, s.time) AS n
       FROM scores s JOIN players p ON p.id = s.player
       WHERE s.game IN (${games.map(() => '?').join(',')}) AND p.blocked = 0)
     WHERE n <= ${SHOWN} ORDER BY board, n`).bind(...games).all();
  const answer = text(results.map((r) => [r.board, r.score, r.time, r.id, r.name].join('\t') + '\n').join(''), 200,
                      { 'cache-control': 'public, max-age=' + CACHE });
  if (cache) ctx.waitUntil(cache.put(key, answer.clone()));
  return answer;
}

async function take(req, env, ctx) {
  const lines = await body(req);
  if (!lines) return text('too long\n', 413);
  const [what, key, name] = lines.shift();
  if (what !== 'player' || !goodKey(key)) return text('player?\n', 400);
  if (!goodName(name || '')) return text('name\n', 422);
  const rows = lines.filter((l) => l[0] === 'score');
  if (rows.length > LINES) return text('too many\n', 413);
  const id = await sha256(key), day = today(), now = Math.floor(Date.now() / 1000);

  const was = await env.DB.prepare('SELECT blocked, day, posts FROM players WHERE id = ?').bind(id).first();
  if (was?.blocked) return text('blocked\n', 403);
  if (was && was.day === day && was.posts >= POSTS_A_DAY) return text('too often\n', 429);
  if (!was && (await env.DB.prepare('SELECT COUNT(*) AS n FROM players WHERE created = ?').bind(day).first()).n >= NEW_A_DAY)
    return text('too many players\n', 429);

  const good = [], refused = [];
  for (const [, board, score, time, version] of rows) {
    const rule = Object.hasOwn(BOARDS, board) ? BOARDS[board] : null;   // [the least is the best, the most possible]
    const n = /^\d{1,12}$/.test(score || '') ? Number(score) : 0;
    if (!rule) refused.push([board, 'board']);
    else if (n < 1 || n > rule[1]) refused.push([board, 'score']);
    else {
      let t = /^\d{1,12}$/.test(time || '') ? Number(time) : now;
      if (t < 1167609600 || t > now) t = now;   // (a clock that is wrong)
      good.push({ b: board, g: board.split(':')[0], s: n, r: rule[0] ? -n : n, t, v: /^\w{1,40}$/.test(version || '') ? version : '' });
    }
  }
  const work = [env.DB.prepare(
    `INSERT INTO players (id, name, created, day, posts) VALUES (?1, ?2, ?3, ?3, 1)
     ON CONFLICT (id) DO UPDATE SET name = ?2, posts = CASE WHEN day = ?3 THEN posts + 1 ELSE 1 END, day = ?3`).bind(id, name, day)];
  if (good.length)   // (one statement however many: the free plan counts them. A better one only.)
    work.push(env.DB.prepare(
      `INSERT INTO scores (board, player, game, score, rank, time, version)
       SELECT j.value ->> 'b', ?1, j.value ->> 'g', j.value ->> 's', j.value ->> 'r', j.value ->> 't', j.value ->> 'v'
       FROM json_each(?2) AS j WHERE true
       ON CONFLICT (board, player) DO UPDATE SET score = excluded.score, rank = excluded.rank, time = excluded.time, version = excluded.version
       WHERE excluded.rank > scores.rank`).bind(id, JSON.stringify(good)));
  await env.DB.batch(work);
  const cache = globalThis.caches?.default;   // (so that a new score shows at once, near its player)
  if (cache) for (const g of new Set(good.map((x) => x.g))) ctx.waitUntil(cache.delete(new URL(req.url).origin + '/v1/game?g=' + g));
  return text(`ok\t${good.length}\n` + refused.map(([b, why]) => `refused\t${String(b).slice(0, 80)}\t${why}\n`).join(''));
}

const wipe = (env, id, blocked) => env.DB.batch([   // (a blocked player's row stays, nameless: else forgetting would unblock)
  env.DB.prepare('DELETE FROM scores WHERE player = ?').bind(id),
  blocked ? env.DB.prepare("UPDATE players SET name = '-' WHERE id = ?").bind(id) : env.DB.prepare('DELETE FROM players WHERE id = ?').bind(id)]);

async function forget(req, env) {
  const lines = await body(req);
  if (!lines || lines[0][0] !== 'player' || !goodKey(lines[0][1])) return text('player?\n', 400);
  const id = await sha256(lines[0][1]);
  const was = await env.DB.prepare('SELECT blocked FROM players WHERE id = ?').bind(id).first();
  if (was) await wipe(env, id, was.blocked);
  return text('ok\n');
}

async function admin(req, env) {
  const said = (req.headers.get('authorization') || '').replace(/^Bearer /, '');
  if (!env.ADMIN_KEY || await sha256(said) !== await sha256(env.ADMIN_KEY)) return text('no\n', 404);
  const [cmd, who, more] = (await body(req))?.[0] || [];
  const tsv = (rows) => text(rows.map((r) => Object.values(r).join('\t') + '\n').join('') || 'none\n');
  if (cmd === 'recent')
    return tsv((await env.DB.prepare(`SELECT substr(p.id, 1, 12), p.name, p.blocked, s.board, s.score, s.time FROM scores s
      JOIN players p ON p.id = s.player ORDER BY s.time DESC LIMIT 100`).all()).results);
  if (cmd === 'players')
    return tsv((await env.DB.prepare(`SELECT substr(id, 1, 12), name, blocked, created, day, posts FROM players ORDER BY day DESC, created DESC LIMIT 200`).all()).results);
  if (!/^[0-9a-f]{12}$/.test(who || '')) return text('recent | players | block / unblock / delete ID | rename ID NAME | remove ID BOARD\n', 400);
  const found = (await env.DB.prepare('SELECT id, name, blocked FROM players WHERE substr(id, 1, 12) = ?').bind(who).all()).results;
  if (found.length !== 1) return text('no such player\n', 404);
  const p = found[0], run = (sql, ...a) => env.DB.prepare(sql).bind(...a).run();
  if (cmd === 'block' || cmd === 'unblock') await run('UPDATE players SET blocked = ? WHERE id = ?', cmd === 'block' ? 1 : 0, p.id);
  else if (cmd === 'delete') await wipe(env, p.id, p.blocked);
  else if (cmd === 'rename' && more) await run('UPDATE players SET name = ? WHERE id = ?', more.slice(0, 16), p.id);
  else if (cmd === 'remove' && more) await run('DELETE FROM scores WHERE player = ? AND board = ?', p.id, more);
  else return text('what?\n', 400);
  return text(`ok\t${cmd}\t${p.name}\n`);
}

export default {
  async fetch(req, env, ctx) {
    const url = new URL(req.url), at = req.method + ' ' + url.pathname;
    try {
      if (at === 'GET /v1/game') return await game(req, env, url, ctx);
      if (at === 'POST /v1/scores') return await take(req, env, ctx);
      if (at === 'POST /v1/forget') return await forget(req, env);
      if (at === 'POST /v1/admin') return await admin(req, env);
      if (at === 'GET /') return text(ABOUT);
      return text('not here\n', 404);
    } catch (e) {
      console.error(String(e));   // (the free plan's daily limit reached, among others)
      return text('trouble\n', 503);
    }
  },
};
