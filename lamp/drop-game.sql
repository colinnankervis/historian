-- Operator delete for a game_alpha row the master did not finish.
-- Run as the operator. Change every game_alpha to match bootstrap-game.sql.
-- Do not run it while a master delete of that database is in progress.
--
-- Drops the database, then removes the catalog row for that database
-- name so the name can be requested again. Membership on the row goes
-- with the catalog row. The master does this itself: it drops the
-- database, then calls core.remove_game_row. This script does not
-- mark a catalog row ready.

DROP DATABASE IF EXISTS game_alpha;

USE core;

DELETE FROM catalog WHERE database_name = 'game_alpha';
