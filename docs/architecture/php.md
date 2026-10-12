PHP
===

PHP runs as the web front. It connects as `gameweb`. It does DML.
It does not create databases, and it does not mark a game ready.

Signup
------

Direct insert into the core user table under the testing rules in
auth.md. Audit row with user id and username. No secret.

Lobby
-----

Lists ready games whose host and game heartbeats are fresh. Reads
the host directory and the catalog. Does not write them. A profile
page is the user row plus membership rows.

Join
----

Checks the password. Checks membership. Draws the key. Inserts the
hash in that game's active-player table. Reads the published host
and port. Returns the raw key and that pair. Does not send the role
as an authority.

Catalog requests
----------------

After the application-admin check, insert a pending row: game name,
database name, config name, host id, requester. Send the control
message. Wait on the status field. Pending is not success. A timeout
is a failure.

Start, stop, restart, and destroy are the same shape. Destroy is a
distinct request. `gameweb` does not advance the row.

Game master actions are DML: add or remove a player on that game,
moderate that game's board. A master does not grant roles and does
not start a game.

Boards
------

Lobby board and private messages use `core`. In-game board and
messages use that game's database. Same table shape. The script
takes a database name. Application admin moderates the lobby board.
Game master moderates that game's board.

This file is the web duty. Authentication detail is auth.md. The
control message format is in the protocol repository.
