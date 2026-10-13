-- Debug delete for the game_alpha database.
-- Run as the operator. Change every game_alpha to match bootstrap-game.sql.
--
-- Drops the database, then removes the catalog row for that database
-- name so the name can be requested again. Membership on the row goes
-- with the catalog row. This stands in for the daemon finishing a
-- delete. It does not mark a catalog row ready.
--
-- The panel records opcode delete and leaves the row in place. Run
-- this script after you have looked at that opcode.

DROP DATABASE IF EXISTS game_alpha;

USE core;

DELETE FROM catalog WHERE database_name = 'game_alpha';
