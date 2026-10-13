-- Join inserts one active-player row. Run as the operator, after the
-- game database exists. gameweb may not update or delete that table.
-- This does not grant catalog state, port, or opcode.
-- game_alpha is the sample name. Change it for the catalog database.

GRANT INSERT ON game_alpha.active_player TO 'gameweb'@'localhost';
