Authentication
==============

The website checks the password. The communication daemon checks the
game key. Those are different secrets. The Door concept is gone. The
lobby is a page that lists ready games.

Two listeners face the outside. Apache serves login and the board.
The communication daemon serves the game port. The master daemon has
no public port. MariaDB is not public.

The client is not a browser. It speaks enough HTTP to ask for the
game list and a key, then speaks the game protocol on the published
host and port.

Web session
-----------

A browser cookie keeps the board and the profile available. It never
crosses to a daemon. Cookie expiry only ends the web session. A failed
sign-in writes action `login` with outcome `unknown_user` or
`bad_password`, and `ip` from `REMOTE_ADDR` when that value is an IP
address. A success stores `ip` on the existing `ok` row. A form or
CSRF failure does not write a row. The page text is unchanged.

Signup
------

Signup is a direct insert. No mail, no pending code. Username is
ASCII alphanumeric, at most 20 characters. Password is ASCII
alphanumeric or one agreed punctuation set, at most 20 characters.
PHP stores the full string from `password_hash` and checks it with
`password_verify`. The audit row records the new user id and the
username. It does not record the secret.

Game key
--------

PHP checks the password, checks membership for the chosen game, and
draws 32 bytes with `random_bytes`. Not `rand`. It stores
`hash('sha256', $raw, false)` in that game's active-player table.
That stored value is 64 lowercase hex characters. There is no salt.
The communication daemon uses that same hash. It is not
`password_hash`. `password_hash` stays on the website password.
`non_expiring` is 0. `expires_at` is `UTC_TIMESTAMP()` plus 24 hours.
A null expiry is denied by the daemon. There is one `active_player`
row per `user_id`. Join updates that row in place. Disconnect
deletes it. `expires_at` remains a 24-hour safety net. `gameweb`
may insert and update that row. It does not delete it, and it does
not write catalog state, port, or opcode.

The catalog row must be `ready`, with `opcode` NULL and
`published_port` set. The host in the response is `bind_address`
from the file named by `MASTER_CONF` in `/var/www/html/lib/app.php`.
The lab value is `/etc/gamed/master.conf`. The port is that published port.
PHP does not read `core.hosts` for this response. It does not send
the control key, the stored hash, or the role.

Website join
------------

The browser sign-in stays a cookie session. This request is separate.
The client is not a browser. It does not send the cookie, and it does
not send the CSRF token. The cookie never crosses to a daemon.

`POST /join.php` takes `application/x-www-form-urlencoded` fields
`username`, `password`, and `catalog_id`. GET is refused. A missing
field, a username that is not 1 to 20 ASCII letters or digits, a
password that is empty or longer than 20 characters, or a
`catalog_id` that is not a positive integer is `400` and the single
line `bad request`. An unknown user, a bad password, a missing
membership, a game that is not ready, a null published port, and an
opcode that is still set are the same result: `403` and the single
line `denied`. A missing user still runs `password_verify` on a
dummy hash.

Success is `200`, `Content-Type: text/plain; charset=utf-8`, three
lines ending in LF, and nothing else:

    key <64 lowercase hex characters>
    host <bind address>
    port <published port>

The key line is `bin2hex` of the 32 raw bytes. It is not the SHA-256
stored in the table. The client hex-decodes that line and sends those
32 bytes on the game port. This body is not a `proto_frame`. An audit
row records action `join`, the outcome, and `ip` from `REMOTE_ADDR`
when that value is an IP address. It does not record the password,
the raw key, the hash, or a forwarded-for header. Success is outcome
`ok`, inside the key transaction, with the user id and
`catalog.game_name`. A denial is its own insert. If that insert fails,
the public line is unchanged. Shape failure is `bad_request`, with
actor and target `-`. Unknown user is `unknown_user`, with a null
user id. Bad password is `bad_password`. No catalog row is `no_game`.
No membership is `not_a_member`. A catalog row that fails state,
opcode, or port is `not_ready`. An internal failure is `error`.

Game list
---------

The HTML lobby stays HTML. `POST /games.php` is a second plain-text
script beside `POST /join.php`, the same kind of body as the
three-line join response. The lab client reads it for
`--game GAMENAME`. It is not a `proto_frame`. A game name is not
placed on `LGN1` or on the view HELLO.

`POST /games.php` takes `application/x-www-form-urlencoded` fields
`username` and `password`. No `catalog_id`, no game name, no cookie,
and no CSRF token. GET is refused. Username and password use the
same acceptance rules as `POST /join.php`. A bad field is `400` and
the single line `bad request`. An unknown user or a bad password is
`403` and the single line `denied`. A missing user still runs
`password_verify` on a dummy hash. The password is not recorded.
A shape failure writes action `games`, outcome `bad_request`. An
unknown user writes `unknown_user`. A bad password writes
`bad_password`. The row stores `ip` the same way join does. A
good password writes action `games`, outcome `ok`, and a blank
target, whether or not the list names a game. `join.php` writes
the later row when it is called. The public lines stay
`bad request` and `denied`. An empty list stays `200` with an
empty body.

Success is `200`, `Content-Type: text/plain; charset=utf-8`. The
body is zero or more LF-terminated lines and nothing else. Each
line is:

    id <catalog id> name <game_name>

The catalog id is `catalog.id`, a positive decimal integer with no
leading zeros. `game_name` is the `catalog.game_name` column, not
`database_name` and not `config_name`. The match is byte-for-byte
under `ascii_bin`, so it is case-sensitive. The shape is the catalog
check: a leading letter, then letters, digits, and underscore, at
most 32 characters. Lines are sorted by catalog id ascending. An
empty body is `200`, not an error: the password was accepted and
there is nothing to join. The body does not return host, port, role,
database name, config name, heartbeats, or a key.

A row is included only when this user has a membership on it
(`member` or `master`), `catalog.state` is `ready`, `opcode` is
NULL, `published_port` is set, and `host_id` is set. Both
`game_heartbeat` and the host `heartbeat` are non-NULL. Their age
rule is the HTML lobby's fresh window. `game_name` is unique.
Every matching row is returned. This script does not choose.
The client treats zero lines with that name as no
such game, and more than one line with that name as an error.

This request is a read. It does not draw a key, does not insert an
active-player row, and does not write catalog, membership, port, or
opcode. `POST /join.php` stays as written above. After the person or
`--game` picks one id from this list, the client posts that
`catalog_id` to `/join.php`.

A listed game can still fail at join. The missing grant is the
reason. The grant is once per catalog database, after its tables
exist and before the first join. It is not per player. Join, the
Players pane, and the communication daemon do not grant.
`gameweb` inserts and updates the key row. It may select `id`,
`user_id`, `expires_at`, `non_expiring`, and `created_at` on
`active_player`. That select omits `key_hash`. `gameweb` may not
delete `active_player`, and may not write catalog state, port,
opcode, or heartbeat. It may select `id`, `agent_name`,
`config_name`, and `created_at` on `agent`. That select omits
`key_hash`. `gameweb` may read and write `player_profile`, select
`caste` and `worker_slot`, and read `agent_profile`. It cannot select
`agent.key_hash`. There is no `family` table. `gamed_comm` reads `active_player` and deletes that
row on disconnect. It may `SELECT` `agent`, `player_profile`,
and the display columns of
`agent_profile`. Registration reads `id`, `agent_id`, and `display_name` on `caste`,
and `worker_name`, `slot`, `caste_id`, and `script` on `worker_slot`.
It does not write either table. It inserts
`communication_log`, including `agent_id`. There is no `family_id`. `SELECT` on `core.membership` for `gamed_comm`
is granted by `lamp/grant-provision.sql`. The same file grants
`gamed_comm` `SELECT` (`address`) on `core.hosts`. `gamed_sim` may
insert `simulation_log` and `simulation_trace`. Its password is in `/etc/gamed/sim.cnf`.
`lamp/grant-sim.sql` is the sample list and is not run. `gamed_agent`
selects `id`, `agent_name`, and `config_name` on `agent`, and has `SELECT`, `INSERT`, `UPDATE`,
and `DELETE` on `caste` and `worker_slot`. Those selects omit
`key_hash`. It inserts `agent_log`.
It selects `database_name`, `game_name`, and
`config_name` on `core.catalog`. The plane host does not insert
`core.operator_audit`. Its password is in
`/etc/gamed/agent.cnf`. `lamp/grant-agent.sql` is the sample list
and is not run. The core lines are in `lamp/grant-provision.sql`.
`gamed_message` selects `team` and `team_member`. It does not
write them. Its password is in `/etc/gamed/message.cnf`. The sample
is `message/config/etc-gamed/message.cnf`. Nothing reads it yet.
`lamp/grant-message.sql` is the sample list and is not run.
Each of `gameweb`, `masterd_provision`, `gamed_comm`, `gamed_sim`,
`gamed_agent`, and `gamed_message` also
exists at `@%`. `@localhost` is the socket and `@%` is TCP.
`lamp/account-hosts.sql` copies the password and grants
`masterd_provision` its schema privileges on both rows.
`core.grant_game_accounts` grants every privilege in the lists
below to both hosts. `EXECUTE` on `core.grant_game_accounts` and
`core.remove_game_row` is granted to `masterd_provision` at both
hosts. `SELECT` on `core.membership` is granted to `gamed_comm`
at both hosts. `SELECT` (`address`) on `core.hosts` is granted to
`gamed_comm` at both hosts from the same file.

The privilege lists stay in `lamp/grant-gameweb-active.sql`,
`lamp/grant-gameweb-logs.sql`, `lamp/grant-comm.sql`,
`lamp/grant-sim.sql`, `lamp/grant-agent.sql`, `lamp/grant-message.sql`, and the `GRANT` tail of
`lamp/bootstrap-game.sql`. Their sample database
name is `game_alpha`. `core.grant_game_accounts` applies them. The
procedure takes the catalog `database_name`. `masterd_provision` has
`EXECUTE` on that procedure and no `GRANT OPTION`. It may insert
`core.operator_audit` (`actor`, `target`, `action`, `outcome`, with `ip` left null) when
a game config omits `ruleset_name` or `root_store_location`, and
for `supervise` and each host start or stop. The master keeps
`CREATE TABLE`. It has no `GRANT OPTION` and skips every `GRANT`
line. It calls the procedure after it creates the tables and before
it marks the catalog row ready. A database created before that call
was granted by running the procedure once for its database name.
After the master drops a database it calls `core.remove_game_row`,
which deletes one `destroy-requested` catalog row and does not drop
the database. `masterd_provision` has `EXECUTE` on that procedure and
no `DELETE` on `core.catalog`.

Join
----

The client opens the communication daemon at that host and port and
presents the raw key. The port selects the game. The client does not
name a database and does not name a role. Those bytes are the `LGN1`
login frame in the protocol repository, type `PROTO_LOGIN_KEY` (1).
The view HELLO is the daemon's next message. A view HELLO is not the
login frame.

The communication daemon hashes the presented key, finds the
unexpired row, and compares in a length-safe way. It re-reads
membership in `core` and attaches the role it found. On success it
speaks first, with a view HELLO filled from that row. On failure it
logs the denial, with the peer address and the same cause already
printed on stderr, and closes the connection. There is no error body.
Stderr lines stay.

A hint from PHP to the master is not authorization. The row is the
authorization.

Logout or expiry invalidates the active-player row.

Agent login
-----------

An agent does not join through Apache. The master, on the game
host, draws 32 random bytes, stores SHA-256 of those bytes as 64
lowercase hex characters in that game's `agent.key_hash`, and
writes `/home/gamed/<config_name>/agent/<agent_name>.key`. The
file is mode 0400 and holds three lines: `key=` and the 64 hex
digits of the raw bytes, `host=` the topology bind address, and
`port=` the game's published port. The game keeps that port
across stop and start. PHP never sees
the key line. The worker's C layer reads the file, connects to
that host and port, decodes the 32 bytes, and sends `LGN1` type
`PROTO_LOGIN_AGENT` (2). The communication daemon hashes those
bytes and matches `agent`, not `active_player`. It skips expiry.
On success it claims a session and sends HELLO. A script login
does not `ENTER`. HELLO uses `PROTO_ACCOUNT_AGENT` and account id
`PROTO_AGENT_ACTOR_BASE` plus `agent.id`. `expires_unix` is 0.
`PROTO_LOGIN_AGENT_FAMILY` is deleted. A type 3 frame is refused.
`PROTO_ACCOUNT_FAMILY` is deleted. Nothing issues `1<<30` plus an
id. Disconnect does not delete the agent row. The log row sets
`agent_id` and leaves `user_id` null. There is no `family_id`.
After the hash matches, the logging thread reads `agent_profile`
for `agent_name`. A missing profile uses `agent.agent_name`. The
HELLO name is that display name. `spawn_len` stays 0.
`expires_unix` stays 0.

A second socket of the same agent key is accepted, one connection
per loaded caste. Sockets of that key share the account.
`close_account` still shuts only the first matching `user_id`.
The roster starts empty. There is no `family` table and no
`family_actor`. Login does not spawn a body. After HELLO the
worker sends `caste.id` as type 15 (8 bytes). Birth and death are
type 16 (24 bytes). Script login does not `ENTER` and does not
write `proto_comp_identity.family_id`.

A player login, after the existing key and membership checks, reads
`player_profile` for `display_name`, `belief_map`, `spawn_x`, and
`spawn_y`. No row yields an empty HELLO
name and no suggestion. `spawn_len` stays 0. When both coordinates
are set, communication copies them onto the ENTER annex and
simulation wraps them onto a leaf. A missing row, or either
coordinate null, leaves the suggestion clear, and an empty annex
still plants on leaf 0. The client then keeps the username it typed.
MySQL is not read again for that session.

This file is the handoff. It does not define the view protocol, and
it does not define control opcodes. Those live in the protocol
repository.
