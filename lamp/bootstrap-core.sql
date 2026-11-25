-- Bootstrap only. Not a second writer of completion.
-- Run as the provisioning account. Do not mark catalog rows ready.
-- Layout: docs/architecture/schema.md
--
-- Name columns are VARCHAR(32). The notes require a leading letter,
-- then letters, digits, and underscore, and do not set a length.
-- password_hash stores the full PHP password_hash result.
-- Game master is the membership role master. A player in a game is member.
-- Application admin is users.application_admin, not a membership role.
-- host_id stays empty until a daemon binds the listener.
-- opcode is the core_daemons request waiting on that daemon.
-- agent_opcode is the plane-host request. agent_state is that pid.
-- The architecture note calls teardown destroy. The panel stores delete.
-- gameweb may set opcode and agent_opcode. It may not advance state
-- or agent_state, and it may not publish an endpoint.

CREATE DATABASE IF NOT EXISTS core
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE core;

CREATE TABLE users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  username VARCHAR(20) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  password_hash VARCHAR(255) CHARACTER SET ascii NOT NULL,
  application_admin TINYINT(1) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY users_username (username),
  CONSTRAINT users_username_shape CHECK (username REGEXP '^[A-Za-z0-9]{1,20}$'),
  CONSTRAINT users_application_admin_flag CHECK (application_admin IN (0, 1))
) ENGINE=InnoDB;

CREATE TABLE hosts (
  host_id VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  display_name VARCHAR(64) NOT NULL,
  address VARCHAR(255) NOT NULL,
  control_port SMALLINT UNSIGNED NOT NULL,
  core_daemons_supervise TINYINT(1) NOT NULL DEFAULT 0,
  agent_supervise TINYINT(1) NOT NULL DEFAULT 0,
  heartbeat TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (host_id),
  CONSTRAINT hosts_host_id_shape CHECK (host_id REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'),
  CONSTRAINT hosts_control_port_range CHECK (control_port BETWEEN 1 AND 65535),
  CONSTRAINT hosts_core_daemons_supervise_flag CHECK (core_daemons_supervise IN (0, 1)),
  CONSTRAINT hosts_agent_supervise_flag CHECK (agent_supervise IN (0, 1))
) ENGINE=InnoDB;

CREATE TABLE catalog (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  game_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  database_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  config_name VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  state VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'pending',
  opcode VARCHAR(16) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  agent_state VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'stopped',
  agent_opcode VARCHAR(16) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  requester_id BIGINT UNSIGNED NOT NULL,
  host_id VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  agent_host_id VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  published_port SMALLINT UNSIGNED NULL DEFAULT NULL,
  game_heartbeat TIMESTAMP NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY catalog_database_name (database_name),
  UNIQUE KEY catalog_game_name (game_name),
  KEY catalog_state (state, game_heartbeat),
  KEY catalog_host (host_id),
  KEY catalog_agent_host (agent_host_id),
  KEY catalog_requester (requester_id),
  CONSTRAINT catalog_game_name_shape CHECK (game_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'),
  CONSTRAINT catalog_database_name_shape CHECK (
    database_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
    AND database_name NOT IN ('core', 'mysql', 'information_schema', 'performance_schema', 'sys')
  ),
  CONSTRAINT catalog_config_name_shape CHECK (config_name REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'),
  CONSTRAINT catalog_opcode_known CHECK (
    opcode IS NULL OR opcode IN (
      'create', 'delete', 'start', 'stop', 'restart'
    )
  ),
  CONSTRAINT catalog_agent_state_known CHECK (
    agent_state IN ('stopped', 'ready', 'failed')
  ),
  CONSTRAINT catalog_agent_opcode_known CHECK (
    agent_opcode IS NULL OR agent_opcode IN (
      'create-agent', 'delete-agent',
      'start-agent', 'stop-agent', 'restart-agent'
    )
  ),
  CONSTRAINT catalog_port_range CHECK (published_port IS NULL OR published_port BETWEEN 1 AND 65535),
  CONSTRAINT catalog_requester FOREIGN KEY (requester_id) REFERENCES users (id),
  CONSTRAINT catalog_host FOREIGN KEY (host_id) REFERENCES hosts (host_id),
  CONSTRAINT catalog_agent_host FOREIGN KEY (agent_host_id) REFERENCES hosts (host_id)
) ENGINE=InnoDB;

CREATE TABLE membership (
  user_id BIGINT UNSIGNED NOT NULL,
  catalog_id BIGINT UNSIGNED NOT NULL,
  member_role VARCHAR(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (user_id, catalog_id),
  KEY membership_catalog (catalog_id),
  CONSTRAINT membership_role_known CHECK (member_role IN ('member', 'master')),
  CONSTRAINT membership_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  CONSTRAINT membership_catalog FOREIGN KEY (catalog_id) REFERENCES catalog (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Lobby board. A game database uses this same shape. There is no scope column.

CREATE TABLE board_thread (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  author_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY board_thread_author (author_id),
  CONSTRAINT board_thread_author FOREIGN KEY (author_id) REFERENCES users (id)
) ENGINE=InnoDB;

CREATE TABLE board_post (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  thread_id BIGINT UNSIGNED NOT NULL,
  author_id BIGINT UNSIGNED NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY board_post_thread (thread_id, id),
  KEY board_post_author (author_id),
  CONSTRAINT board_post_thread FOREIGN KEY (thread_id) REFERENCES board_thread (id) ON DELETE CASCADE,
  CONSTRAINT board_post_author FOREIGN KEY (author_id) REFERENCES users (id)
) ENGINE=InnoDB;

-- Private messages. A game database uses this same shape. There is no scope column.

CREATE TABLE message (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  sender_id BIGINT UNSIGNED NOT NULL,
  recipient_id BIGINT UNSIGNED NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY message_recipient (recipient_id, id),
  KEY message_sender (sender_id, id),
  CONSTRAINT message_sender FOREIGN KEY (sender_id) REFERENCES users (id),
  CONSTRAINT message_recipient FOREIGN KEY (recipient_id) REFERENCES users (id)
) ENGINE=InnoDB;

-- gameweb may insert these rows. It may not update or delete them.

CREATE TABLE operator_audit (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  actor_user_id BIGINT UNSIGNED NULL DEFAULT NULL,
  actor VARCHAR(64) NOT NULL,
  target VARCHAR(64) NOT NULL,
  action VARCHAR(32) NOT NULL,
  outcome VARCHAR(32) NOT NULL,
  ip VARCHAR(45) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY operator_audit_actor (actor_user_id),
  CONSTRAINT operator_audit_actor FOREIGN KEY (actor_user_id) REFERENCES users (id) ON DELETE SET NULL
) ENGINE=InnoDB;
