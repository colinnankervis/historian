LAMP
====

The web front end is Apache, PHP, and a MySQL-compatible server. On
Devuan that server is MariaDB from the distro packages. Oracle MySQL
is not in the Devuan repositories. This note says MySQL for the
server and MariaDB where the package or the command differs.

The lab host runs Devuan with OpenRC, not systemd. Service control is
`service`, not `systemctl`. The same packages install on Ubuntu. On
Fedora the Apache package and service are `httpd`, and the worker
user is `apache` rather than `www-data`.

Packages
--------

Installed from the distro, taking the defaults:

    apache2
    mariadb-server
    mariadb-client
    php
    libapache2-mod-php
    php-mysql

`apache2` serves `/var/www/html` and runs workers as `www-data`.
`libapache2-mod-php` is what executes `.php` instead of showing the
source. `php-mysql` is `mysqli` and `pdo_mysql`. `mariadb-client`
provides `mariadb` and the `mysql` compatibility command, plus
`mariadb-dump`.

Optional, and not required for a page to run: `php-cli`,
`php-mbstring`, `php-xml`, `php-curl`, `php-gd`, `php-zip`. The CLI
and `mbstring` are the ones a board wants. The others wait until a
script needs them.

C and C++ daemons link MariaDB Connector/C, not Apache and not PHP:

    libmariadb-dev
    libmariadb-dev-compat
    pkg-config

Include `<mysql.h>` and link through `pkg-config --libs libmariadb`.
Do not hard-code the include path.

Accounts
--------

The Unix service account is `mysql`, home `/nonexistent`, shell
`/usr/sbin/nologin`. Leave it that way. A second server instance, if
one is ever needed, still runs as `mysql` with its own datadir, port,
socket, and pid file. It does not get a second Unix user.

Database `root` is not a Unix login. On this install it arrived as
`mysql_native_password` with an empty password, so any local process
could open it. The Debian secure-install script only prints that
MariaDB is already secure and should not be run. Set root to the
socket plugin so only operating-system root can connect:

    ALTER USER 'root'@'localhost' IDENTIFIED VIA unix_socket;

Application accounts are rows in `mysql.user`, not Unix users. PHP
connects as `gameweb@localhost`. Daemons on other lab hosts connect
as `gamed` at the lab subnet. No `root` grant except localhost. No
account at `%`.

Two schemas on one server are enough for development: the live name,
and a scratch schema such as `gametest`. The client selects the
schema at connect time. A second mysqld is only for a different
server version or config.

Network
-------

Apache is reachable on the lab. MariaDB is not public. Bind it to the
lab address in `/etc/mysql/mariadb.conf.d/50-server.cnf`, not to
`0.0.0.0`. Leave `skip-networking` off so other cluster hosts can
connect. Do not forward port 3306.

`localhost` in a client means the Unix socket. Another host must use
the lab address and port 3306. PHP on the database host keeps using
`localhost`. A PHP config must not hard-code a socket path. Devuan
and Ubuntu use `/run/mysqld/mysqld.sock`. Fedora uses
`/var/lib/mysql/mysql.sock`.

Credentials stay out of the document root. A file such as
`/etc/gamesystem/db.cnf`, owned `root:www-data`, mode `0640`, is the
pattern. Files under `/var/www/html` are owned by root and readable
by `www-data`, not writable by it.

What was proved
---------------

The default Apache page answered on localhost and from another host
on the lab. A `gameweb` login then read a `note` table in `gametest`
both from the `mariadb` client and from a PHP page served by Apache.
The page was removed. It contained the database password in the clear.

Public later
------------

Only Apache, and the game daemon, face the outside. MariaDB stays on
the cluster network. Before that day: `ServerTokens Prod`,
`ServerSignature Off`, `expose_php = Off`, `display_errors = Off`,
`log_errors = On`. HTTPS is deferred. Plain HTTP is acceptable only
while no host is reachable from outside. The login path does not
change when `http` becomes `https`.

This file is the install. It does not define the login handoff. That
is auth.md.
