Front
=====

The panel is a tool. Nostalgia stays in the game. The page uses the
display: body text at 16px, labels at 14px, page title around 28px,
line height about 1.5. A 72-character measure for posts and messages.
The rest of a wide screen is margin.

Shell
-----

A fixed left rail and a scrolling pane. The rail holds the wordmark
and the links: Players, Board, Messages, Stats, and Admin for a game
master. Width around 220px. The active item is a quiet background
fill. Rail links are ordinary links. At a narrow width the rail
stacks above the pane. Login has no rail. One centered card.

The pane has a title and one context line, then the content. Tables
and the grid may run wider than the text measure. They stay inside
the pane.

Color
-----

One hand-written stylesheet. Custom properties for background,
surface, text, muted text, line, and accent. Light is off-white and
near-black. Dark is the same layout with the variables flipped. The
choice is a `data-theme` attribute on the root and a short script
that writes it to local storage.

Accent is used once: the primary button and the active rail item.
Links are the text color. Underline appears on hover. No browser
default blue, and no visited purple.

Cards
-----

A card is a 1px border, 10px radius, and 16px of padding. No shadow.
Tables live inside cards. The header row is the body size, medium
weight, and dimmer.

The bento grid is for Stats and Admin only. Uneven tracks, 12px gap.
On a narrow screen it becomes one column. Other pages are a list and
a detail, or a single column of text.

Motion is a 150ms color change. A card swap may fade. Nothing moves
on load. `prefers-reduced-motion` turns the fade off.

This file is the look. Swaps are htmx.md. Duties are php.md.
