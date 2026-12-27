-- The online high scores' database (Cloudflare D1: SQLite). Made once: README.md.
CREATE TABLE IF NOT EXISTS players (
  id      TEXT PRIMARY KEY,          -- SHA-256 of the key the launcher made for itself: the key is never kept
  name    TEXT NOT NULL,
  created INTEGER NOT NULL,          -- the day (days since 1970)
  day     INTEGER NOT NULL,          -- the last day it sent something, and how often that day
  posts   INTEGER NOT NULL,
  blocked INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS players_created ON players (created);
CREATE TABLE IF NOT EXISTS scores (  -- each player's best on each board
  board   TEXT NOT NULL,
  player  TEXT NOT NULL,
  game    TEXT NOT NULL,             -- the board's first part
  score   INTEGER NOT NULL,
  rank    INTEGER NOT NULL,          -- the score, or less than 0 where the least is the best (a time)
  time    INTEGER NOT NULL,          -- when it was played (unix)
  version TEXT NOT NULL,             -- of the game: "gridrunner_c64_native"
  PRIMARY KEY (board, player)
) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS scores_game ON scores (game, board, rank DESC, time);
CREATE INDEX IF NOT EXISTS scores_player ON scores (player);
