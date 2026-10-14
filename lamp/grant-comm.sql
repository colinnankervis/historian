-- Communication login. Run as the operator, after the game database exists.
-- gamed_provision has no GRANT OPTION. The master does not run this file.
-- Replace the password. Substitute the catalog database_name.
-- game_alpha is the sample name. A grant for one lab database is not
-- enough for the next game.
-- The password belongs in /etc/gamed/comm.cnf, mode 0400, not on the command line.

CREATE USER IF NOT EXISTS 'gamed_comm'@'localhost' IDENTIFIED BY 'replace-me';

GRANT SELECT ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT SELECT ON core.membership TO 'gamed_comm'@'localhost';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'localhost';
