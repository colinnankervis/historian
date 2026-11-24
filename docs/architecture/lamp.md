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

MariaDB is not public. Bind it to the lab address when another
host connects. Leave `skip-networking` off so those hosts can
connect. Do not forward port 3306. `localhost` means the Unix
socket. A credential `host` that is an IP is TCP to that address.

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
that row on disconnect, inserts `communication_log`, and reads
`id`, `agent_id`, and `display_name` on `caste` plus `worker_name`, `slot`,
`caste_id`, and `script` on `worker_slot`. `gamed_sim` inserts `simulation_log` and `simulation_trace`.
The simulation password is in `/etc/gamed/sim.cnf`. `gamed_agent`
inserts `agent_log` and reads the script selector. The password
is in `/etc/gamed/agent.cnf`. `gamed_message` selects `team` and
`team_member`. The sample is `message/config/etc-gamed/message.cnf`
and the installed file is `/etc/gamed/message.cnf`. Nothing reads
it yet. The master inserts
`core.operator_audit` through `masterd_provision`.

Each of `gameweb`, `masterd_provision`, `gamed_comm`, `gamed_sim`, `gamed_agent`, and `gamed_message`
is two rows with the same password and the same privileges.
`@localhost` is the Unix socket. `@%` is TCP from any client
address. `lamp/account-hosts.sql` copies the socket password onto
`@%` and grants `masterd_provision` the schema privileges on both
rows, before `core` exists. A later password change is applied to
both rows. `host=localhost` selects the socket. An IP in `host`
selects TCP, and the client uses TCP for that IP even when
`--protocol=socket` is set. `-h localhost` on the command line
selects the socket account. `bind-address` decides which interfaces
accept TCP. The `@%` row does not open the port.

The operator login stays the socket account. It is not copied to
`@%`. No `root` grant except localhost.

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
