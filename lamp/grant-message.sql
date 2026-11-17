-- Message login. The password belongs in /etc/gamed/message.cnf,
-- mode 0400, not on the command line. Do not run this file.
-- CREATE USER uses the sample password, and the game lines name
-- game_alpha. account-hosts.sql copies the real hash onto @'%'.
-- The game-database lines are the privilege list. Their sample name
-- is game_alpha. core.grant_game_accounts applies them to the catalog
-- database_name. The master skips every GRANT line.
-- gamed_message selects team and team_member. It does not write them.
-- It inserts message_log. The message process reads /etc/gamed/message.cnf.

CREATE USER IF NOT EXISTS 'gamed_message'@'localhost' IDENTIFIED BY 'replace-me';

GRANT SELECT ON game_alpha.team TO 'gamed_message'@'localhost';
GRANT SELECT ON game_alpha.team TO 'gamed_message'@'%';
GRANT SELECT ON game_alpha.team_member TO 'gamed_message'@'localhost';
GRANT SELECT ON game_alpha.team_member TO 'gamed_message'@'%';
GRANT INSERT ON game_alpha.message_log TO 'gamed_message'@'localhost';
GRANT INSERT ON game_alpha.message_log TO 'gamed_message'@'%';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_message'@'localhost';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_message'@'%';
