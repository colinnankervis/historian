-- Status writes for the master daemon. Run as the operator.
-- masterd_provision may read a catalog row and set state, host_id,
-- published_port, and game_heartbeat. MariaDB requires SELECT on
-- every column named in the WHERE clause.
-- It may set opcode and agent_opcode only to NULL. That consumes
-- the request. It may set agent_state and agent_host_id.
-- It may not set a new opcode, and it may not change names or the
-- requester. gameweb is the writer of those.
-- A bootstrap script still must not mark a catalog row ready.
-- Each grant is repeated for the socket account and the TCP account.

-- Schema privileges. No GRANT OPTION. auth/provisioning.txt names this list.
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'masterd_provision'@'localhost';
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'masterd_provision'@'%';

GRANT SELECT ON core.catalog TO 'masterd_provision'@'localhost';
GRANT SELECT ON core.catalog TO 'masterd_provision'@'%';
GRANT UPDATE (state, host_id, published_port, game_heartbeat, opcode,
  agent_state, agent_host_id, agent_opcode)
  ON core.catalog TO 'masterd_provision'@'localhost';
GRANT UPDATE (state, host_id, published_port, game_heartbeat, opcode,
  agent_state, agent_host_id, agent_opcode)
  ON core.catalog TO 'masterd_provision'@'%';

-- The master registers its host from master.conf and refreshes
-- the host heartbeat about once a minute.
-- Role check for control opcodes. application_admin is the five
-- pair opcodes and start-agent, stop-agent, and restart-agent.
-- membership master is create-agent and delete-agent.
-- The admin check is a DEFINER function. A column SELECT on core.users
-- makes MariaDB refuse REFERENCES when this account creates a game
-- table whose foreign key points at users. Global REFERENCES does not
-- win while that column grant exists. masterd_provision has EXECUTE on
-- the function and no SELECT on core.users. Re-running this file
-- revokes a column SELECT left by an older copy.
DROP FUNCTION IF EXISTS core.user_is_application_admin;
DROP PROCEDURE IF EXISTS core.tmp_revoke_user_select;

DELIMITER //

CREATE DEFINER='colin'@'localhost'
FUNCTION core.user_is_application_admin(p_id BIGINT UNSIGNED)
RETURNS TINYINT
SQL SECURITY DEFINER
READS SQL DATA
COMMENT '1 when that user is an application admin'
BEGIN
  DECLARE v_flag TINYINT DEFAULT 0;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_flag = 0;

  IF p_id IS NULL OR p_id = 0 THEN
    RETURN 0;
  END IF;
  SELECT application_admin INTO v_flag
    FROM core.users
    WHERE id = p_id;
  IF v_flag = 1 THEN
    RETURN 1;
  END IF;
  RETURN 0;
END //

CREATE PROCEDURE core.tmp_revoke_user_select()
SQL SECURITY INVOKER
BEGIN
  DECLARE CONTINUE HANDLER FOR 1141, 1147 BEGIN END;

  REVOKE SELECT (id, application_admin) ON core.users FROM 'masterd_provision'@'localhost';
  REVOKE SELECT (id, application_admin) ON core.users FROM 'masterd_provision'@'%';
END //

DELIMITER ;

CALL core.tmp_revoke_user_select();
DROP PROCEDURE core.tmp_revoke_user_select;

GRANT EXECUTE ON FUNCTION core.user_is_application_admin TO 'masterd_provision'@'localhost';
GRANT EXECUTE ON FUNCTION core.user_is_application_admin TO 'masterd_provision'@'%';
GRANT SELECT (user_id, catalog_id, member_role)
  ON core.membership TO 'masterd_provision'@'localhost';
GRANT SELECT (user_id, catalog_id, member_role)
  ON core.membership TO 'masterd_provision'@'%';

GRANT SELECT ON core.hosts TO 'masterd_provision'@'localhost';
GRANT SELECT ON core.hosts TO 'masterd_provision'@'%';
GRANT INSERT (host_id, display_name, address, control_port,
  core_daemons_supervise, agent_supervise, heartbeat)
  ON core.hosts TO 'masterd_provision'@'localhost';
GRANT INSERT (host_id, display_name, address, control_port,
  core_daemons_supervise, agent_supervise, heartbeat)
  ON core.hosts TO 'masterd_provision'@'%';
GRANT UPDATE (display_name, address, control_port,
  core_daemons_supervise, agent_supervise, heartbeat)
  ON core.hosts TO 'masterd_provision'@'localhost';
GRANT UPDATE (display_name, address, control_port,
  core_daemons_supervise, agent_supervise, heartbeat)
  ON core.hosts TO 'masterd_provision'@'%';

-- A game config that omits ruleset_name or root_store_location is stopped
-- by the master. The logging thread records that stop here. The same
-- insert records supervise and each host start or stop.
-- actor_user_id stays null, so this grant does not cover that column.
GRANT INSERT (actor, target, action, outcome)
  ON core.operator_audit TO 'masterd_provision'@'localhost';
GRANT INSERT (actor, target, action, outcome)
  ON core.operator_audit TO 'masterd_provision'@'%';

-- The communication daemon reads membership while choosing a game.
-- This is not applied by core.grant_game_accounts.
GRANT SELECT ON core.membership TO 'gamed_comm'@'localhost';
GRANT SELECT ON core.membership TO 'gamed_comm'@'%';

-- A player belief directory is core.users.username.
-- Column SELECT only. masterd_provision does not receive it.
GRANT SELECT (id, username) ON core.users TO 'gamed_comm'@'localhost';
GRANT SELECT (id, username) ON core.users TO 'gamed_comm'@'%';

-- The daemon loads this once, before accept. A listed address is
-- not under the per-address handshake cap. Column SELECT only.
GRANT SELECT (address) ON core.hosts TO 'gamed_comm'@'localhost';
GRANT SELECT (address) ON core.hosts TO 'gamed_comm'@'%';

-- The master writes supervise and each host start or stop on the
-- provisioning connection above. The plane host does not write
-- this table. It reads the catalog database name when agenthost.conf
-- omits it. These selects are not applied by core.grant_game_accounts.
GRANT SELECT (database_name, game_name, config_name)
  ON core.catalog TO 'gamed_agent'@'localhost';
GRANT SELECT (database_name, game_name, config_name)
  ON core.catalog TO 'gamed_agent'@'%';
