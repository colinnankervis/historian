-- One-time change for a game database created before the log columns.
-- Run as the operator. Repeat for each catalog database_name.
-- game_alpha is the sample name. Change it to that database.
-- This does not grant, drop a database, or write core.catalog.
-- An existing simulation row receives an empty action and outcome
-- so those columns can be NOT NULL. A new insert supplies both.
-- event_kind stays scheduled, external, or action.

ALTER TABLE game_alpha.communication_log
  DROP CONSTRAINT IF EXISTS communication_log_kind;

ALTER TABLE game_alpha.communication_log
  ADD CONSTRAINT communication_log_kind CHECK (event_kind IN ('request', 'connection', 'disconnection', 'denial', 'disconnect_client', 'disconnect_idle', 'disconnect_expiry', 'disconnect_second_login', 'disconnect_error', 'disconnect_kick'));

ALTER TABLE game_alpha.simulation_log
  ADD COLUMN IF NOT EXISTS actor_user_id BIGINT UNSIGNED NULL DEFAULT NULL AFTER event_kind,
  ADD COLUMN IF NOT EXISTS action VARCHAR(32) NOT NULL DEFAULT '' AFTER actor_user_id,
  ADD COLUMN IF NOT EXISTS target VARCHAR(64) NULL DEFAULT NULL AFTER action,
  ADD COLUMN IF NOT EXISTS outcome VARCHAR(32) NOT NULL DEFAULT '' AFTER target,
  ADD KEY IF NOT EXISTS simulation_log_actor (actor_user_id);

ALTER TABLE game_alpha.simulation_log
  ALTER COLUMN action DROP DEFAULT,
  ALTER COLUMN outcome DROP DEFAULT;
