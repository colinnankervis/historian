# Log columns for world-version and agent-version

Companion to protocol `docs/architecture/versions.md`.

## simulation_log and simulation_trace

Both tables already have a `world_version` column. Today the writer
stamps `generation` into that column. Retarget the writer so the
column holds the real `world_version` from the simulation counters.
Do not add a second column. Do not rename it.

## agent_log

Add two nullable columns:

| column | type | purpose |
|--------|------|---------|
| world_version | bigint unsigned | the world-version stamped on the view |
| agent_version | bigint unsigned | the agent-version stamped on the view |

Keep the existing `generation` column. It remains the snapshot publish
counter. Old rows stay valid (new columns nullable).

## Done

- `simulation_log.world_version` and `simulation_trace.world_version`
  hold the real counter, not `generation`.
- `agent_log` has `world_version` and `agent_version` filled on think rows.
