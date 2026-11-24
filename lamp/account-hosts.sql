-- TCP row for each application account.
-- Run as the operator, through the socket, after the five
-- @localhost accounts exist and before any GRANT to @'%'.
--
-- @localhost is the socket. @'%' is any TCP client. The password
-- hash and plugin are copied from the socket account. A later
-- password change has to be applied to both rows. This script
-- does not replace a TCP row that is already there.
-- The operator account stays @localhost. It is the Unix socket
-- login and is not copied.
-- The temporary procedure is created in the mysql schema because
-- this script runs before core exists. It is dropped before the
-- script ends.

USE mysql;
DROP PROCEDURE IF EXISTS tmp_clone_tcp;

DELIMITER //

CREATE PROCEDURE tmp_clone_tcp(IN p_user VARCHAR(32))
SQL SECURITY INVOKER
BEGIN
  DECLARE v_plugin VARCHAR(64) DEFAULT NULL;
  DECLARE v_auth TEXT DEFAULT NULL;
  DECLARE v_exists INT DEFAULT 0;

  DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
      SET v_plugin = NULL;
      SET v_auth = NULL;
    END;

  SELECT plugin, authentication_string INTO v_plugin, v_auth
    FROM mysql.user
    WHERE user = p_user AND host = 'localhost';

  IF v_plugin IS NULL OR v_auth IS NULL OR CHAR_LENGTH(v_auth) < 1 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'socket account is missing';
  END IF;

  SELECT COUNT(*) INTO v_exists
    FROM mysql.user
    WHERE user = p_user AND host = '%';

  IF v_exists = 0 THEN
    SET @clone_sql = CONCAT(
      'CREATE USER ''', p_user, '''@''%'' IDENTIFIED VIA ',
      v_plugin, ' USING ''', v_auth, '''');
    PREPARE clone_stmt FROM @clone_sql;
    EXECUTE clone_stmt;
    DEALLOCATE PREPARE clone_stmt;
  END IF;
END
//

DELIMITER ;

CALL tmp_clone_tcp('masterd_provision');
CALL tmp_clone_tcp('gamed_comm');
CALL tmp_clone_tcp('gamed_sim');
CALL tmp_clone_tcp('gamed_agent');
CALL tmp_clone_tcp('gamed_message');
CALL tmp_clone_tcp('gameweb');
DROP PROCEDURE tmp_clone_tcp;

-- Schema privileges. No GRANT OPTION. These do not need core.
-- A cnf host that is an IP connects as @'%' , so this row must be
-- able to create the database before grant-provision.sql can run.
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'masterd_provision'@'localhost';
GRANT CREATE, DROP, REFERENCES, INDEX, ALTER, SHOW DATABASES,
  CREATE TEMPORARY TABLES, LOCK TABLES, CREATE VIEW, SHOW VIEW, TRIGGER
  ON *.* TO 'masterd_provision'@'%';
