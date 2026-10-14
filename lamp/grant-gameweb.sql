-- DML for the lobby panel. gameweb does not advance catalog rows,
-- and it cannot update or delete operator_audit.
-- Run as the operator.

GRANT SELECT ON core.users TO 'gameweb'@'localhost';
GRANT SELECT ON core.hosts TO 'gameweb'@'localhost';
GRANT SELECT ON core.catalog TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON core.board_thread TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON core.board_post TO 'gameweb'@'localhost';
GRANT SELECT, INSERT, DELETE ON core.message TO 'gameweb'@'localhost';
GRANT SELECT, INSERT ON core.operator_audit TO 'gameweb'@'localhost';

-- Signup and the admin user list. gameweb may insert a password hash.
-- It may update only the application-admin flag.
GRANT INSERT (username, password_hash) ON core.users TO 'gameweb'@'localhost';
GRANT DELETE ON core.users TO 'gameweb'@'localhost';
GRANT UPDATE (application_admin) ON core.users TO 'gameweb'@'localhost';

-- Game master is a membership row. Application admin is the users flag.
GRANT SELECT, INSERT, UPDATE, DELETE ON core.membership TO 'gameweb'@'localhost';

-- A pending catalog request. The default state is pending.
-- gameweb sets opcode. The master clears it. gameweb cannot write
-- host, port, heartbeat, or state.
GRANT INSERT (game_name, database_name, config_name, requester_id, opcode)
  ON core.catalog TO 'gameweb'@'localhost';
GRANT UPDATE (opcode) ON core.catalog TO 'gameweb'@'localhost';
