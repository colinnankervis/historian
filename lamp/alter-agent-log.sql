-- One-shot for an existing game. Replace game_alpha with that
-- database_name from core.catalog. Stop agentd before this file.
-- Start the rebuilt agent binaries after it. The old insert names
-- task, and the new insert names the columns below.
-- This file does not drop the database, the agent rows, or the
-- grants. CREATE TABLE IF NOT EXISTS does not reshape a table
-- that is already there.
--
-- Rows already stored become sim_tick 0, generation 0, event_kind
-- think, action note, target the old task cut to 64 characters,
-- and outcome ok. task is then dropped.

ALTER TABLE game_alpha.agent_log
  ADD COLUMN sim_tick BIGINT UNSIGNED NOT NULL DEFAULT 0 AFTER id,
  ADD COLUMN generation BIGINT UNSIGNED NOT NULL DEFAULT 0 AFTER sim_tick,
  ADD COLUMN event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'think' AFTER generation,
  ADD COLUMN action VARCHAR(32) NOT NULL DEFAULT 'note' AFTER agent_id,
  ADD COLUMN target VARCHAR(64) NULL DEFAULT NULL AFTER action,
  ADD COLUMN outcome VARCHAR(32) NOT NULL DEFAULT 'ok' AFTER target;

-- id > 0 keeps this legal when the client has safe-updates on.
-- Without a key in the WHERE, that mode stops the script here and
-- leaves task in place.
UPDATE game_alpha.agent_log
  SET target = LEFT(task, 64)
  WHERE id > 0;

ALTER TABLE game_alpha.agent_log
  DROP COLUMN task,
  ADD CONSTRAINT agent_log_kind CHECK (event_kind IN ('host', 'worker', 'think', 'log_drop')),
  ADD KEY agent_log_tick (sim_tick, id),
  ALTER COLUMN sim_tick DROP DEFAULT,
  ALTER COLUMN generation DROP DEFAULT,
  ALTER COLUMN event_kind DROP DEFAULT,
  ALTER COLUMN action DROP DEFAULT,
  ALTER COLUMN outcome DROP DEFAULT;
