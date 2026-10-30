-- Simulation login. The password belongs in /etc/gamed/sim.cnf,
-- mode 0400, not on the command line. Do not run this file.
-- CREATE USER uses the sample password, and the game line names
-- game_alpha. account-hosts.sql copies the real hash onto @'%'.
-- gamed_provision has no GRANT OPTION.
-- This line is the privilege list. Its sample name is game_alpha.
-- core.grant_game_accounts applies it to the catalog database_name.
-- The master skips every GRANT line.
-- gamed_sim may insert simulation_log and nothing else.
-- A row is event_kind (scheduled, external, or action), an optional
-- actor_user_id, action, an optional target, and outcome.

CREATE USER IF NOT EXISTS 'gamed_sim'@'localhost' IDENTIFIED BY 'replace-me';

GRANT INSERT ON game_alpha.simulation_log TO 'gamed_sim'@'localhost';
GRANT INSERT ON game_alpha.simulation_log TO 'gamed_sim'@'%';
