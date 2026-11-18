-- Agent login. The password belongs in /etc/gamed/agent.cnf,
-- mode 0400, not on the command line. Do not run this file.
-- CREATE USER uses the sample password, and the game lines name
-- game_alpha. account-hosts.sql copies the real hash onto @'%'.
-- The catalog select is granted by lamp/grant-provision.sql.
-- The master writes core.operator_audit on the provisioning
-- connection. This account does not.
-- The game-database lines are the privilege list. Their sample name
-- is game_alpha. core.grant_game_accounts applies them to the catalog
-- database_name. The master skips every GRANT line.
-- The agent select is id, agent_name, and config_name. It omits
-- key_hash. caste and worker_slot are the host grid. The account
-- inserts, updates, and deletes both, and inserts agent_log.

CREATE USER IF NOT EXISTS 'gamed_agent'@'localhost' IDENTIFIED BY 'replace-me';

-- The game lines are the sample list.
-- core.grant_game_accounts applies that list to @localhost and @'%'.
GRANT SELECT (id, agent_name, config_name) ON game_alpha.agent TO 'gamed_agent'@'localhost';
GRANT SELECT (id, agent_name, config_name) ON game_alpha.agent TO 'gamed_agent'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.caste TO 'gamed_agent'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.caste TO 'gamed_agent'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.worker_slot TO 'gamed_agent'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.worker_slot TO 'gamed_agent'@'%';
GRANT INSERT ON game_alpha.agent_log TO 'gamed_agent'@'localhost';
GRANT INSERT ON game_alpha.agent_log TO 'gamed_agent'@'%';
GRANT INSERT ON game_alpha.agent_error_log TO 'gamed_agent'@'localhost';
GRANT INSERT ON game_alpha.agent_error_log TO 'gamed_agent'@'%';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_agent'@'localhost';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_agent'@'%';
