-- Join inserts one active-player row. Run as the operator, after the
-- game database exists. gameweb may not update or delete that table.
-- This does not grant catalog state, port, or opcode.
-- game_alpha is the sample name. Substitute the catalog database_name.
-- A grant for one lab database is not enough for the next game.
-- The master creates the database and does not run this file.
-- gamed_provision has no GRANT OPTION.

GRANT INSERT ON game_alpha.active_player TO 'gameweb'@'localhost';
