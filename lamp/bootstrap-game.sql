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
-- player_profile is the login-time display name, the belief-map
-- flag, and an optional world-cell suggestion. It is not live
-- population. agent_profile has no key_hash.
-- agent.key_hash is the agent authenticator. belief_map 0 is the
-- viewport. team and team_member are created empty.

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
  display_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  belief_map TINYINT(1) NOT NULL DEFAULT 0,
  spawn_x INT NULL DEFAULT NULL,
  spawn_y INT NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT player_profile_name_shape CHECK (
    display_name IS NULL
    OR display_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
  ),
  CONSTRAINT player_profile_belief_map CHECK (belief_map IN (0, 1)),
  CONSTRAINT player_profile_spawn_pair CHECK (
    (spawn_x IS NULL AND spawn_y IS NULL)
    OR (spawn_x IS NOT NULL AND spawn_y IS NOT NULL)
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
  ip VARCHAR(45) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  reason VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY communication_log_user (user_id),
  KEY communication_log_agent (agent_id),
  CONSTRAINT communication_log_kind CHECK (event_kind IN ('request', 'connection', 'disconnection', 'denial', 'disconnect_client', 'disconnect_idle', 'disconnect_expiry', 'disconnect_second_login', 'disconnect_error', 'disconnect_kick')),
  CONSTRAINT communication_log_reason CHECK (reason IS NULL OR reason IN ('timeout', 'short read', 'bad magic', 'bad version', 'bad type', 'bad size', 'bad reserved', 'unknown key', 'non-expiring', 'expired', 'database down', 'not a member', 'team membership', 'agent id', 'server full', 'caste')),
  CONSTRAINT communication_log_user FOREIGN KEY (user_id) REFERENCES core.users (id)
) ENGINE=InnoDB;

-- simulation_log and simulation_trace share this row.
-- simulation_log is the history the agent scan reads. It keeps
-- ranks 1 and 2 and is not truncated.
-- simulation_trace is the debug extract. It is written only while
-- simulation_trace is on. A DBA may truncate it.
-- Birth, death, and a game-master destroy fill caste_id, entity_kind,
-- x, y, amount, and source when the fact has them. target_actor_id
-- is the other body's mind and stays null until a row has one.
-- Other rows still leave those columns null. battle and
-- vitals_change are the combat placeholders. CREATE TABLE IF NOT
-- EXISTS does not add columns to a live game. The ALTER is in
-- simulation/docs/architecture/agent-spawn.md.
CREATE TABLE IF NOT EXISTS simulation_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NULL DEFAULT NULL,
  world_version BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  caste_id BIGINT UNSIGNED NULL DEFAULT NULL,
  action VARCHAR(32) NOT NULL,
  action_id SMALLINT UNSIGNED NULL DEFAULT NULL,
  target VARCHAR(64) NULL DEFAULT NULL,
  target_id BIGINT UNSIGNED NULL DEFAULT NULL,
  target_kind INT UNSIGNED NULL DEFAULT NULL,
  target_actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_kind INT UNSIGNED NULL DEFAULT NULL,
  resource_kind INT UNSIGNED NULL DEFAULT NULL,
  x INT NULL DEFAULT NULL,
  y INT NULL DEFAULT NULL,
  amount INT NULL DEFAULT NULL,
  source VARCHAR(8) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  old_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  new_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  detail VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  outcome VARCHAR(32) NOT NULL,
  log_rank TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY simulation_log_tick (sim_tick, id),
  KEY simulation_log_actor (actor_id),
  KEY simulation_log_kind (event_kind, sim_tick),
  CONSTRAINT simulation_log_rank CHECK (log_rank BETWEEN 1 AND 100),
  CONSTRAINT simulation_log_source CHECK (source IS NULL OR source IN ('gm', 'world', 'agent')),
  CONSTRAINT simulation_log_kind CHECK (event_kind IN (
    'world_start', 'world_stop', 'session_start', 'session_stop',
    'season', 'battle', 'first_contact',
    'entity_created', 'entity_destroyed', 'entity_released',
    'trace_mode', 'trace_target', 'log_drop',
    'command_rejected', 'command_accepted', 'position_settled',
    'inventory_change', 'vitals_change', 'affordance_rebuilt',
    'birth', 'death'))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS simulation_trace (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NULL DEFAULT NULL,
  world_version BIGINT UNSIGNED NOT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  caste_id BIGINT UNSIGNED NULL DEFAULT NULL,
  action VARCHAR(32) NOT NULL,
  action_id SMALLINT UNSIGNED NULL DEFAULT NULL,
  target VARCHAR(64) NULL DEFAULT NULL,
  target_id BIGINT UNSIGNED NULL DEFAULT NULL,
  target_kind INT UNSIGNED NULL DEFAULT NULL,
  target_actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_kind INT UNSIGNED NULL DEFAULT NULL,
  resource_kind INT UNSIGNED NULL DEFAULT NULL,
  x INT NULL DEFAULT NULL,
  y INT NULL DEFAULT NULL,
  amount INT NULL DEFAULT NULL,
  source VARCHAR(8) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  old_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  new_value VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  detail VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  outcome VARCHAR(32) NOT NULL,
  log_rank TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY simulation_trace_tick (sim_tick, id),
  CONSTRAINT simulation_trace_rank CHECK (log_rank BETWEEN 1 AND 100),
  CONSTRAINT simulation_trace_source CHECK (source IS NULL OR source IN ('gm', 'world', 'agent')),
  CONSTRAINT simulation_trace_kind CHECK (event_kind IN (
    'world_start', 'world_stop', 'session_start', 'session_stop',
    'season', 'battle', 'first_contact',
    'entity_created', 'entity_destroyed', 'entity_released',
    'trace_mode', 'trace_target', 'log_drop',
    'command_rejected', 'command_accepted', 'position_settled',
    'inventory_change', 'vitals_change', 'affordance_rebuilt',
    'birth', 'death'))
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
  actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_id BIGINT UNSIGNED NULL DEFAULT NULL,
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
  KEY agent_log_actor_tick (actor_id, sim_tick),
  CONSTRAINT agent_log_kind CHECK (event_kind IN ('host', 'worker', 'think', 'log_drop')),
  CONSTRAINT agent_log_agent FOREIGN KEY (agent_id) REFERENCES agent (id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Decisions stay on agent_log. This table is the non-decision class:
-- a view reject, a dropped line, a failed belief-map load, a host or
-- worker fault, and an empty roster. actor_id is null when no mind
-- is bound. agent_id is the account and is set null when that row goes.
CREATE TABLE IF NOT EXISTS agent_error_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sim_tick BIGINT UNSIGNED NOT NULL,
  generation BIGINT UNSIGNED NOT NULL,
  world_version BIGINT UNSIGNED NULL DEFAULT NULL,
  agent_version BIGINT UNSIGNED NULL DEFAULT NULL,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  agent_id BIGINT UNSIGNED NULL DEFAULT NULL,
  caste_id BIGINT UNSIGNED NULL DEFAULT NULL,
  actor_id BIGINT UNSIGNED NULL DEFAULT NULL,
  entity_id BIGINT UNSIGNED NULL DEFAULT NULL,
  action VARCHAR(32) NOT NULL,
  target VARCHAR(32) NULL DEFAULT NULL,
  outcome VARCHAR(32) NULL DEFAULT NULL,
  comment VARCHAR(255) NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY agent_error_log_tick (sim_tick, id),
  KEY agent_error_log_actor (actor_id, sim_tick),
  CONSTRAINT agent_error_log_kind CHECK (event_kind IN ('host', 'worker', 'think', 'log_drop')),
  CONSTRAINT agent_error_log_agent FOREIGN KEY (agent_id) REFERENCES agent (id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS agent_profile (
  agent_id BIGINT UNSIGNED NOT NULL,
  agent_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  belief_map TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (agent_id),
  CONSTRAINT agent_profile_name_shape CHECK (
    agent_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
  ),
  CONSTRAINT agent_profile_belief_map CHECK (belief_map IN (0, 1)),
  CONSTRAINT agent_profile_agent FOREIGN KEY (agent_id) REFERENCES agent (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- caste_type matches a GM name. A hyphen is allowed.
CREATE TABLE IF NOT EXISTS caste (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  agent_id BIGINT UNSIGNED NOT NULL,
  caste_type VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  ordinal INT UNSIGNED NOT NULL,
  display_name VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin
    GENERATED ALWAYS AS (CONCAT(caste_type, '-', ordinal)) STORED,
  think_hz TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY caste_ordinal (agent_id, caste_type, ordinal),
  CONSTRAINT caste_type_shape CHECK (
    caste_type REGEXP '^[A-Za-z][A-Za-z0-9_-]{0,31}$'
  ),
  CONSTRAINT caste_think_hz CHECK (think_hz BETWEEN 1 AND 100),
  CONSTRAINT caste_agent FOREIGN KEY (agent_id) REFERENCES agent (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS worker_slot (
  worker_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  slot TINYINT UNSIGNED NOT NULL,
  caste_id BIGINT UNSIGNED NULL,
  script VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL,
  think_hz TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (worker_name, slot),
  CONSTRAINT worker_slot_slot CHECK (slot <= 7),
  CONSTRAINT worker_slot_think_hz CHECK (think_hz BETWEEN 1 AND 100)
) ENGINE=InnoDB;

-- login_type 1 is a player (core.users.id). 2 is an agent (agent.id).
-- login_id has no foreign key. The two targets are different tables.
CREATE TABLE IF NOT EXISTS team (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY team_name (name)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS team_member (
  team_id BIGINT UNSIGNED NOT NULL,
  login_type TINYINT NOT NULL,
  login_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (team_id, login_type, login_id),
  UNIQUE KEY team_member_login (login_type, login_id),
  CONSTRAINT team_member_type CHECK (login_type IN (1, 2)),
  CONSTRAINT team_member_team FOREIGN KEY (team_id) REFERENCES team (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- Lifecycle rows, plus a forward row when a copy was dropped.
-- Not one row per cell, and not one row per clean delivery.
-- team_id has no foreign key. A deleted team leaves the log row.
CREATE TABLE IF NOT EXISTS message_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_kind VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  team_id BIGINT UNSIGNED NULL DEFAULT NULL,
  detail VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY message_log_team (team_id),
  CONSTRAINT message_log_kind CHECK (
    event_kind IN ('start', 'stop', 'reload', 'forward', 'drop')
  )
) ENGINE=InnoDB;

-- Sticky ring high-water. One row when a threshold is crossed.
-- A worker-N-gc row leaves the occupancy columns NULL.
-- lamp/migrate-admin-log.sql creates this on a game that already exists.
-- lamp/migrate-admin-gc.sql adds the GC columns to that game.
CREATE TABLE IF NOT EXISTS admin_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  process_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  region_name VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  current_occ INT UNSIGNED NULL DEFAULT NULL,
  max_occ INT UNSIGNED NULL DEFAULT NULL,
  threshold_pct TINYINT UNSIGNED NULL DEFAULT NULL,
  gc_count BIGINT UNSIGNED NULL DEFAULT NULL,
  gc_pause_ns BIGINT UNSIGNED NULL DEFAULT NULL,
  gc_tasks BIGINT UNSIGNED NULL DEFAULT NULL,
  gc_mailbox_full BIGINT UNSIGNED NULL DEFAULT NULL,
  gc_bytes BIGINT UNSIGNED NULL DEFAULT NULL,
  logged_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY admin_log_region (process_name, region_name, logged_at)
) ENGINE=InnoDB;

-- communication_log is created before agent, so this foreign key
-- follows. Drop first so a second run of this file can add it again.
ALTER TABLE communication_log DROP CONSTRAINT IF EXISTS communication_log_agent;
ALTER TABLE communication_log
  ADD CONSTRAINT communication_log_agent
  FOREIGN KEY (agent_id) REFERENCES agent (id) ON DELETE SET NULL;

-- Board and messages. This tail is the privilege list for these tables.
-- core.grant_game_accounts applies the same privileges. The master
-- calls that procedure and skips every GRANT line.
GRANT SELECT, INSERT ON game_alpha.board_thread TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON game_alpha.board_thread TO 'gameweb'@'%';
GRANT SELECT, INSERT ON game_alpha.board_post TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON game_alpha.board_post TO 'gameweb'@'%';
GRANT SELECT, INSERT, DELETE ON game_alpha.message TO 'gameweb'@'localhost';
GRANT SELECT, INSERT, DELETE ON game_alpha.message TO 'gameweb'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.team TO 'gameweb'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.team TO 'gameweb'@'%';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.team_member TO 'gameweb'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON game_alpha.team_member TO 'gameweb'@'%';
GRANT SELECT ON game_alpha.team TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.team TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.team_member TO 'gamed_comm'@'localhost';
GRANT SELECT ON game_alpha.team_member TO 'gamed_comm'@'%';
GRANT SELECT ON game_alpha.team TO 'gamed_message'@'localhost';
GRANT SELECT ON game_alpha.team TO 'gamed_message'@'%';
GRANT SELECT ON game_alpha.team_member TO 'gamed_message'@'localhost';
GRANT SELECT ON game_alpha.team_member TO 'gamed_message'@'%';
GRANT INSERT ON game_alpha.message_log TO 'gamed_message'@'localhost';
GRANT INSERT ON game_alpha.message_log TO 'gamed_message'@'%';
GRANT SELECT ON game_alpha.message_log TO 'gameweb'@'localhost';
GRANT SELECT ON game_alpha.message_log TO 'gameweb'@'%';
