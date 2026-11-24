-- Remove one catalog row after the master has dropped its database.
-- Run as the operator. The master calls this procedure. It does not
-- replace the master's DROP DATABASE.
--
-- SQL SECURITY DEFINER. The definer is colin@localhost.
-- masterd_provision has EXECUTE and no DELETE on core.catalog.
-- The row must be destroy-requested with opcode delete, and the
-- named database must already be gone. Membership follows the row.
-- This procedure does not create or drop a database, grant, or
-- mark a row ready.

DELIMITER //

CREATE OR REPLACE DEFINER='colin'@'localhost'
PROCEDURE core.remove_game_row (IN p_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
COMMENT 'Delete one destroy-requested catalog row'
BEGIN
  DECLARE v_database VARCHAR(64) DEFAULT NULL;
  DECLARE v_schemas INT DEFAULT 0;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_database = NULL;

  IF p_id IS NULL OR p_id < 1 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'catalog id refused';
  END IF;

  SELECT database_name INTO v_database
    FROM core.catalog
    WHERE id = p_id
      AND state = 'destroy-requested'
      AND opcode = 'delete';

  IF v_database IS NULL
     OR CHAR_LENGTH(v_database) < 1
     OR CHAR_LENGTH(v_database) > 32
     OR v_database NOT REGEXP '^[A-Za-z][A-Za-z0-9_]{0,31}$'
     OR LOWER(v_database) IN (
          'core',
          'mysql',
          'information_schema',
          'performance_schema',
          'sys'
        )
  THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'catalog row is not destroy-requested';
  END IF;

  SELECT COUNT(*) INTO v_schemas
    FROM information_schema.SCHEMATA
    WHERE SCHEMA_NAME = v_database;

  IF v_schemas <> 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'game database still exists';
  END IF;

  DELETE FROM core.catalog
    WHERE id = p_id
      AND state = 'destroy-requested'
      AND opcode = 'delete';

  IF ROW_COUNT() <> 1 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'catalog row was not removed';
  END IF;
END
//

DELIMITER ;

GRANT EXECUTE ON PROCEDURE core.remove_game_row
  TO 'masterd_provision'@'localhost';
GRANT EXECUTE ON PROCEDURE core.remove_game_row
  TO 'masterd_provision'@'%';
