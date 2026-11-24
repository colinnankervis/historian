-- Communication login. The password belongs in /etc/gamed/comm.cnf,
-- mode 0400, not on the command line. Do not run this file.
-- CREATE USER uses the sample password, and the game lines name
-- game_alpha. account-hosts.sql copies the real hash onto @'%'.
-- SELECT on core.membership is granted by lamp/grant-provision.sql.
-- The game-database lines are the privilege list. Their sample name
-- is game_alpha. core.grant_game_accounts applies them to the catalog
-- database_name. The master skips every GRANT line.
-- gamed_comm selects active_player and deletes that row on disconnect.
-- It inserts communication_log and does not update or delete that
-- table. event_kind is request, connection, disconnection, denial,
-- disconnect_client, disconnect_idle, disconnect_expiry,
-- disconnect_second_login, disconnect_error, or disconnect_kick.

CREATE USER IF NOT EXISTS 'gamed_comm'@'localhost' IDENTIFIED BY 'replace-me';

-- The game lines are the sample list.
-- core.grant_game_accounts applies that list to @localhost and @'%'.
GRANT SELECT, DELETE ON game_alpha.active_player TO 'gamed_comm'@'localhost';
GRANT SELECT, DELETE ON game_alpha.active_player TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.agent TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.agent TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.player_profile TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.player_profile TO 'gamed_comm'@'%';
GRANT SELECT (agent_id, belief_map, agent_name, created_at, updated_at) ON game_alpha.agent_profile TO 'gamed_comm'@'localhost';
GRANT SELECT (agent_id, belief_map, agent_name, created_at, updated_at) ON game_alpha.agent_profile TO 'gamed_comm'@'%';
-- Registration reads caste.id, caste.agent_id, and caste.display_name,
-- and worker_slot caste_id plus script. It does not write either table.
GRANT SELECT (id, agent_id, display_name) ON game_alpha.caste TO 'gamed_comm'@'localhost';
GRANT SELECT (id, agent_id, display_name) ON game_alpha.caste TO 'gamed_comm'@'%';
GRANT SELECT (worker_name, slot, caste_id, script) ON game_alpha.worker_slot TO 'gamed_comm'@'localhost';
GRANT SELECT (worker_name, slot, caste_id, script) ON game_alpha.worker_slot TO 'gamed_comm'@'%';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'localhost';
GRANT INSERT ON game_alpha.communication_log TO 'gamed_comm'@'%';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_comm'@'localhost';
GRANT INSERT ON game_alpha.admin_log TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.team TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.team TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.team_member TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.team_member TO 'gamed_comm'@'%';
