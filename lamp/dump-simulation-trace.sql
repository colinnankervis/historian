-- Dump simulation_trace for a determinism compare.
-- Edit the database name and the outfile path before running.
-- The path has to sit inside secure_file_priv.
-- A DBA may TRUNCATE simulation_trace at any time.
-- Two runs with the same seed and the same command log match on
-- every column except created_at. That column is wall-clock.
-- The compare is:
--   SELECT * FROM simulation_trace ORDER BY sim_tick, id;

SELECT id, sim_tick, generation, world_version, event_kind, actor_id, caste_id,
       action, action_id, target, target_id, target_kind, target_actor_id,
       entity_id, entity_kind, x, y, amount, source,
       old_value, new_value, detail, outcome, log_rank, created_at
  INTO OUTFILE '/var/lib/mysql-files/simulation_trace.tsv'
  FIELDS TERMINATED BY '\t'
  LINES TERMINATED BY '\n'
  FROM game_alpha.simulation_trace
  ORDER BY sim_tick, id;
