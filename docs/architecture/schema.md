Schema
======

One MariaDB server. A `core` database holds things that exist once.
Each game instance is its own database. MySQL stores game data. It is
not the source of operator configuration.

Names
-----

Database names and config names use one short pattern: a leading
letter, then letters, digits, and underscore. They may differ. The
default is that they match. System names are refused: `core`,
`mysql`, `information_schema`, `performance_schema`, `sys`.

Core
----

Identity. One user row. Username is ASCII alphanumeric, at most 20
characters. Password is ASCII alphanumeric or one agreed punctuation
set, at most 20 characters, stored as the full `password_hash`
result. Email confirmation is postponed.

Membership. Which user is in which game, and in what role.
Application admin is a core flag. Game master is a membership role
on one game.

Catalog. Game name, database name, config name, state, opcode, requester.
`game_name` is `ascii_bin`, so the match is case-sensitive, and it
is not unique. The shape is a leading letter, then letters, digits,
and underscore, at most 32 characters. `database_name` is the unique
name. The daemon adds host id, published port, and a game heartbeat
after it binds the listener. The port comes from the topology range.
`agent_host_id`, `agent_state`, and `agent_opcode` are the plane
host on that game. `agent_state` is `stopped`, `ready`, or `failed`.
`ready` means the plane-host pid is alive. `opcode` is the pair
request. `agent_opcode` is the plane-host request. No path. No
typed address. No ruleset.

Host directory. One row per master daemon: host id, display name,
address, control port, `pair_supervise`, `agent_supervise`, and
heartbeat. `address` is the bind address. The control listener
uses that address and `control_port`. Written only by the daemon
that registered it.

Lobby board and private messages. Same table shape as the in-game
board, in this database, not a scope column.

Operator audit. One row per completed action. Actor, target, action,
outcome. No password, token, or hash. PHP inserts for DML it
committed. The daemon inserts for DDL and signals, and one row when
a game config omits `ruleset_name` or `root_store_location`: action
`config`, outcome `no_ruleset`, `no_map`, or `no_ruleset_map`.
`gameweb` cannot update or delete these rows.

Game database
-------------

Active-player rows. One row per `user_id`. SHA-256 of the raw game
key, stored as 64 lowercase hex characters, plus expiry and user id.
Join updates that row in place. Disconnect deletes it. `non_expiring`
is a player-row flag. A player login with that flag set is denied.
The raw key is not stored. `expires_at` is a 24-hour safety net.
Agents do not use this table.

Player profile. One row per `user_id` when a game master has set
a display name or a spawn. `spawn_location` is `VARCHAR(64)` and
may be null. `display_name` is `VARCHAR(32)` `ascii_bin` and may
be null. A missing row is a successful login with an empty HELLO
name and an empty spawn. The simulation does not write this table.
MySQL is read at login and is not in the game loop.

In-game board and private messages.

Communication log. Event kind, an optional user id, an optional
agent id, and an optional family id. The kinds are `request`,
`connection`, `disconnection`, `denial`, `disconnect_client`,
`disconnect_idle`, `disconnect_expiry`, `disconnect_second_login`,
`disconnect_error`, and `disconnect_kick`. A denial before a match
has no user id, no agent id, and no family id. An agent event
stores `agent.id` and leaves `user_id` and `family_id` null. A
family event stores `family.id` and leaves `user_id` and `agent_id`
null. Neither id is a `core.users` id. Deleting the agent sets
`agent_id` null. Deleting the family sets `family_id` null. The
foreign keys are added after `agent` and `family` exist. A denial
row has no key and no hash.

Simulation log. The simulation account inserts it. The high-level
table stays on. Columns are `sim_tick`, `generation`,
`world_version`, `event_kind`, optional `actor_user_id`, `action`,
optional `target`, optional `target_kind`, `outcome`, and
`created_at`. `generation` is the world's generation counter at
the moment the event is stamped. It is null only on a row that
predates the column. `world_version` stays the world counter.
`target_kind` is the ruleset designation of that target (`10`
deer, `11` meat, `20` hall, `30` body) and is null when the row
has no entity target. `event_kind` is
`world_start`, `world_stop`, `session_start`, `session_stop`,
`season`, `battle`, `first_contact`, `entity_created`,
`entity_destroyed`, `entity_released`, `trace_mode`,
`trace_target`, or `log_drop`.

Simulation trace. The same account inserts it while the game
config key `simulation_trace` is on. Columns are `sim_tick`,
`generation`, `world_version`, `event_kind`, optional `actor_id`,
optional `target_id`, optional `target_kind`, `action_id`, and
`entity_id`, optional `old_value`, `new_value`, and `detail`,
`log_rank` from 1 to 9, and `created_at`. `generation` is the
same stamp as the simulation log.
`event_kind` adds `command_rejected`, `command_accepted`,
`position_settled`, `inventory_change`, `vitals_change`, and
`affordance_rebuilt`, and leaves out `log_drop`. `gameweb` does
not select this table. `lamp/dump-simulation-trace.sql` writes a
delimited file. A DBA may truncate the table. Two runs with the
same seed and the same command log match when ordered by
`sim_tick`, then `id`, aside from `created_at`.

Agent log. The agent account inserts it. Columns are `sim_tick`,
`generation`, `world_version`, `agent_version`, `event_kind`,
optional `agent_id`, `action`, optional `command`, optional
`target`, optional `target_kind`, optional `comment`, `outcome`,
and `created_at`. `event_kind` is `host`,
`worker`, `think`, or `log_drop`. `command` is the small return
code on a think row and null on the others. `target` is a short
name or object id. `target_kind` is the ruleset designation of
that object (`10` deer, `11` meat, `20` hall, `30` body) and is
null when the target is not an entity in the published view. A
host row and a worker row leave it null. `comment` is the remark.
`agent_id` references `agent(id)` and is
set null when that agent row is deleted. A host row leaves
`agent_id` null and stores `sim_tick` 0 and `generation` 0.
`generation` is the published view generation. `world_version`
and `agent_version` are the counters from that view. A host row
leaves both null.
Additional nullable columns for the regression-floor narrating trace
(`sketch_id`, `cursor`, `revision`, `resume_token`, `reject_reason`,
`affordance_id`, `request_seq`) are specified in
`docs/architecture/agent-log-regression.md`.
`CREATE TABLE IF NOT EXISTS` leaves a table that is already there.
`TRUNCATE` can be refused because of the foreign key, and those
rows stay. `DELETE FROM agent_log` clears the child table. The
logs page reads the table on each request.

Agent identity. One row per agent in that game's database:
`agent_name`, `config_name` (the same name), and `key_hash`.
`key_hash` is SHA-256 of the 32 raw key bytes, stored as 64
lowercase hex characters, with no salt. The column is
`VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL`,
with `UNIQUE KEY agent_key (key_hash)`. There is no `expires_at`
and no `non_expiring` column. The raw key is not stored. The
master that supervises agents writes it on that machine as
`/home/gamed/<config_name>/agent/<agent_name>.key`, mode 0400.
The file is three lines: `key=` and those 64 hex digits of the
raw bytes, `host=` the game host's registered address, and `port=` the
game's published port. The game keeps that port across stop,
failure, and a later start. The master writes the file while
that port is set. The directory is mode 0700.
PHP does not write that path and does not receive the key. A later options file may be `<agent_name>.conf`.
This cut does not create one. Create-agent refuses when
`<agent_name>.key` is already present, including a file left from
an earlier row, or when `family.family_name` already has the name.
stderr is `catalog <id> agent name taken`. The opcode is cleared
and no row is inserted. The master records that refusal in
`core.operator_audit` as action `create-agent`, outcome
`name-taken`, actor the host id. Another create refusal uses
outcome `refused`. PHP records outcome `ok` only after the agent
row is visible. Create-agent and delete-agent are
`agent_opcode` values. They do not change catalog state or
`agent_state`. Application admin or a game master of that game
may send them. The account is not a row in `core.hosts`.

Agent profile. One row per `agent_id`, cascading when the agent
row is deleted. `agent_name` is the editable display name, copied
from `agent.agent_name` when the master inserts the row.
`spawn_location` starts null. This table has no `key_hash`. Login
still matches `agent.key_hash`. Changing the display name does not
rename the key file. The master inserts the row. PHP may update
the display name and the spawn.

Family. One row per family in that game: `family_name`, `key_hash`,
and an optional `spawn_location` (the home base). `key_hash` is the
same 64 lowercase hex form as `agent.key_hash`. The raw key is not
stored. The master writes
`/home/gamed/<config_name>/agent/<family_name>.key`, mode 0400,
the same three-line file. PHP does not write that path and
does not receive the key. PHP may update `spawn_location` and may
not update `family_name` or `key_hash`. The HELLO name is
`family_name`. Create-family and delete-family are `agent_opcode`
values. They do not change catalog state or `agent_state`. The
same role rule as create-agent applies. A name may not collide with `agent.agent_name` or an
existing `<family_name>.key`, including a file left from an earlier
row. stderr is `catalog <id> family name taken`. The opcode is
cleared and no row is inserted. The master records that refusal
as action `create-family`, outcome `name-taken`, actor the host
id. Another create refusal uses outcome `refused`. PHP records
outcome `ok` only after the family row is visible.

Family actor. The running bootstrap still creates `family_actor`:
one row per caste template, `actor_base` at least 1, unique on
`(family_id, caste)` and `(family_id, actor_name)`, at most 16
rows loaded at type 3 login. The caste cut removes that table.
Nothing reads it at login.

That cut adds `caste` and `worker_slot`, specified in agent
`phase2b-worker-demux.md`. `caste` is one row per loaded family
army: `id`, `family_id`, `caste_type`, `ordinal`. `worker_slot`
is the host grid, including empty slots, and records which agent
or caste occupies each slot and the roster cap. The agenthost is
the only writer. `gameweb` may select both for a later card.
Unit bodies are not rows in either table.

Privileges
----------

`gameweb` does DML. It may insert a pending catalog row and set
`opcode` and `agent_opcode`. It may read host, port, and config
name. It may not clear those opcodes, create or drop a database,
advance status or `agent_state`, refresh a heartbeat, or publish
an endpoint.

The master daemon account does DDL and those status writes. It
calls `core.grant_game_accounts` after the tables exist, and
`core.remove_game_row` after it has dropped the database. It
clears `opcode` when the pair row is finished, and `agent_opcode`
when the plane-host row is finished. A successful delete
removes the row instead. Create-agent, delete-agent, create-family, and delete-family clear
`agent_opcode` and leave `state` and `agent_state` as they were. The provisioning account
may `SELECT`, `INSERT`, and `DELETE` that game's `agent` table,
`family` table, and `agent_profile` table.
It calls `core.user_is_application_admin` for the admin check.
That function is `SQL SECURITY DEFINER`. The account has `EXECUTE`
on it and no `SELECT` on `core.users`. A column `SELECT` on
`core.users` makes MariaDB deny `REFERENCES` when this account
creates a game table whose foreign key points at `users`. It may
`SELECT` `user_id`, `catalog_id`, and `member_role` on
`core.membership`, so it can check a game master.
`gameweb` may `SELECT` `id`, `agent_name`, `config_name`, and
`created_at` on `agent`. That select omits `key_hash`.
`gameweb` may `SELECT`, `INSERT`, and `UPDATE` `player_profile`
(`user_id`, `spawn_location`, `display_name`, `created_at`,
`updated_at`). It may `SELECT` `agent_profile` and `INSERT` or
`UPDATE` `agent_id`, `spawn_location`, and `agent_name`. It may
`SELECT` `id`, `family_name`, `spawn_location`, `created_at`, and
`updated_at` on `family`, and `UPDATE` only `spawn_location`.
That select omits `key_hash`. The running grants still let it
`SELECT`, `INSERT`, `UPDATE`, and `DELETE` `family_actor`. The
caste cut drops that write. `gameweb` selects `caste` and
`worker_slot` and does not write them. `gamed_comm` may `SELECT`
`agent`, `player_profile`, `family` (including `key_hash`), and
`family_actor`, and may `SELECT` `agent_id`, `spawn_location`,
`agent_name`, `created_at`, and `updated_at` on `agent_profile`.
`gamed_sim` gains no new table. `gamed_agent` selects `id`,
`agent_name`, and `config_name` on `agent`, and `id` and
`family_name` on `family`. The running grant also selects `id`,
`family_id`, and `caste` on `family_actor`. The caste cut
replaces that select with `INSERT`, `UPDATE`, `DELETE`, and
`SELECT` on `caste` and `worker_slot`.
Those selects omit `key_hash`. It inserts `agent_log`
(`sim_tick`, `generation`, `event_kind`, `agent_id`, `action`,
`command`, `target`, `comment`, `outcome`). It selects
`database_name`, `game_name`, and `config_name` on
`core.catalog`. The master inserts `core.operator_audit`
through `gamed_provision`. The plane host does not. The
communication, simulation, and agent accounts write their own logs
and read what their job requires. They do not advance the catalog.
`gameweb`, `gamed_provision`, `gamed_comm`, `gamed_sim`, and
`gamed_agent` each
exist at `@localhost` and at `@%`. The privileges in this section
are the same on both rows. `@localhost` is the socket. `@%` is TCP.

Bootstrap SQL may create these databases and tables. It is not a
second writer of completion. A script that marks a catalog row ready
is a bug.

This file is the layout. It does not define the login handoff. That
is auth.md.
