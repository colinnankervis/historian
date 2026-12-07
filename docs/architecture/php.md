PHP
===

PHP runs as the web front. It connects as `gameweb`. It does DML.
It does not create databases, and it does not mark a game ready.
`host=localhost` in its credential file is the socket row. An IP
in `host` is the TCP row, `gameweb`@`%`. MariaDB has to be
listening on that address. `lib/app.php` reads that `host`.

Signup
------

Direct insert into the core user table under the testing rules in
auth.md. Audit row with user id and username. No secret.

Lobby
-----

Lists ready games whose host and game heartbeats are fresh. Reads
the host directory and the catalog. Does not write them. A profile
page is the user row plus membership rows.

`POST /games.php` is the plain-text list the lab client reads for
`--game GAMENAME`. The HTML lobby stays HTML. There is no JSON
body. A line is included for a membership of `member` or `master`
when the catalog row is `ready`, `opcode` is NULL, `published_port`
is set, `host_id` is set, and both heartbeat columns are non-NULL
and inside this lobby's fresh window. Every matching row is
returned. `game_name` is unique, and this script does not
choose. It does not draw a key. The lines are in auth.md. The
client posts the picked catalog id to `/join.php`.

Join
----

Checks the password. Checks membership. Draws the key. Writes the
hash into that game's one active-player row for this user, expiring
in 24 hours. Join updates the row in place. Disconnect deletes it.
The host is `bind_address` in the file named by `MASTER_CONF` in
`lib/app.php`. The lab value is `/etc/gamed/master.conf`. A second
panel changes that constant. `DB_CNF` beside it is that panel's
credential file. The port is the
catalog `published_port`. Returns the raw key and that pair. Does
not send the role as an authority. The three response lines are in
auth.md.

Catalog requests
----------------

After the application-admin check, insert a pending row: game name,
database name, config name, host id, requester. Send one control
message and close the socket. The wait is a poll of the catalog
row, not a hold on that connection. Pending is not success.

Start, stop, and restart wait up to thirty seconds. Create and
delete wait up to sixty seconds. Create-agent and delete-agent
wait up to thirty seconds. `create-family` and `delete-family`
are gone. Every control frame carries
`actor_user_id`, the signed-in `core.users` id. PHP reads the
catalog row until `opcode` is NULL or the clock runs out. Start
and stop are a spawn or a signal. Create and delete do DDL.
Create-agent and delete-agent do not change catalog state. After
`opcode` is clear, the Agents pane reads the agent row. The row's
presence is success for create. Its absence is success for delete.
A cleared opcode on a still-ready game is not itself success. The
page does not use the game-state notice.

If the deadline arrives and `opcode` is still set, PHP reports
failure and leaves the row alone. It does not clear `opcode` and
it does not mark the game ready. The next master start clears
that opcode and does not run the command. The next page load
shows the state the row already had.

Start, stop, restart, and delete are the same shape. `delete` is
the teardown request. The master writes `destroy-requested`, drops
the database, and then removes the catalog row. `gameweb` does not
advance the row and does not choose the port. The live poll still
reports a missing row as an error. A finished delete is that missing
row, so the notice has to become the success.

The Players pane adds or removes a player. Application admin may
do that on any catalog game. A game master may do that on a game
they master. The membership role is `member`. The pane does not
grant game master. A master does not grant roles and does not
start a game. The same master moderates that game's board.

The Agents pane is the same audience: application admin, or a
game master of that game. It lists agents on games that are
ready, stopped, or failed. Create and delete set `opcode` to
`create-agent` or `delete-agent`, send that control message, and
poll. The select is `id`, `agent_name`, `config_name`, and
`created_at`. It does not name `key_hash`. The page does not
return the raw key. PHP does not write under `/home/gamed`. The
master writes `<agent_name>.key` on the game host. It writes
that file while the game has a published port. Stop leaves a
port that was already stored. A game whose port is still empty
clears the opcode, and the page reports that the agent was not
recorded.

`create-agent` and `delete-agent` may be sent by a game master
of that game. The Teams pane (`teams.php`) creates and deletes
teams and subscribes a player or an agent, at most one team
per login. Those are rows in `team` and `team_member`. The pane
does not send a control frame. A connected login keeps the team
it had at login until that socket ends.
A game master edits `agent_profile` (`agent_name`,
`belief_map`). Loaded castes are written by the agenthost.
The Logs pane lists the host grid and the occupied placements. There is no
`family` table and no `family_actor`.
Application administrators still create users and send the
key-generation opcodes. Profile rows are PHP, not opcodes.

The Players pane, for each member of a game the viewer masters,
edits `player_profile.display_name`, `belief_map`, `spawn_x`, and
`spawn_y`. An empty
display name stores NULL. The Belief Map control writes 0 or 1.
Default spawn is two inputs, X and Y. Both empty store NULL.
One filled, or a value that is not a signed 32-bit integer, is a
form error and writes nothing. Both filled store the integers.
A spawn with a blank name and belief off still creates the row.
The username is shown and is not an input.

Logs
----

The Logs item on the rail is for an application admin. The pane
shows `operator_audit` in a scroller. Its columns are When, Actor,
Action, Outcome, Target, and IP. IP is blank when the row has no
address. The communication card columns are When, Kind, User, Agent,
Reason, and IP. Below the operator audit, a game selector
fills a bento of that game's active players, active agents,
communication log, agent host, agent log, simulation log, and
simulation trace, each in a scroller. The agent error log and the message log
sit under the simulation trace, and the admin log is last. The
agent error log columns are When, Tick, Gen, World, Ver, Agent,
Caste, Actor, Entity, Kind, Action, Target, Comment, and Outcome.
Actor is the mind and Entity is the body. Both are blank when the
row names no unit. The message log columns are When, Kind, Team,
and Detail. The simulation log columns are When, Tick, Generation,
World, Actor, Entity, Resource, Action, Target, Kind, and Outcome. The
simulation trace card uses those columns and adds Rank at the end.
Action and Target come from the `action` and `target` columns. A
numeric target with kind `51`, `11`, `20`, `30`, `31`, `40`, or
`41` is labeled deer, meat, hall, player, dead-player, unit, or
dead-unit plus that id. A player object id that joins
`core.users` shows the username instead. The
admin log card is last.
Its columns are When, Process, Region, Current, Max, Threshold,
Collections, Pause ms, Tasks, Mailbox, and Bytes. A ring row leaves
the last five blank. A GC row leaves Current, Max, and Threshold
blank. Pause ms is `gc_pause_ns` divided by one million, up to three
decimal places. A failed select says `This log is not available.`
The active-player list does not include the key hash. The
agent-host card sits under the communication log. Its slots table is every
`worker_slot` row, empty cells included. Its castes table is every
`caste` row. A placed caste shows its worker and slot. An unplaced
caste leaves those blank. The active-agents card is the occupied
`worker_slot` grid joined to `caste` and `agent`. It shows the agent
name, the caste display name, the script, the worker, and the slot.
Empty grid rows are omitted. It is not a second presence table, and
it does not read `communication_log`. `gameweb`
selects these rows and does not write the log tables. The log
selects are the privilege list in `lamp/grant-gameweb-logs.sql`.
`caste` and `worker_slot` are selected by the same procedure.
`core.grant_game_accounts` applies it. `masterd_provision` has
`EXECUTE` on that procedure and no `GRANT OPTION`. Each card
runs its `SELECT` on that request. An empty table is the text
`No rows.` A running simulation or agent daemon inserts again
after the rows are cleared, so a refresh shows the new rows.
`communication_log` stays empty until the next session event.
`agent_log.agent_id` references `agent`, so a refused `TRUNCATE`
leaves the old rows. `DELETE FROM agent_log` clears them. The
agent card columns match the simulation card: When, Tick,
Generation, Agent, Action, Target, Outcome, Kind.

Boards
------

Lobby board and private messages use `core`. In-game board and
messages use that game's database. Same table shape. The script
takes a database name. Application admin moderates the lobby board.
Game master moderates that game's board.

This file is the web duty. Authentication detail is auth.md. The
control message format is in the protocol repository.
