-- Read-only selects for the admin Logs page and the Agents pane.
-- The active-player select omits key_hash. The agent select omits
-- key_hash. Insert and update on active_player are in
-- lamp/grant-gameweb-active.sql. gameweb may not insert, update, or
-- delete the log tables. The communication and simulation selects
-- are the whole table. communication_log event_kind includes the
-- disconnect reasons. simulation_log and simulation_trace share
-- one row. The page reads actor_id, action, target, target_kind,
-- and outcome from simulation_log. agent_log includes
-- sim_tick, generation, world_version, agent_version, event_kind,
-- agent_id, action, command, target, target_kind, comment, outcome,
-- sketch_id, cursor, revision, resume_token, reject_reason,
-- affordance_id, and request_seq. The page joins agent for
-- agent_name. simulation_trace is on this page. gameweb selects
-- the whole table. generation is the world generation counter
-- at the moment the event is stamped. world_version stays the
-- world counter.
-- message_log is the message process fan-out log. gameweb selects it.
-- game_alpha is the sample name. This file is the privilege list.
-- core.grant_game_accounts applies it to the catalog database_name.
-- masterd_provision has EXECUTE on that procedure and no GRANT OPTION.
-- The master skips every GRANT line.

GRANT SELECT (id, user_id, expires_at, non_expiring, created_at)
  ON game_alpha.active_player TO 'gameweb'@'localhost';
GRANT SELECT (id, user_id, expires_at, non_expiring, created_at)
  ON game_alpha.active_player TO 'gameweb'@'%';
GRANT SELECT (id, agent_name, config_name, created_at)
  ON game_alpha.agent TO 'gameweb'@'localhost';
GRANT SELECT (id, agent_name, config_name, created_at)
  ON game_alpha.agent TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.agent_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.agent_log TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.agent_error_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.agent_error_log TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.communication_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.communication_log TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.simulation_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.simulation_log TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.simulation_trace TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.simulation_trace TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.message_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.message_log TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.admin_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.admin_log TO 'gameweb'@'%';
