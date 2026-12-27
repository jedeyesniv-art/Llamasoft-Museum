# The online high scores' server

A Cloudflare Worker (`worker.js`) over a D1 database (`schema.sql`); the launcher's side is `src/scores_online.cpp`.
What it takes and answers is at the top of `worker.js`; what is kept about a player is in its `ABOUT` text, shown at `/`.

- `boards.js`: the boards it takes, made by `make_boards.py` from the launcher's own list. A new game or board: run it, then
  deploy again.
- `names.js`: names that are refused.
- `local.mjs`: the same server on this PC. `node server/scores/local.mjs 8787`, then
  `llamasoft.exe --scores=http://127.0.0.1:8787`.
- Tests: `python -I tools/scores_online_check.py` (in the smoke run: `scores_online`).

## Putting it up (once)

A Cloudflare account (the free plan), then in this folder:

    npx wrangler login
    npx wrangler d1 create llamasoft-museum-scores        (its database_id goes into wrangler.toml)
    npx wrangler d1 execute llamasoft-museum-scores --remote --file=schema.sql
    npx wrangler secret put ADMIN_KEY                     (a long random word; also in userdata\scores_admin.txt)
    npx wrangler deploy                                   (says the address)

The address goes into `src/collection.h` (`kScores`): until then the launcher shows nothing of it. Later changes:
`npx wrangler deploy` alone.

## Looking after it

`python -I tools/scores_admin.py recent`, and `rename`, `remove`, `block`, `delete` (its top says how). A player deletes
their own scores in the launcher.
