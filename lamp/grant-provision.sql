-- Status writes for the master daemon. Run as the operator.
-- gamed_provision may read a catalog row and set state, host_id,
-- published_port, and game_heartbeat. MariaDB requires SELECT on
-- every column named in the WHERE clause.
-- It may set opcode only to NULL. That consumes the request.
-- It may not set a new opcode, and it may not change names or the
-- requester. gameweb is the writer of those.
-- A bootstrap script still must not mark a catalog row ready.
-- Each grant is repeated for the socket account and the TCP account.

-- Schema privileges. No GRANT OPTION. auth/provisioning.txt names this list.
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'gamed_provision'@'localhost';
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'gamed_provision'@'%';

GRANT SELECT ON core.catalog TO 'gamed_provision'@'localhost';
GRANT SELECT ON core.catalog TO 'gamed_provision'@'%';
GRANT UPDATE (state, host_id, published_port, game_heartbeat, opcode)
  ON core.catalog TO 'gamed_provision'@'localhost';
GRANT UPDATE (state, host_id, published_port, game_heartbeat, opcode)
  ON core.catalog TO 'gamed_provision'@'%';

-- The master registers its host from master.conf and refreshes
-- the host heartbeat about once a minute.
GRANT SELECT ON core.hosts TO 'gamed_provision'@'localhost';
GRANT SELECT ON core.hosts TO 'gamed_provision'@'%';
GRANT INSERT (host_id, display_name, address, heartbeat)
  ON core.hosts TO 'gamed_provision'@'localhost';
GRANT INSERT (host_id, display_name, address, heartbeat)
  ON core.hosts TO 'gamed_provision'@'%';
GRANT UPDATE (display_name, address, heartbeat)
  ON core.hosts TO 'gamed_provision'@'localhost';
GRANT UPDATE (display_name, address, heartbeat)
  ON core.hosts TO 'gamed_provision'@'%';

-- A game config that omits ruleset_name or root_store_location is stopped
-- by the master. The logging thread records that stop here.
-- actor_user_id stays null, so this grant does not cover that column.
GRANT INSERT (actor, target, action, outcome)
  ON core.operator_audit TO 'gamed_provision'@'localhost';
GRANT INSERT (actor, target, action, outcome)
  ON core.operator_audit TO 'gamed_provision'@'%';
