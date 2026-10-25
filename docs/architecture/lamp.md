LAMP
====

The web front end is Apache, PHP, and a MySQL-compatible server. On
Devuan that server is MariaDB from the distro packages. This note
says MySQL for the server and MariaDB where the package differs.

The lab host runs Devuan with OpenRC, not systemd. Service control is
`service`, not `systemctl`.

One server
----------

One MariaDB installation. Inside it, `core` plus one database per
game instance. A second mysqld is not part of this design.

MariaDB is not public. Bind it to the lab address. Leave
`skip-networking` off so other cluster hosts can connect. Do not
forward port 3306. `localhost` means the Unix socket. Another host
uses the lab address.

Accounts
--------

Unix `mysql` runs the server. Leave it. Database `root` is socket
authentication for the operator, not an application login.

`gameweb` is the PHP account. DML only. It may insert a pending
catalog row and read placement. It may not create, drop, or advance
status.

The master daemon connects as a provisioning account. That account
runs DDL, heartbeats, and endpoint updates. Communication,
simulation, and agent accounts are narrower: their logs, and the
reads their job needs. `gamed_comm` reads `active_player`, deletes
that row on disconnect, and inserts `communication_log`. `gamed_sim` inserts `simulation_log`.
The simulation password is in `/etc/gamed/sim.cnf`.

No account at `%`. No `root` grant except localhost.

Credentials
-----------

`/etc/gamed` on every cluster host is owned by `gamed` and
traversable by `www-data`. It holds the MariaDB credential files
and `master.conf`. Credential files are mode `0400`.
`master.conf` is mode `0440` and group `www-data`, so PHP can
read it. The panel takes that path from `MASTER_CONF` in
`/var/www/html/lib/app.php`. Credentials stay out of the document
root. PHP reads a file it cannot write.

Packages and the install proof are unchanged from the earlier note.
`apache2`, `mariadb-server`, `php`, `libapache2-mod-php`, `php-mysql`.
Daemons link MariaDB Connector/C.

Public later
------------

Only Apache and the communication daemon face the outside. MariaDB
stays on the cluster network. HTTPS is deferred. Plain HTTP is
acceptable only while no host is reachable from outside.

This file is the install and the account split. Login is auth.md.
Schema is schema.md. Files are filesystem.md.
