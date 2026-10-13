-- One-time change for a core database created before opcode existed.
-- Run once, as the operator. Catalog rows are not marked ready.
-- host_id stays empty until a daemon binds the listener.
-- opcode is the control request. The architecture note calls teardown
-- destroy. The panel stores that request as delete.

USE core;

ALTER TABLE catalog
  DROP FOREIGN KEY catalog_host;

ALTER TABLE catalog
  MODIFY host_id VARCHAR(32) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL;

ALTER TABLE catalog
  ADD CONSTRAINT catalog_host FOREIGN KEY (host_id) REFERENCES hosts (host_id);

ALTER TABLE catalog
  ADD COLUMN opcode VARCHAR(16) CHARACTER SET ascii COLLATE ascii_bin NULL DEFAULT NULL AFTER state;

ALTER TABLE catalog
  ADD CONSTRAINT catalog_opcode_known CHECK (
    opcode IS NULL OR opcode IN ('create', 'delete', 'start', 'stop', 'restart')
  );
