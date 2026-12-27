// test.mjs - the scores server's checks (worker.js over local.mjs's database):  node server/scores/test.mjs
import worker from './worker.js';
import { d1 } from './local.mjs';
import { goodName } from './names.js';

let wrong = 0;
const is = (what, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) wrong++, console.log('WRONG', what, '\n  got ', JSON.stringify(got), '\n  want', JSON.stringify(want));
  else console.log('ok   ', what);
};
let env = { DB: d1(), ADMIN_KEY: 'secret' };
const call = async (method, path, body, head = {}) => {
  const a = await worker.fetch(new Request('https://x' + path, { method, body, headers: head }), env, { waitUntil() {} });
  return [a.status, await a.text()];
};
const A = 'a'.repeat(32), B = 'b'.repeat(32), C = 'c'.repeat(32);
const post = (key, name, ...s) => call('POST', '/v1/scores', `player\t${key}\t${name}\n` + s.map((x) => 'score\t' + x.join('\t') + '\n').join(''));
const board = async (g) => (await call('GET', '/v1/game?g=' + g))[1].trim().split('\n').filter(Boolean).map((l) => l.split('\t')).map((f) => [f[0], +f[1], f[4]]);
const admin = (line, key = 'secret') => call('POST', '/v1/admin', line, { authorization: 'Bearer ' + key });
const G = 'gridrunner:c64:enhanced', M = '3d_labyrinth:vic20:enhanced:maze 4', T = 1798300000;

is('a score taken', await post(A, 'Ann', [G, 2600, T, 'gridrunner_c64_native']), [200, 'ok\t1\n']);
await post(B, 'Bo', [G, 9000, T], [M, 50, T]);
await post(A, 'Ann', [M, 95, T]);
is('the most first', await board('gridrunner'), [[G, 9000, 'Bo'], [G, 2600, 'Ann']]);
is('a time: the least first', await board('3d_labyrinth'), [[M, 50, 'Bo'], [M, 95, 'Ann']]);
await post(A, 'Ann', [G, 100, T], [M, 200, T]);
is('a worse one changes nothing', [await board('gridrunner'), await board('3d_labyrinth')], [[[G, 9000, 'Bo'], [G, 2600, 'Ann']], [[M, 50, 'Bo'], [M, 95, 'Ann']]]);
await post(A, 'Annie', [G, 10000, T], [M, 40, T]);
is('a better one does, and the new name is on all', [await board('gridrunner'), await board('3d_labyrinth')], [[[G, 10000, 'Annie'], [G, 9000, 'Bo']], [[M, 40, 'Annie'], [M, 50, 'Bo']]]);
is('two games in one', (await board('gridrunner,3d_labyrinth')).length, 4);
is('refused: no such board, too many points, none', await post(A, 'Annie', ['nothing:c64:enhanced', 5, T], [G, 99999999, T], [G, 0, T], [G, '1e3', T], ['toString', 5, T]),
   [200, 'ok\t0\nrefused\tnothing:c64:enhanced\tboard\n' + `refused\t${G}\tscore\n`.repeat(3) + 'refused\ttoString\tboard\n']);
is('a key that is none', (await post('xyz', 'Ann'))[0], 400);
is('a name that will not do', (await post(C, 'f.u.c.k'))[0], 422);
is('nobody new from it', (await admin('players'))[1].trim().split('\n').length, 2);
is('names', ['Yak', 'JEDEYESNIV', 'Dick', 'Scunthorpe', 'Hitchcock', 'n1gger', 'a b', ' a', '', '---', '<b>', 'x'.repeat(17), 'Essex'].map(goodName),
   [true, true, false, true, true, false, true, false, false, false, false, false, true]);
is('SQL in a game name', (await call('GET', "/v1/game?g=a'--"))[0], 400);
is('too long', (await call('POST', '/v1/scores', 'x'.repeat(70000)))[0], 413);
const id = (await admin('players'))[1].split('\n').find((l) => l.includes('Bo')).split('\t')[0];
is('the key itself is never shown', (await call('GET', '/v1/game?g=gridrunner'))[1].includes(B), false);
is('admin: a wrong key', (await admin('players', 'x'))[0], 404);
is('admin: blocked is not shown', [await admin('block\t' + id), await board('gridrunner')], [[200, 'ok\tblock\tBo\n'], [[G, 10000, 'Annie']]]);
is('blocked can not send', (await post(B, 'Bo', [G, 9999, T]))[0], 403);
await call('POST', '/v1/forget', 'player\t' + B);
is('nor by being forgotten first', (await post(B, 'Bo', [G, 9999, T]))[0], 403);
await call('POST', '/v1/forget', 'player\t' + A);
is('forgotten', [await board('gridrunner'), (await admin('players'))[1].includes('Annie')], [[], false]);
let last; for (let i = 0; i < 301; i++) last = await post(C, 'Cy', [G, 5 + i, T]);
is('300 a day', last[0], 429);
is('fifty shown', await (async () => { for (let i = 0; i < 60; i++) await post(i.toString(16).padStart(32, '0'), 'P' + i, [G, 1000 + i, T]); const b = await board('gridrunner'); return [b.length, b[0][1], b[49][1]]; })(), [50, 1059, 1010]);
const many = Array.from({ length: 400 }, (_, i) => [G, i + 1, T]);
is('400 lines in one', await post('d'.repeat(32), 'Di', ...many), [200, 'ok\t400\n']);
env = { DB: { prepare() { throw new Error('(a test: the database away)'); } } };
is('the database away', (await call('GET', '/v1/game?g=gridrunner'))[0], 503);
is('admin off without its key', (await admin('players'))[0], 404);
console.log(wrong + ' wrong');
process.exit(wrong ? 1 : 0);
