-- One-shot for an existing game. Replace game_alpha with that
-- database_name from core.catalog. Stop agentd before this file.
-- Start the rebuilt agent binaries after it. The old insert names
-- target as the long column. This file renames that column to
-- comment, adds command, and adds a short target.
-- This file does not drop the database, the agent rows, or the
-- grants. CREATE TABLE IF NOT EXISTS does not reshape a table
-- that is already there.
--
-- host and worker rows move the old name from comment into target.
-- A think row whose action is command and whose comment is an
-- integer moves that integer into command. The verb is not
-- recoverable. Think rows whose action is generation are removed.
-- id > 0 keeps each write legal when safe-updates is on.

ALTER TABLE game_alpha.agent_log
  ADD COLUMN command SMALLINT UNSIGNED NULL DEFAULT NULL AFTER action;

ALTER TABLE game_alpha.agent_log
  CHANGE COLUMN target comment VARCHAR(255) NULL DEFAULT NULL;

ALTER TABLE game_alpha.agent_log
  ADD COLUMN target VARCHAR(32) NULL DEFAULT NULL AFTER command;

UPDATE game_alpha.agent_log
  SET target = LEFT(comment, 32), comment = NULL
  WHERE id > 0 AND event_kind IN ('host', 'worker');

UPDATE game_alpha.agent_log
  SET command = CAST(comment AS UNSIGNED), comment = NULL
  WHERE id > 0 AND event_kind = 'think' AND action = 'command'
    AND comment REGEXP '^[0-9]+$'
    AND CAST(comment AS UNSIGNED) <= 65535;

DELETE FROM game_alpha.agent_log
  WHERE id > 0 AND event_kind = 'think' AND action = 'generation';
