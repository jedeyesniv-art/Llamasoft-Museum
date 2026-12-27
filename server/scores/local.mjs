// local.mjs - the scores server on this PC, for tests and for trying things: worker.js itself, over node:sqlite dressed as D1.
//   node server/scores/local.mjs [port 8787] [database file]     then: llamasoft --scores=http://127.0.0.1:8787
import { DatabaseSync } from 'node:sqlite';
import http from 'node:http';
import fs from 'node:fs';
import { pathToFileURL } from 'node:url';
import worker from './worker.js';

export function d1(file = ':memory:') {
  const db = new DatabaseSync(file);
  db.exec(fs.readFileSync(new URL('./schema.sql', import.meta.url), 'utf8'));
  const statement = (sql, args = []) => ({
    bind: (...a) => statement(sql, a),
    first: async () => db.prepare(sql).get(...args) ?? null,
    all: async () => ({ results: db.prepare(sql).all(...args) }),
    run: async () => db.prepare(sql).run(...args),
    now: () => db.prepare(sql).run(...args),
  });
  return {
    prepare: (sql) => statement(sql),
    batch: async (list) => {   // (D1's is one transaction)
      db.exec('BEGIN');
      try { for (const s of list) s.now(); db.exec('COMMIT'); } catch (e) { db.exec('ROLLBACK'); throw e; }
    },
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const env = { DB: d1(process.argv[3]), ADMIN_KEY: 'local' }, port = Number(process.argv[2] || 8787);
  http.createServer(async (q, r) => {
    const parts = [];
    for await (const c of q) parts.push(c);
    const a = await worker.fetch(new Request('http://127.0.0.1:' + port + q.url, {
      method: q.method, headers: q.headers, body: parts.length ? Buffer.concat(parts) : undefined }), env, { waitUntil() {} });
    r.writeHead(a.status, Object.fromEntries(a.headers));
    r.end(Buffer.from(await a.arrayBuffer()));
    console.log(q.method, q.url, a.status);
  }).listen(port, '127.0.0.1', () => console.log('the scores server: http://127.0.0.1:' + port));
}
