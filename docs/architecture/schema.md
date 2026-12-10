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
is unique. The shape is a leading letter, then letters, digits,
and underscore, at most 32 characters. `database_name` is the unique
name. The daemon adds host id, published port, and a game heartbeat
after it binds the listener. The port comes from the topology range.
`agent_host_id`, `agent_state`, and `agent_opcode` are the plane
host on that game. `agent_state` is `stopped`, `ready`, or `failed`.
`ready` means the plane-host pid is alive. `opcode` is the core_daemons
request. `agent_opcode` is the plane-host request. No path. No
typed address. No ruleset.

Host directory. One row per master daemon: host id, display name,
address, control port, `core_daemons_supervise`, `agent_supervise`, and
heartbeat. `address` is the bind address. The control listener
uses that address and `control_port`. `core_daemons_supervise` is 1
when that daemon's role is `core_daemons=yes`: it runs simulation,
communication, and message together.
Written only by the daemon that registered it.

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
a display name, turned the team map on, or set a default spawn.
`display_name` is
`VARCHAR(32)` `ascii_bin` and may be null. `team_map` is
`TINYINT(1) NOT NULL DEFAULT 0`, and the check allows 0 or 1.
Clear ignores map traffic. Set publishes and receives viewports.
Communication keeps no local image. `spawn_x` and
`spawn_y` are `INT NULL`. Both null is no suggestion. Both set is
one absolute world cell, and a check rejects a pair with only one
side set. Communication reads the flag and the two coordinates at
login. A missing row is a successful login with an
empty HELLO name, and the flag is clear. The simulation does not
write this table. MySQL is read at login and is not in the game loop.
A new game gets the columns from the master and from
`lamp/bootstrap-game.sql`. `lamp/migrate-player-spawn.sql` adds
them to a game that already has the table.

In-game board and private messages.

Communication log. Event kind, an optional user id, an optional
agent id, an optional peer address, and an optional reason. There is
no `family_id`. The kinds are `request`,
`connection`, `disconnection`, `denial`, `disconnect_client`,
`disconnect_idle`, `disconnect_expiry`, `disconnect_second_login`,
`disconnect_error`, and `disconnect_kick`. `ip` is the dotted address
when the peer can be named, and null otherwise. `reason` is null, or
one of `timeout`, `short read`, `bad magic`, `bad version`, `bad type`,
`bad size`, `bad reserved`, `unknown key`, `non-expiring`, `expired`,
`database down`, `not a member`, `team membership`, `agent id`,
`server full`, and `caste`. A denial before a key matches has no user
id and no agent id. A player key that matched stores `user_id`. An
agent key that matched stores `agent.id` and leaves `user_id` null.
That id is not a `core.users` id. A full table before a thread is a
`denial` with reason `server full`. A full table after a match is a
`disconnection` with that same reason. `disconnect_error` stores
reason `caste` when registration refused the caste. Other disconnect
kinds leave `reason` null. Deleting the agent sets `agent_id` null. The
foreign key is added after `agent` exists. A denial
row has no key and no hash.

Simulation log and simulation trace share one row. The simulation
account inserts both. `simulation_log` is the history the agent
scan reads. It stays on and keeps ranks 1 through 5. `simulation_trace`
is the debug extract. The same account inserts it while the game
config key `simulation_trace` is on and the row passes the
game-master filter. A DBA may truncate that table. `gameweb`
selects both. `lamp/dump-simulation-trace.sql` writes a delimited
file. Two runs with the same seed and the same command log match
when ordered by `sim_tick`, then `id`, aside from `created_at`.
`created_at` on these two tables is `TIMESTAMP(3)`. It is the log
thread's insert time.

The shared columns are `sim_tick`, `generation`, `world_version`,
`event_kind`, optional `actor_id`, optional `caste_id`, `action`,
optional `action_id`, optional `target`, optional `target_id`,
optional `target_kind`, optional `target_actor_id`, optional
`entity_id`, optional `entity_kind`, optional `resource_kind`,
optional `x` and `y`, optional `amount`, optional `source`,
optional `old_value`, `new_value`, and `detail`, `outcome`,
`log_rank` from 1 to 100, and `created_at`. `resource_kind` is
part of this contract. The CREATE strings include it. A live game
needs the ALTER in `simulation/docs/architecture/agent-spawn.md`
before an insert names the column. `generation`
is the world's generation counter at the moment the event is
stamped. `world_version` stays the world counter. The log page
joins a `core.users` id to the player and an id in the
agent-actor range to `agent`. Rank and the entity filter do not
change the roles below. `simulation_log` and `simulation_trace`
are the same record.

Designations are `51` deer corpse, `11` meat, `20` hall, `30`
player, `31` dead player, `40` unit, `41` dead unit, and `50`
living deer. `30` is the player. `40` is the unit, the agent body.
Kind `50` is living and kind `51` is the corpse. A separate living
flag is not stored.

`event_kind` and `action` are the verb. `action` is the short word
the logger writes (`start`, `stop`, `harvest`, `deposit`,
`withdraw`, `rejected`, `contact`). `action_id` is the wire opcode
when the write is a command, and null when it is not. `detail` is
the ruleset's short word. `source` is the writer class: `world`,
`agent`, or `gm`. `actor_id` is the mind, and is null for the
world. The writer is not a cognitive subject. `outcome` is `ok`
when the condition held. A refused harvest or deposit is
`command_rejected`. It keeps `action_id` and puts the failure word
in `outcome`. It does not repeat the flow's bases, change a
quantity, or write an existence row. The view result is the token
the agent hears. The row does not store the predicate. The ruleset
does.

`entity_id` and `target_id` are bodies. `entity_kind` is the
primary body's designation. `target_kind` is the other body's
designation, and is null when the row has no target. No target
means `target_id` is null. `target_actor_id` is that body's mind,
and is null when it has none. A write by a unit or a player
includes that body in `entity_id` or `target_id`. The mind and
the body are different numbers. The trace matches the raw ids.
`caste_id` on a unit's write is that unit's caste. A player and a
fixture leave it null. `x` and `y` are the writer's cell when the
write has one. The `target` text is the label the logger writes.
It prints `target_id` when that id is set. Birth has no target,
and the logger reprints `entity_id` into the text.

A transfer leaves `entity_id` and enters `target_id`.
`resource_kind` is that designation. `amount` is the quantity.
The corpse is a quantity pile and uses `old_value` and
`new_value`. The hall is a container of bodies. It is not a
quantity pile. A body appearing or vanishing is its own
`entity_created` or `entity_destroyed` row. A transfer does not
destroy the body. `resource_kind` is null on a pure existence
row, and `entity_kind` is that body's designation. Vitals stay
in `new_value` on `vitals_change`. They are not a
`resource_kind`. `proto_action.target_id` is the command
argument. It is not this column. A harvest command names the
corpse. A deposit command names the carried item. A withdraw
command names an item in another entity's inventory.

The deer chain is the canonical flow. A deer appears as
`entity_created`, `source` `world`, no mind, entity the deer,
`entity_kind` `50`. A blow stores the hunter's mind, entity the
hunter's body, target the deer, and no `resource_kind`. A paired
`vitals_change` carries the deer's new vitals. Death stores the
killer's mind, entity the killer's body, target the victim, and
`target_actor_id` as the mind being removed. `target_kind` is the
corpse designation. The object id stays. Kind `50` becomes `51`,
kind `40` becomes `41`, and kind `30` becomes `31`. A cut is
`harvest`: the harvester's mind, entity the corpse, target the
harvester's body, `entity_kind` `51`, `resource_kind` `11`,
amount 1, and the corpse quantity in `old_value` and `new_value`.
The meat appears as `entity_created`, entity the meat, target the
harvester's body, `entity_kind` `11`, and `resource_kind` null.
The corpse, at quantity 0, is `entity_destroyed`: the harvester's
mind, entity the harvester's body, target the corpse. A deposit
stores entity the depositor's body, target the hall,
`resource_kind` `11`, and amount 1. The meat moves into the hall
inventory and stays a body. It can later be dropped, picked up,
or withdrawn. A withdraw stores entity the container, target the
withdrawer's body, and that item's `resource_kind`. The container
is a hall, a bag, a living or dead player, or a living or dead unit. Pickup and drop are
`inventory_change` rows, and the actor's body is on the row. They
are not this score. A refused cut is the thin `command_rejected`
row. Hunger and thirst are `vitals_change`, `source` `world`,
entity the body, and no target. Eat and drink destroy the
consumed body, entity the eater's body and target the item, and
write a paired `vitals_change`. The same shape covers a later
wood cut and a construction that consumes bodies and writes
`entity_created` for the built object.

`first_contact` is not a flow. It is one row per caste and
designation seen, the first time a minded unit of that caste has
that designation inside its 9×9. The watcher is the primary body:
its mind, its body, its designation, its caste, and its cell. The
body seen is the target: `target_id`, `target_kind`, and
`target_actor_id` when that body has a mind. `target_kind` is the
belief key. `resource_kind` is null. A unit that sees itself
stores itself as the target. A player contact stores the player
as the target and leaves the watcher's `entity_kind` as unit
`40`. A hall or a deer leaves `target_actor_id` null. A player is
not a watcher. A painted hall or carcass does not emit a row by
itself. A second body of a designation that caste has already
seen writes nothing. The seen cell is not stored. The pairs are
forgotten when the process loads a world. `action` is `contact`,
`action_id` is null, `detail` is `contact`, and `source` is
`world`.

Trace mode keeps `0`, `1`, or `2` in `target_id`. The target text
is `off`, `on`, or `entity`. The logging thread filters on the
number. Trace target keeps the filter id in `target_id`. Both are
debug utilities. A move is a direction step, and its journal
`target_id` is null. A game-master birth keeps `source` `gm`,
`actor_id` as the new mind, and `entity_id` as the new body, with
no target. The birth command row leaves `target_id` null. Caste
is `caste_id` on the birth fact. A create command leaves
`target_id` null. The new body and its designation are the
`entity_created` row. A game-master death uses the death row
above, with the GM player as the killer. A corpse, kind `31` or
`41`, is offered nothing. Destroying that corpse disconnects a
logged-in player. The result of that destroy keeps the account
id, and the log row keeps it too. A game-master destroy may also
delete a living `30` or `40`. That is map cleaning. A simulation
death of a living body does not use destroy. The destroy row
stores the actor's mind, the actor's body, and the deleted object
as the target. Each held id is its own row. A terrain edit is
`command_accepted` with detail `terrain`, the cell, and the new
terrain in `amount`. Its `target_id` is null. Nothing emits
`battle` or `season` yet. A live game needs the ALTER in
`simulation/docs/architecture/agent-spawn.md` before the new
binary inserts a row. That ALTER adds `resource_kind`. The CREATE strings include it for a new game.

`event_kind` on both tables is `world_start`, `world_stop`,
`session_start`, `session_stop`, `season`, `battle`,
`first_contact`, `entity_created`, `entity_destroyed`,
`entity_released`, `trace_mode`, `trace_target`, `log_drop`,
`command_rejected`, `command_accepted`, `position_settled`,
`inventory_change`, `vitals_change`, `affordance_rebuilt`,
`birth`, or `death`.
`log_drop` is written only on `simulation_log`. The operator
table indexes `(actor_id)` and `(event_kind, sim_tick)` for the
scan. The trace table keeps the tick index.
`CREATE TABLE IF NOT EXISTS` does not alter a table that is
already there. The live games were rebuilt by dropping both
tables and creating them again.

Agent log. The agent account inserts it. Columns are `sim_tick`,
`generation`, `world_version`, `agent_version`, `event_kind`,
optional `agent_id`, optional `caste_id`, optional `actor_id`,
optional `entity_id`, `action`, optional `command`, optional
`target`, optional `target_kind`, optional `comment`, `outcome`,
and `created_at`. `actor_id` is the mind and `entity_id` is the body.
Both are null on a host row, a worker row, and a desire.
There is no foreign key on either column. The index is `(actor_id, sim_tick)`.
`event_kind` is `host`,
`worker`, `think`, or `log_drop`. `command` is the small return
code on a think row and null on the others. `target` is a short
name or object id. `target_kind` is the ruleset designation of
that object (`51` deer corpse, `11` meat, `20` hall, `30` player,
`31` dead player, `40` unit, `41` dead unit, `50` living deer)
and is null when the target is not an entity in the published view. A
host row and a worker row leave it null. `comment` is the remark.
`agent_id` references `agent(id)` and is
set null when that agent row is deleted. `agent_log` has
`agent_id` and `caste_id` and no `family_id`. A host row leaves
`agent_id` and `caste_id` null and stores `sim_tick` 0 and `generation` 0.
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

`agent_error_log` is the non-decision class. A view reject, a dropped
line, a failed belief-map load, a host or worker fault, an empty
roster, and a snapshot request (`request-full`) go here. `event_kind`
uses the same four words as `agent_log`. A snapshot request has a null
mind and body. A view reject stores the mind from the sent command and
the body from the roster when that send is still remembered.
`actor_id` stays null when no mind is bound. `agent_id` references
`agent(id)` and is set null when that account is deleted. The page
reads this card after the agent log.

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
an earlier row. Key files stay `<name>.key`.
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
`team_map` is `TINYINT(1) NOT NULL DEFAULT 0`. The master insert
does not name it, so a new row is clear. This table has no
`key_hash`. Login still matches `agent.key_hash`. Changing the
display name does not rename the key file. The master inserts the
row. PHP may update the display name and the flag.

`team` and `team_member` are created empty. `team` is `id`,
`name VARCHAR(64)` with `UNIQUE KEY team_name (name)`, and `created_at`. `team_member` is
`(team_id, login_type, login_id)`. `login_type` 1 is a player
(`core.users.id`). `login_type` 2 is an agent (`agent.id`).
`login_id` has no foreign key. `team_id` references `team(id)`
and deletes the members with the team. `UNIQUE (login_type, login_id)`
keeps a login on one team.

There is no `family` table and no `family_actor`. There is no
family migration. The operator cleans the live database.
`create-family` and `delete-family` are gone. Wire values 8, 9, and 13
stay unused. `create-agent` and `delete-agent` are the only owner
opcodes. Start-agent, stop-agent, and restart-agent stay 10, 11,
and 12.

`caste` and `worker_slot` are specified in agent
`phase2b-worker-demux.md`. A caste is one loaded script of an
agent. `caste.agent_id` references `agent(id)` ON DELETE CASCADE.
The unique key is `(agent_id, caste_type, ordinal)`. `display_name`
is `VARCHAR(64)` ascii, generated stored as
`CONCAT(caste_type, '-', ordinal)`. The agenthost reads it and
does not write it. A reattach does not rewrite it. There is no
migration script. A live table gains the column with:

```sql
ALTER TABLE caste
  ADD COLUMN display_name VARCHAR(64) CHARACTER SET ascii COLLATE ascii_bin
    GENERATED ALWAYS AS (CONCAT(caste_type, '-', ordinal)) STORED;
```

`ordinal` is
one more than the maximum ordinal still stored for that agent and
`caste_type`. How many castes is how many times `load` runs.
There is no `many` column and no one-caste enforcement. `caste.id`
is the routing id. The worker slot is a reusable grid cell and is
not that id. `agent.id` and `caste.id` can numerically collide,
and that collision does not select a socket. `worker_slot` has no
`kind`, no `agent_id`, no `roster_mode`, and no `id`. An occupied
row is `caste_id` plus `script`. The agenthost is the only writer.
`gameweb` may select both for a later card. Unit bodies are not
rows in either table.

Admin log. One row when a shared ring's sticky high-water crosses
5, 10, 25, 50, 75, 90, 95, or 100 percent. `process_name` is the logger
(`simulation`, `communication`, `message`, or `agenthost`).
`region_name` is `session-N`, `comm-to-message`, `message-to-comm`,
`worker-N-in`, or `worker-N-out`. `current_occ` is the depth at
the sample. `max_occ` is the sticky high-water. `threshold_pct`
is the step just crossed. Those three are NULL on a
garbage-collection row. `agenthost` also writes `worker-N-gc` when
that worker's `gc_count` increases. A worker that stays at 0
collections writes nothing. `gc_count` is the count after the
sample. A jump greater than 1 means more than one collection fell
between reads, and `gc_pause_ns` is only the latest pause, in
nanoseconds. `gc_tasks`, `gc_mailbox_full`, and `gc_bytes` are the
counters at that sample (`tasks_completed`, `mailbox_full`,
`bytes_since_ready`). Those five are NULL on a ring row.
`mailbox_full` does not insert a row by itself. `gamed_sim`,
`gamed_comm`, `gamed_message`, and `gamed_agent` insert. `gameweb`
selects. A new game gets the table from the master.
`lamp/migrate-admin-log.sql` adds it to a game that already exists.
`lamp/migrate-admin-gc.sql` makes the occupancy columns nullable
and adds the five GC columns on a game that already has the table.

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
clears `opcode` when the core_daemons request is finished, and `agent_opcode`
when the plane-host row is finished. A successful delete
removes the row instead. Create-agent and delete-agent clear
`agent_opcode` and leave `state` and `agent_state` as they were. The provisioning account
may `SELECT`, `INSERT`, and `DELETE` that game's `agent` table
and `agent_profile` table. There is no `family` table.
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
(`user_id`, `display_name`, `team_map`, `created_at`,
`updated_at`, `spawn_x`, `spawn_y`). It may `SELECT` `agent_profile` and `INSERT` or
`UPDATE` `agent_id`, `team_map`, and `agent_name`.
`gameweb` may `SELECT`, `INSERT`, `UPDATE`, and `DELETE` `team`
and `team_member`. `gameweb` selects `caste` and
`worker_slot` and does not write them. `gamed_comm` may `SELECT`
`agent` and `player_profile`, and may `SELECT` `agent_id`, `team_map`,
`agent_name`, `created_at`, and `updated_at` on `agent_profile`.
`gamed_comm` and `gamed_message` may `SELECT` `team` and
`team_member`. `gamed_message` does not write them.
Registration reads `id`, `agent_id`, and `display_name` on `caste`, and `worker_name`,
`slot`, `caste_id`, and `script` on `worker_slot`. It does not write
either table. It does not read a `family` table or `family_actor`.
`gamed_sim` inserts `admin_log` and does not select it. `gamed_agent` selects `id`,
`agent_name`, and `config_name` on `agent`. It has
`INSERT`, `UPDATE`, `DELETE`, and
`SELECT` on `caste` and `worker_slot`.
Those selects omit `key_hash`. It inserts `agent_log`
(`sim_tick`, `generation`, `event_kind`, `agent_id`, `caste_id`, `action`,
`command`, `target`, `comment`, `outcome`). It selects
`database_name`, `game_name`, and `config_name` on
`core.catalog`. The master inserts `core.operator_audit`
through `masterd_provision`. The plane host does not. The
communication, simulation, and agent accounts write their own logs
and read what their job requires. They do not advance the catalog.
`gameweb`, `masterd_provision`, `gamed_comm`, `gamed_sim`,
`gamed_agent`, and `gamed_message` each
exist at `@localhost` and at `@%`. The privileges in this section
are the same on both rows. `@localhost` is the socket. `@%` is TCP.

Bootstrap SQL may create these databases and tables. It is not a
second writer of completion. A script that marks a catalog row ready
is a bug.

This file is the layout. It does not define the login handoff. That
is auth.md.
