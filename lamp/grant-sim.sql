-- Simulation login. The password belongs in /etc/gamed/sim.cnf,
-- mode 0400, not on the command line. Do not run this file.
-- CREATE USER uses the sample password, and the game line names
-- game_alpha. account-hosts.sql copies the real hash onto @'%'.
-- masterd_provision has no GRANT OPTION.
-- This line is the privilege list. Its sample name is game_alpha.
-- core.grant_game_accounts applies it to the catalog database_name.
-- The master skips every GRANT line.
-- gamed_sim may insert simulation_log and simulation_trace.
-- simulation_log is the high-level operator log. simulation_trace
-- is the debug extract. gameweb selects simulation_trace. The
-- select is in grant-gameweb-logs.sql.

CREATE USER IF NOT EXISTS 'gamed_sim'@'localhost' IDENTIFIED BY 'replace-me';

GRANT INSERT ON game_alpha.simulation_log TO 'gamed_sim'@'localhost';
GRANT INSERT ON game_alpha.simulation_log TO 'gamed_sim'@'%';
GRANT INSERT ON game_alpha.simulation_trace TO 'gamed_sim'@'localhost';
GRANT INSERT ON game_alpha.simulation_trace TO 'gamed_sim'@'%';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_sim'@'localhost';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_sim'@'%';
