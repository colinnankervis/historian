-- Communication login. Run the account and the membership grant once,
-- as the operator. The password belongs in /etc/gamed/comm.cnf, mode 0400,
-- not on the command line.
-- gamed_provision has no GRANT OPTION.
-- SELECT on core.membership stays this one-time grant.
-- The game-database lines are the privilege list. Their sample name
-- is game_alpha. core.grant_game_accounts applies them to the catalog
-- database_name. The master skips every GRANT line.
-- gamed_comm selects active_player, updates expires_at, and deletes
-- the row. It does not update key_hash.

CREATE USER IF NOT EXISTS 'gamed_comm'@'localhost' IDENTIFIED BY 'replace-me';

GRANT SELECT ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT UPDATE (expires_at) ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT DELETE ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT SELECT ON core.membership TO 'gamed_comm'@'localhost';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'localhost';
