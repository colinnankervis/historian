-- Debug create for one game database.
-- Not a second writer of completion. Do not mark a catalog row ready.
-- This script does not read or write core.catalog.
--
-- Run as the operator. The provisioning account can create these
-- tables. It has no GRANT OPTION. core.grant_game_accounts applies
-- the privileges in the GRANT tail. The master skips every GRANT line.
--
-- game_alpha is the debug name. Change every game_alpha in this file
-- and in drop-game.sql when the catalog row uses another database name.
-- Layout: docs/architecture/schema.md
-- The board and message tables match core. Identity stays in core.users.
-- key_hash is SHA-256 of the 32 raw key bytes, 64 lowercase hex
-- characters, no salt. The raw key is not stored.
-- player_profile is login-time display name and spawn. It is not
-- live population. agent_profile has no key_hash. family.key_hash
-- is the family authenticator.

CREATE DATABASE IF NOT EXISTS game_alpha
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE game_alpha;

CREATE TABLE IF NOT EXISTS active_player (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  key_hash VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  expires_at TIMESTAMP NULL DEFAULT NULL,
  non_expiring TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY active_player_key (key_hash),
  UNIQUE KEY active_player_user (user_id),
  CONSTRAINT active_player_non_expiring CHECK (non_expiring IN (0, 1)),
  CONSTRAINT active_player_user FOREIGN KEY (user_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS player_profile (
  user_id BIGINT UNSIGNED NOT NULL,
  spawn_location VARCHAR(64) NULL DEFAULT NULL,
  display_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT player_profile_name_shape CHECK (
    display_name IS NULL
    OR display_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
  ),
  CONSTRAINT player_profile_user FOREIGN KEY (user_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS board_thread (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  author_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY board_thread_author (author_id),
  CONSTRAINT board_thread_author FOREIGN KEY (author_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS board_post (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  thread_id BIGINT UNSIGNED NOT NULL,
  author_id BIGINT UNSIGNED NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY board_post_thread (thread_id, id),
  KEY board_post_author (author_id),
  CONSTRAINT board_post_thread FOREIGN KEY (thread_id) REFERENCES board_thread (id) ON DELETE CASCADE,
  CONSTRAINT board_post_author FOREIGN KEY (author_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS message (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sender_id BIGINT UNSIGNED NOT NULL,
  recipient_id BIGINT UNSIGNED NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY message_recipient (recipient_id, id),
  KEY message_sender (sender_id, id),
  CONSTRAINT message_sender FOREIGN KEY (sender_id) REFERENCES core.users (id),
  CONSTRAINT message_recipient FOREIGN KEY (recipient_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS communication_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  user_id BIGINT UNSIGNED NULL DEFAULT NULL,
  agent_id BIGINT UNSIGNED NULL DEFAULT NULL,
  family_id BIGINT UNSIGNED NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY communication_log_user (user_id),
  KEY communication_log_agent (agent_id),
  KEY communication_log_family (family_id),
  CONSTRAINT communication_log_kind CHECK (event_kind IN ('request', 'connection', 'disconnection', 'denial', 'disconnect_client', 'disconnect_idle', 'disconnect_expiry', 'disconnect_second_login', 'disconnect_error', 'disconnect_kick')),
  CONSTRAINT communication_log_user FOREIGN KEY (user_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS simulation_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NULL DEFAULT NULL,
  world_version BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  actor_user_id BIGINT UNSIGNED NULL DEFAULT NULL,
  action VARCHAR(32) NOT NULL,
  target VARCHAR(64) NULL DEFAULT NULL,
  target_kind INT UNSIGNED NULL DEFAULT NULL,
  outcome VARCHAR(32) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY simulation_log_tick (sim_tick, id),
  KEY simulation_log_actor (actor_user_id),
  CONSTRAINT simulation_log_kind CHECK (event_kind IN (
    'world_start', 'world_stop', 'session_start', 'session_stop',
    'season', 'battle', 'first_contact',
    'entity_created', 'entity_destroyed', 'entity_released',
    'trace_mode', 'trace_target', 'log_drop'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS simulation_trace (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NULL DEFAULT NULL,
  world_version BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  target_id BIGINT UNSIGNED NULL DEFAULT NULL,
  target_kind INT UNSIGNED NULL DEFAULT NULL,
  action_id SMALLINT UNSIGNED NULL DEFAULT NULL,
  entity_id BIGINT UNSIGNED NULL DEFAULT NULL,
  old_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  new_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  detail VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  log_rank TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY simulation_trace_tick (sim_tick, id),
  CONSTRAINT simulation_trace_rank CHECK (log_rank BETWEEN 1 AND 9),
  CONSTRAINT simulation_trace_kind CHECK (event_kind IN (
    'world_start', 'world_stop', 'session_start', 'session_stop',
    'season', 'battle', 'first_contact',
    'entity_created', 'entity_destroyed', 'entity_released',
    'trace_mode', 'trace_target',
    'command_rejected', 'command_accepted', 'position_settled',
    'inventory_change', 'vitals_change', 'affordance_rebuilt'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS agent (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  agent_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  config_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  key_hash VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY agent_name (agent_name),
  UNIQUE KEY agent_key (key_hash),
  CONSTRAINT agent_name_shape CHECK (agent_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'),
  CONSTRAINT agent_config_name_shape CHECK (config_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$')
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS agent_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NOT NULL,
  world_version BIGINT UNSIGNED NULL DEFAULT NULL,
  agent_version BIGINT UNSIGNED NULL DEFAULT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  agent_id BIGINT UNSIGNED NULL DEFAULT NULL,
  caste_id BIGINT UNSIGNED NULL DEFAULT NULL,
  family_id BIGINT UNSIGNED NULL DEFAULT NULL,
  action VARCHAR(32) NOT NULL,
  command SMALLINT UNSIGNED NULL DEFAULT NULL,
  target VARCHAR(32) NULL DEFAULT NULL,
  target_kind INT UNSIGNED NULL DEFAULT NULL,
  comment VARCHAR(255) NULL DEFAULT NULL,
  outcome VARCHAR(32) NOT NULL,
  sketch_id VARCHAR(64) NULL DEFAULT NULL,
  `cursor` VARCHAR(32) NULL DEFAULT NULL,
  revision INT UNSIGNED NULL DEFAULT NULL,
  resume_token VARCHAR(255) NULL DEFAULT NULL,
  reject_reason VARCHAR(32) NULL DEFAULT NULL,
  affordance_id VARCHAR(32) NULL DEFAULT NULL,
  request_seq BIGINT UNSIGNED NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY agent_log_tick (sim_tick, id),
  KEY agent_log_agent (agent_id),
  CONSTRAINT agent_log_kind CHECK (event_kind IN ('host', 'worker', 'think', 'log_drop')),
  CONSTRAINT agent_log_agent FOREIGN KEY (agent_id) REFERENCES agent (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS agent_profile (
  agent_id BIGINT UNSIGNED NOT NULL,
  spawn_location VARCHAR(64) NULL DEFAULT NULL,
  agent_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (agent_id),
  CONSTRAINT agent_profile_name_shape CHECK (
    agent_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
  ),
  CONSTRAINT agent_profile_agent FOREIGN KEY (agent_id) REFERENCES agent (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS family (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  family_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  key_hash VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  spawn_location VARCHAR(64) NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY family_name (family_name),
  UNIQUE KEY family_key (key_hash),
  CONSTRAINT family_name_shape CHECK (
    family_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
  )
) ENGINE=InnoDB;

-- caste_type matches a GM name. A hyphen is allowed. The old
-- family_actor caste check did not allow one.
CREATE TABLE IF NOT EXISTS caste (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  family_id BIGINT UNSIGNED NOT NULL,
  caste_type VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  ordinal INT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY caste_ordinal (family_id, caste_type, ordinal),
  CONSTRAINT caste_type_shape CHECK (
    caste_type REGEXP '^[A-Za-z][A-Za-z0-9_-]{0,31}$'
  ),
  CONSTRAINT caste_family FOREIGN KEY (family_id) REFERENCES family (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS worker_slot (
  worker_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  slot TINYINT UNSIGNED NOT NULL,
  kind TINYINT UNSIGNED NULL,
  agent_id BIGINT UNSIGNED NULL,
  caste_id BIGINT UNSIGNED NULL,
  script VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (worker_name, slot),
  CONSTRAINT worker_slot_slot CHECK (slot <= 7)
) ENGINE=InnoDB;

-- communication_log is created before agent and family, so these
-- foreign keys follow. Drop first so a second run of this file can
-- add them again.
ALTER TABLE communication_log DROP CONSTRAINT IF EXISTS communication_log_agent;
ALTER TABLE communication_log
  ADD CONSTRAINT communication_log_agent
  FOREIGN KEY (agent_id) REFERENCES agent (id) ON DELETE SET NULL;
ALTER TABLE communication_log DROP CONSTRAINT IF EXISTS communication_log_family;
ALTER TABLE communication_log
  ADD CONSTRAINT communication_log_family
  FOREIGN KEY (family_id) REFERENCES family (id) ON DELETE SET NULL;

-- Board and messages. This tail is the privilege list for these tables.
-- core.grant_game_accounts applies the same privileges. The master
-- calls that procedure and skips every GRANT line.
GRANT SELECT, INSERT ON game_alpha.board_thread TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON game_alpha.board_thread TO 'gameweb'@'%';
GRANT SELECT, INSERT ON game_alpha.board_post TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON game_alpha.board_post TO 'gameweb'@'%';
GRANT SELECT, INSERT, DELETE ON game_alpha.message TO 'gameweb'@'localhost';
GRANT SELECT, INSERT, DELETE ON game_alpha.message TO 'gameweb'@'%';
