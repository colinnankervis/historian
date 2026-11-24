-- Clean the lab databases and the six application accounts.
-- Run as the operator, through the socket, with the master stopped.
--
-- REVOKE ALL PRIVILEGES, GRANT OPTION removes every privilege from
-- that account. It has no ON clause. Table, column, and routine
-- grants survive DROP DATABASE, and a column SELECT on core.users
-- makes the next foreign key fail with ERROR 1142 even when
-- REFERENCES is granted on *.*. This revoke is what clears them.
-- A missing account row is error 1269 and is skipped.
--
-- Game databases are dropped before core. A game table references
-- core.users. The six accounts are not dropped and their passwords
-- are not changed. /home/gamed is not touched. A database name that
-- is not a letter followed by letters, digits, and underscore stops
-- the script and is left in place.
--
-- The temporary procedure lives in mysql because core may not exist.
-- It is dropped before this script ends. lamp/account-hosts.sql is
-- the next step. It puts the schema grants back.

USE mysql;
DROP PROCEDURE IF EXISTS tmp_clean;

DELIMITER //

CREATE PROCEDURE tmp_clean()
SQL SECURITY INVOKER
BEGIN
  DECLARE v_name VARCHAR(64);
  DECLARE v_sql TEXT;

  DECLARE CONTINUE HANDLER FOR 1269 BEGIN END;

  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'masterd_provision'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'masterd_provision'@'%';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gameweb'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gameweb'@'%';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_comm'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_comm'@'%';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_sim'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_sim'@'%';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_agent'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_agent'@'%';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_message'@'localhost';
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'gamed_message'@'%';

  REPEAT
    SET v_name = NULL;
    BEGIN
      DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_name = NULL;
      SELECT schema_name INTO v_name
        FROM information_schema.schemata
        WHERE schema_name NOT IN (
          'mysql', 'information_schema', 'performance_schema', 'sys', 'core'
        )
        LIMIT 1;
    END;
    IF v_name IS NOT NULL THEN
      IF v_name NOT REGEXP '^[A-Za-z][A-Za-z0-9_]{0,63}$' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'database name is not a plain identifier';
      END IF;
      SET v_sql = CONCAT('DROP DATABASE `', v_name, '`');
      PREPARE tmp_drop FROM v_sql;
      EXECUTE tmp_drop;
      DEALLOCATE PREPARE tmp_drop;
    END IF;
  UNTIL v_name IS NULL END REPEAT;

  DROP DATABASE IF EXISTS core;
END
//

DELIMITER ;

CALL tmp_clean();
DROP PROCEDURE tmp_clean;
