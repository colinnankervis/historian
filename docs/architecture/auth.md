Authentication
==============

The Door authenticates the person. The game daemon does not. A
password stops at the web front end. What leaves that front end is a
short-lived ticket, and the database holds only the hash of it.

Two listeners face the outside. Apache serves the login, on the
ordinary web port. The game daemon serves the game port. There is no
third public port for login. MariaDB is not public. The hint from
PHP to the daemon is a third channel, and it stays on the internal
network.

The client is not a browser. It speaks enough HTTP to ask for a
ticket, then speaks the game protocol. A custom URL scheme is not
part of this. The User-Agent string may mark a game client in the
logs. It is not a credential.

Login
-----

The client posts the name and password to the Door over HTTP. While
the host is only on the lab network, that request is plaintext. When
a host is reachable from outside, the same request moves to HTTPS.
The path does not change.

PHP checks the password against the Door identity. It writes a
session row: the person, the hash of a random ticket, the expiry,
and the game being entered. The ticket itself is at least 128 bits
and is not stored. PHP returns it once, in the response body. The
client keeps it in memory.

A browser used for the board hits the same script. Same row, same
hash, two callers. A person may hold more than one Door session.
Two clients each take a ticket. Logout of one does not end the other.

Hint
----

PHP then tells the game daemon to expect that ticket. The message
carries the person, the ticket hash, the expiry, and the game. It
goes out with a short TCP write, on a port bound to the internal
address, or to localhost if the two processes share a machine. That
port is not forwarded. The client never connects to it.

The hint is not authorization. A forged hint cannot invent a session
row. The row is the authorization.

Join
----

The client opens the public game port and presents the ticket as its
first message. The daemon accepts the connection only if that ticket
is one it was told to expect and the session row is still unexpired.
It hashes the presented ticket before it compares. The password is
not on this port.

Expiry lives in the database. The daemon drops a live connection
when the row expires or the person logs out. It does not need PHP in
the loop again to learn that.

The ticket maps to Door identity. A game account is still a different
row, as door.md describes. Creating a game account is allowed by the
ticket. It is not a second password store.

This file is the handoff. It does not define the game protocol, and
it does not define the byte layout of the hint.
