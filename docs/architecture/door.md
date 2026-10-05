The Door
========

The Door is the lobby. It lives in this repository, beside auth and
lamp. It is not a game, and it is not the simulation engine.

A caller logs in here. A game reached after that is told who the
caller is. It is not given the password again.

A Door identity and a game account are not the same row. The Door
holds the person: the credential, the lockout, the list of games they
may enter. A game holds the player: the name in that world, and the
seat the one-session rule applies to. One person may have two
accounts in one game, and an account in another game. The one-session
rule stays on the game account. It does not move up to the person.
If it did, a second client on the same host could not log in as a
different account.

The game never sees the password. The client authenticates to the
Door and receives a short-lived ticket. The game accepts that ticket
and maps it to game accounts owned by that person. Creating an
account is allowed by the ticket. It is not a second password store.

A person may hold more than one Door session. Two clients each take
a ticket. They do not share a ticket file. Logout of one must not
end the other.

This directory holds that context. The door/ lane is the placeholder
beside auth and lamp. Protocol layouts are not redefined here. The
client that consumes the ticket is a different repository.
