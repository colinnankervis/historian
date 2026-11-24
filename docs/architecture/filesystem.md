Filesystem
==========

Two roots. They are not the same directory.

Cluster configuration
---------------------

`/etc/gamed` exists on every host that runs one of these processes:
game hosts, the Apache host, the MariaDB host, and any AI host.
Owned by `gamed`. The directory is traversable by `www-data`.

It holds `master.conf` and the MariaDB credential files.
`master.conf` names allowed game hosts, the control-listener
address, the PHP peer, the credential path, the path of the game
root, and the game-port range. That range is a base and a count.
`game_port_base=9000` and `game_port_count=100` are ports 9000
through 9099. It is operator configuration. A web request cannot
change it.

`master.conf` is mode `0440` and group `www-data`, so PHP can read
the listener address. The panel's path is `MASTER_CONF` in
`/var/www/html/lib/app.php`. The provisioning credential file stays mode
`0400`. PHP cannot read it. The communication daemon reads
`/etc/gamed/comm.cnf`. The simulation daemon reads
`/etc/gamed/sim.cnf`. The plane host and the worker read
`/etc/gamed/agent.cnf`. The message sample is
`message/config/etc-gamed/message.cnf`, installed as
`/etc/gamed/message.cnf`. Nothing reads that file yet.
All four are mode `0400`. `gamed_sim` inserts
`simulation_log` and `simulation_trace`. `gamed_agent` inserts
`agent_log`. The master inserts `core.operator_audit` through
`masterd_provision`.

In each of those credential files, `host=localhost` selects the
socket account. An IP in `host` selects the TCP account, the same
user at `@%`. The client uses TCP for that IP even when
`--protocol=socket` is set. `-h localhost` on the command line
selects the socket account. MariaDB accepts that TCP connection
when `bind-address` includes the address. The two rows and their
privileges are in `lamp.md`.

The control-channel secret is a static 32-byte value, stored as 64
hex digits on a `key=` line. `openssl rand -hex 32` prints those
digits. The operator writes them when the cluster is stood up. PHP
does not generate the secret, and creating a game does not either.
The master reads `/etc/gamed/control.key`, mode `0400`. PHP reads
the same value from the `[control]` section of the gameweb
credential file and sends it on create, start, stop, restart, and
delete. That frame is how the admin pages command the master, so
both files hold the same digits: the master reads one, and PHP
reads the other. It is not in `master.conf` and not in `core`.
Changing it is an edit of those two files and a restart of the
listener.

Game root
---------

The trusted game root is `/home/gamed`, owned by `gamed`. People edit
it. Scripts do not. PHP does not.

A config name `alpha` is the file `/home/gamed/alpha.conf` and the
directory `/home/gamed/alpha/`. The catalog stores the name. The
master joins `name.conf` to this root, rejects escape and a missing
file, and passes the resolved path to the simulation at spawn.

Large maps may live elsewhere, such as `/opt/gamed`. Only the config
file names that path. The simulation never learns a map from the
database.

Runtime files, pid files, and the control socket live under a run
directory `master.conf` also names. They do not live in the game
root.

One ready game per config name on a host. A second start against the
same name is refused. A rules upgrade is a copied config under a new
name.

This file is the boundary. It does not define catalog columns. That
is schema.md.
