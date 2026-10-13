Authentication
==============

The website checks the password. The communication daemon checks the
game key. Those are different secrets. The Door concept is gone. The
lobby is a page that lists ready games.

Two listeners face the outside. Apache serves login and the board.
The communication daemon serves the game port. The master daemon has
no public port. MariaDB is not public.

The client is not a browser. It speaks enough HTTP to ask for a key,
then speaks the game protocol on the published host and port.

Web session
-----------

A browser cookie keeps the board and the profile available. It never
crosses to a daemon. Cookie expiry only ends the web session.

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
A null expiry is denied by the daemon. The insert adds a row. It
does not delete older rows. `gameweb` may insert that row. It does
not write catalog state, port, or opcode.

The catalog row must be `ready`, with `opcode` NULL and
`published_port` set. The host in the response is `bind_address`
from `/etc/gamed/topology.conf`. The port is that published port.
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
row may record the user id and the catalog id. It does not record the
password, the raw key, or the hash.

Join
----

The client opens the communication daemon at that host and port and
presents the raw key. The port selects the game. The client does not
name a database and does not name a role. Those bytes are the `LGN1`
login frame in the protocol repository. The view HELLO is the
daemon's next message. A view HELLO is not the login frame.

The communication daemon hashes the presented key, finds the
unexpired row, and compares in a length-safe way. It re-reads
membership in `core` and attaches the role it found. On success it
speaks first, with a view HELLO filled from that row. On failure it
logs the denial and closes the connection. There is no error body.

A hint from PHP to the master is not authorization. The row is the
authorization.

Logout or expiry invalidates the active-player row. An agent session
may be marked non-expiring. It uses the same path.

This file is the handoff. It does not define the view protocol, and
it does not define control opcodes. Those live in the protocol
repository.
