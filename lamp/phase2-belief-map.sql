-- Existing game databases. Not a clean install. Not a second writer
-- of completion. Do not mark a catalog row ready.
--
-- game_alpha is the placeholder. Change every game_alpha before running.
-- Install the new communication binary first. Its profile read does
-- not name spawn_location. Create gamed_message and source
-- lamp/grant-game-accounts.sql before the CALL. The CALL below is
-- commented so this file cannot grant through whatever procedure is
-- installed.
--
-- CREATE TABLE IF NOT EXISTS in the master does not alter a database
-- that already has these tables. Run this once per existing game.

USE game_alpha;

ALTER TABLE player_profile
  DROP COLUMN spawn_location,
  ADD COLUMN belief_map TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT player_profile_belief_map CHECK (belief_map IN (0, 1));

ALTER TABLE agent_profile
  DROP COLUMN spawn_location,
  ADD COLUMN belief_map TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT agent_profile_belief_map CHECK (belief_map IN (0, 1));

CREATE TABLE IF NOT EXISTS team (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS team_member (
  team_id BIGINT UNSIGNED NOT NULL,
  login_type TINYINT NOT NULL,
  login_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (team_id, login_type, login_id),
  CONSTRAINT team_member_type CHECK (login_type IN (1, 2)),
  CONSTRAINT team_member_team FOREIGN KEY (team_id) REFERENCES team (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- CALL core.grant_game_accounts('game_alpha');
