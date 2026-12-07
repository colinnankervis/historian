-- Apply the per-database privilege list to one catalog database.
-- The lists stay in lamp/grant-gameweb-active.sql,
-- lamp/grant-gameweb-logs.sql, lamp/grant-comm.sql,
-- lamp/grant-sim.sql, lamp/grant-agent.sql, lamp/grant-message.sql,
-- and the GRANT tail of lamp/bootstrap-game.sql.
-- This procedure is what applies them.
--
-- SQL SECURITY DEFINER. The definer is colin@localhost.
-- masterd_provision has EXECUTE on this procedure and no GRANT OPTION.
-- The master creates the tables, calls this procedure, and skips
-- every GRANT line. Run it once for a database created before that
-- call, after its tables exist.
--
-- The argument is the catalog database_name. A leading letter, then
-- letters, digits, and underscore, at most 32 characters. core, mysql,
-- information_schema, performance_schema, and sys are refused.
-- The identifier is quoted only after that check.
--
-- This procedure does not create users, set passwords, create or drop
-- databases, write the catalog, or mark a row ready. GRANT is
-- idempotent. A missing named table fails the call.
-- Each privilege is granted to @localhost and to @'%'.
-- SELECT on core.membership for gamed_comm stays in lamp/grant-provision.sql.

DELIMITER //

CREATE OR REPLACE DEFINER='colin'@'localhost'
PROCEDURE core.grant_game_accounts (IN p_database VARCHAR(64))
SQL SECURITY DEFINER
COMMENT 'Apply per-database grants for one catalog database'
BEGIN
  DECLARE n INT DEFAULT 0;
  DECLARE h INT DEFAULT 0;
  DECLARE host_name VARCHAR(16);

  BEGIN
    DECLARE CONTINUE HANDLER FOR 1243 BEGIN END;
    DEALLOCATE PREPARE hg_grant;
  END;

  IF p_database IS NULL
     OR CHAR_LENGTH(p_database) < 1
     OR CHAR_LENGTH(p_database) > 32
     OR p_database NOT REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
     OR p_database REGEXP '[^A-Za-z0-9_]'
     OR LOWER(p_database) IN (
          'core',
          'mysql',
          'information_schema',
          'performance_schema',
          'sys'
        )
  THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'database name refused';
  END IF;

  WHILE h < 2 DO
    SET h = h + 1;
    IF h = 1 THEN
      SET host_name = 'localhost';
    ELSE
      SET host_name = '%';
    END IF;
    SET n = 0;
    WHILE n < 47 DO
      SET n = n + 1;
      SET @hg_sql = CASE n
        WHEN 1 THEN CONCAT(
          'GRANT INSERT, UPDATE ON `', p_database,
          '`.active_player TO ''gameweb''@''', host_name, '''')
        WHEN 2 THEN CONCAT(
          'GRANT SELECT (id, user_id, expires_at, non_expiring, created_at) ON `',
          p_database, '`.active_player TO ''gameweb''@''', host_name, '''')
        WHEN 3 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.agent_log TO ''gameweb''@''', host_name, '''')
        WHEN 4 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.communication_log TO ''gameweb''@''', host_name, '''')
        WHEN 5 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.simulation_log TO ''gameweb''@''', host_name, '''')
        WHEN 6 THEN CONCAT(
          'GRANT SELECT, INSERT ON `', p_database,
          '`.board_thread TO ''gameweb''@''', host_name, '''')
        WHEN 7 THEN CONCAT(
          'GRANT SELECT, INSERT ON `', p_database,
          '`.board_post TO ''gameweb''@''', host_name, '''')
        WHEN 8 THEN CONCAT(
          'GRANT SELECT, INSERT, DELETE ON `', p_database,
          '`.message TO ''gameweb''@''', host_name, '''')
        WHEN 9 THEN CONCAT(
          'GRANT SELECT, DELETE ON `', p_database,
          '`.active_player TO ''gamed_comm''@''', host_name, '''')
        WHEN 10 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.communication_log TO ''gamed_comm''@''', host_name, '''')
        WHEN 11 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.simulation_log TO ''gamed_sim''@''', host_name, '''')
        WHEN 12 THEN CONCAT(
          'GRANT DELETE ON `', p_database,
          '`.active_player TO ''gamed_comm''@''', host_name, '''')
        WHEN 13 THEN CONCAT(
          'GRANT UPDATE (expires_at) ON `', p_database,
          '`.active_player TO ''gamed_comm''@''', host_name, '''')
        WHEN 14 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.agent TO ''gamed_comm''@''', host_name, '''')
        WHEN 15 THEN CONCAT(
          'GRANT SELECT (id, agent_name, config_name, created_at) ON `',
          p_database, '`.agent TO ''gameweb''@''', host_name, '''')
        WHEN 16 THEN CONCAT(
          'GRANT SELECT, INSERT, DELETE ON `', p_database,
          '`.agent TO ''masterd_provision''@''', host_name, '''')
        WHEN 17 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.player_profile TO ''gamed_comm''@''', host_name, '''')
        WHEN 18 THEN CONCAT(
          'GRANT SELECT (agent_id, belief_map, agent_name, created_at, updated_at) ON `',
          p_database, '`.agent_profile TO ''gamed_comm''@''', host_name, '''')
        WHEN 19 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.caste TO ''gameweb''@''', host_name, '''')
        WHEN 20 THEN CONCAT(
          'GRANT SELECT, INSERT, UPDATE (user_id, display_name, belief_map, created_at, updated_at, spawn_x, spawn_y) ON `',
          p_database, '`.player_profile TO ''gameweb''@''', host_name, '''')
        WHEN 21 THEN CONCAT(
          'GRANT SELECT (agent_id, belief_map, agent_name, created_at, updated_at) ON `',
          p_database, '`.agent_profile TO ''gameweb''@''', host_name, '''')
        WHEN 22 THEN CONCAT(
          'GRANT INSERT, UPDATE (agent_id, belief_map, agent_name) ON `',
          p_database, '`.agent_profile TO ''gameweb''@''', host_name, '''')
        WHEN 23 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.worker_slot TO ''gameweb''@''', host_name, '''')
        WHEN 24 THEN CONCAT(
          'GRANT SELECT, INSERT, DELETE ON `', p_database,
          '`.agent_profile TO ''masterd_provision''@''', host_name, '''')
        WHEN 25 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.simulation_trace TO ''gamed_sim''@''', host_name, '''')
        WHEN 26 THEN CONCAT(
          'GRANT SELECT (id, agent_name, config_name) ON `', p_database,
          '`.agent TO ''gamed_agent''@''', host_name, '''')
        WHEN 27 THEN CONCAT(
          'GRANT SELECT, INSERT, UPDATE, DELETE ON `', p_database,
          '`.caste TO ''gamed_agent''@''', host_name, '''')
        WHEN 28 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.agent_log TO ''gamed_agent''@''', host_name, '''')
        WHEN 29 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.simulation_trace TO ''gameweb''@''', host_name, '''')
        WHEN 30 THEN CONCAT(
          'GRANT SELECT, INSERT, UPDATE, DELETE ON `', p_database,
          '`.worker_slot TO ''gamed_agent''@''', host_name, '''')
        WHEN 31 THEN CONCAT(
          'GRANT SELECT (id, agent_id, display_name) ON `', p_database,
          '`.caste TO ''gamed_comm''@''', host_name, '''')
        WHEN 32 THEN CONCAT(
          'GRANT SELECT (worker_name, slot, caste_id, script) ON `', p_database,
          '`.worker_slot TO ''gamed_comm''@''', host_name, '''')
        WHEN 33 THEN CONCAT(
          'GRANT SELECT, INSERT, UPDATE, DELETE ON `', p_database,
          '`.team TO ''gameweb''@''', host_name, '''')
        WHEN 34 THEN CONCAT(
          'GRANT SELECT, INSERT, UPDATE, DELETE ON `', p_database,
          '`.team_member TO ''gameweb''@''', host_name, '''')
        WHEN 35 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.team TO ''gamed_comm''@''', host_name, '''')
        WHEN 36 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.team_member TO ''gamed_comm''@''', host_name, '''')
        WHEN 37 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.team TO ''gamed_message''@''', host_name, '''')
        WHEN 38 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.team_member TO ''gamed_message''@''', host_name, '''')
        WHEN 39 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.message_log TO ''gamed_message''@''', host_name, '''')
        WHEN 40 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.message_log TO ''gameweb''@''', host_name, '''')
        WHEN 41 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.admin_log TO ''gamed_sim''@''', host_name, '''')
        WHEN 42 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.admin_log TO ''gamed_comm''@''', host_name, '''')
        WHEN 43 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.admin_log TO ''gamed_message''@''', host_name, '''')
        WHEN 44 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.admin_log TO ''gamed_agent''@''', host_name, '''')
        WHEN 45 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.admin_log TO ''gameweb''@''', host_name, '''')
        WHEN 46 THEN CONCAT(
          'GRANT INSERT ON `', p_database,
          '`.agent_error_log TO ''gamed_agent''@''', host_name, '''')
        WHEN 47 THEN CONCAT(
          'GRANT SELECT ON `', p_database,
          '`.agent_error_log TO ''gameweb''@''', host_name, '''')
      END;
      PREPARE hg_grant FROM @hg_sql;
      EXECUTE hg_grant;
      DEALLOCATE PREPARE hg_grant;
    END WHILE;
  END WHILE;

  SET @hg_sql = NULL;
END
//

DELIMITER ;

GRANT EXECUTE ON PROCEDURE core.grant_game_accounts
  TO 'masterd_provision'@'localhost';
GRANT EXECUTE ON PROCEDURE core.grant_game_accounts
  TO 'masterd_provision'@'%';
