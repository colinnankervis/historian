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
draws a key with `random_bytes`. Not `rand`. It stores a fast hash in
that game's active-player table, with expiry and user id. It does
not store the raw key. It does not send the role as an authority.

PHP reads the host and port the daemon published and returns them
with the raw key. The catalog row only says the game is ready.

Join
----

The client opens the communication daemon at that host and port and
presents the raw key. The port selects the game. The client does not
name a database and does not name a role.

The communication daemon hashes the presented key, finds the
unexpired row, and compares in a length-safe way. It re-reads
membership in `core` and attaches the role it found. On success it
logs the login in the game log. On failure it logs the denial and
closes the connection.

A hint from PHP to the master is not authorization. The row is the
authorization.

Logout or expiry invalidates the active-player row. An agent session
may be marked non-expiring. It uses the same path.

This file is the handoff. It does not define the view protocol, and
it does not define control opcodes. Those live in the protocol
repository.
