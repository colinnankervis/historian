HTMX
====

The panel is Apache and PHP. HTMX is one script tag. It asks for
HTML and swaps it into a card or the pane. The server still returns
HTML. There is no JSON API and no second process.

No client application
---------------------

HTMX does not route, and it does not keep state. The rail links are
ordinary links. A first visit is a full PHP page, so the panel works
if the script does not run. A swap fills the target that the markup
named. It does not replace the shell.

Targets
-------

Players. A filter submits with `hx-get` and fills the list card.
A name fills the detail card. The list stays.

Board. The thread list is a page. Opening a thread fills the pane.
A reply posts and swaps the thread card.

Messages. The list stays. One message fills the right-hand card.
The game master is another recipient.

Stats. The leaderboard card may poll. Nothing else does.

Admin. A script toggle posts, checks the role, flips the row, and
returns the script list. The log tail may poll. PHP does not run an
agent. The game server reads the enabled rows.

A dead session returns the login card instead of the fragment.

Markup
------

Attributes are `hx-get`, `hx-post`, `hx-target`, and `hx-swap`.
`hx-swap` is `innerHTML`. The fragment is the inside of the card,
not a page. The CSRF token is a header from a meta tag. PHP checks
the session and the role before it writes.

This file is the swap. Duties are php.md. Login is auth.md.
The look is front.md.
