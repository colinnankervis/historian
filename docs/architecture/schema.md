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
No path. No typed address. No ruleset.

Host directory. One row per master daemon: host id, display name,
address, heartbeat. Written only by the daemon that registered it.

Lobby board and private messages. Same table shape as the in-game
board, in this database, not a scope column.

Operator audit. One row per completed action. Actor, target, action,
outcome. No password, token, or hash. PHP inserts for DML it
committed. The daemon inserts for DDL and signals. `gameweb` cannot
update or delete these rows.

Game database
-------------

Active-player rows. One row per user id. SHA-256 of the raw game key,
stored as 64 lowercase hex characters, plus expiry and user id.
Non-expiring flag for agent sessions. The raw key is not stored.
Join updates the row in place for that user id. Disconnect deletes
the row. Expiry remains a safety net.

Persistent player state. Location and other stats the simulation
writes. Currently unused by the daemons; game state lives in shared
memory.

In-game board and private messages.

Communication log. Requests, connections, disconnections, and
denials. A denial row has no user id, no key, and no hash.

Simulation log. The row is the kind and the timestamp. The
simulation account inserts it. The kinds are `scheduled`,
`external`, and `action`. `scheduled` and `external` stay legal.

Agent log. Tasks from the AI agent daemon.

Agent identity, configuration, and logs. Visible to that game's
master. Not registered in `core`.

Privileges
----------

`gameweb` does DML. It may insert a pending catalog row and set
`opcode`. It may read host, port, and config name. It may not clear
`opcode`, create or drop a database, advance status, refresh a
heartbeat, or publish an endpoint. It may insert and update
`active_player`.

The master daemon account does DDL and those status writes. It
clears `opcode` when the row is finished. The
communication, simulation, and agent accounts write their own logs
and read what their job requires. The communication account may
delete `active_player` on disconnect. They do not advance the catalog.

Bootstrap SQL may create these databases and tables. It is not a
second writer of completion. A script that marks a catalog row ready
is a bug.

This file is the layout. It does not define the login handoff. That
is auth.md.
