-- Source against each existing game database:
--   mariadb testgame7 < lamp/migrate-admin-gc.sql
-- A second run is safe. ADD COLUMN IF NOT EXISTS skips a column
-- that is already present, and MODIFY restates the same nullability.
ALTER TABLE admin_log
  MODIFY COLUMN current_occ INT UNSIGNED NULL DEFAULT NULL,
  MODIFY COLUMN max_occ INT UNSIGNED NULL DEFAULT NULL,
  MODIFY COLUMN threshold_pct TINYINT UNSIGNED NULL DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS gc_count BIGINT UNSIGNED NULL DEFAULT NULL AFTER threshold_pct,
  ADD COLUMN IF NOT EXISTS gc_pause_ns BIGINT UNSIGNED NULL DEFAULT NULL AFTER gc_count,
  ADD COLUMN IF NOT EXISTS gc_tasks BIGINT UNSIGNED NULL DEFAULT NULL AFTER gc_pause_ns,
  ADD COLUMN IF NOT EXISTS gc_mailbox_full BIGINT UNSIGNED NULL DEFAULT NULL AFTER gc_tasks,
  ADD COLUMN IF NOT EXISTS gc_bytes BIGINT UNSIGNED NULL DEFAULT NULL AFTER gc_mailbox_full;
