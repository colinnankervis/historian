Filesystem
==========

Two roots. They are not the same directory.

Cluster configuration
---------------------

`/etc/gamed` exists on every host that runs one of these processes:
game hosts, the Apache host, the MariaDB host, and any AI host.
Mode `0400`, owned by `gamed`.

It holds `topology.conf` and that host's MariaDB credential file.
The topology file names allowed game hosts, the control-listener
address, the PHP peer, the credential path, and the path of the game
root. It is operator configuration. A web request cannot change it.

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
directory the topology file also names. They do not live in the game
root.

One ready game per config name on a host. A second start against the
same name is refused. A rules upgrade is a copied config under a new
name.

This file is the boundary. It does not define catalog columns. That
is schema.md.
