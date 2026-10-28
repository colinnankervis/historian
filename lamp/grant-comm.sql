-- Communication login. Run the account and the membership grant once,
-- as the operator. The password belongs in /etc/gamed/comm.cnf, mode 0400,
-- not on the command line.
-- gamed_provision has no GRANT OPTION.
-- SELECT on core.membership stays this one-time grant.
-- The game-database lines are the privilege list. Their sample name
-- is game_alpha. core.grant_game_accounts applies them to the catalog
-- database_name. The master skips every GRANT line.
-- gamed_comm selects active_player and deletes that row on disconnect.
-- It inserts communication_log and does not update or delete that
-- table. event_kind is request, connection, disconnection, denial,
-- disconnect_client, disconnect_idle, disconnect_expiry,
-- disconnect_second_login, disconnect_error, or disconnect_kick.

CREATE USER IF NOT EXISTS 'gamed_comm'@'localhost' IDENTIFIED BY 'replace-me';

-- The membership grant is once. The game lines are the sample list.
-- core.grant_game_accounts applies that list to @localhost and @'%'.
GRANT SELECT ON core.membership TO 'gamed_comm'@'localhost';
GRANT SELECT ON core.membership TO 'gamed_comm'@'%';

GRANT SELECT, DELETE ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT SELECT, DELETE ON game_alpha.active_player TO 'gamed_comm'@'%';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'localhost';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'%';
