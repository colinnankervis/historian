-- Join writes one active-player row per user. It inserts the row or
-- updates it in place. gameweb may not delete that table, and may not
-- write catalog state, port, opcode, or heartbeat.
-- game_alpha is the sample name. This file is the privilege list.
-- core.grant_game_accounts applies it to the catalog database_name.
-- masterd_provision has EXECUTE on that procedure and no GRANT OPTION.
-- The master skips every GRANT line.

GRANT INSERT, UPDATE ON game_alpha.active_player TO 'gameweb'@'localhost';
GRANT INSERT, UPDATE ON game_alpha.active_player TO 'gameweb'@'%';
