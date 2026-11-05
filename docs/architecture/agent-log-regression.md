# Agent log columns for the regression floor

Additive changes to `agent_log` so the puppet can write a narrating trace.
Existing rows stay valid. All new columns are nullable.

## Columns

| column | type | purpose |
|--------|------|---------|
| sketch_id | varchar(64) | e.g. `haul/gather-and-deliver` |
| cursor | varchar(32) | current step name |
| revision | int unsigned | sketch revision |
| resume_token | varchar(255) | opaque token echoed on reject |
| reject_reason | varchar(32) | `target-invalidated`, `no-route`, `stale-version`, `expired`, … |
| affordance_id | varchar(32) | the affordance the request named |
| request_seq | bigint unsigned | Lisp’s own sequence number |

## Insert path

The worker logger already inserts `sim_tick`, `generation`, `event_kind`, `agent_id`, `action`, `command`, `target`, `target_kind`, `comment`, `outcome`.
Extend the INSERT (and the slot the pool thread fills) with the new columns.
The calling thread copies the extra fields; the logger thread still never reads the view or the sketch.
Keep the existing free-form text parsing for `action` / `command` / `target` / `comment` so old log lines continue to work.

`event_kind` stays `think` for these rows.

## Done

A harvest loop produces rows that contain `sketch_id`, `cursor`, and (on a reject) `reject_reason`.
The old columns still parse.
