# Ruleset 6 (historian)

## Phase 2

`spawn_location` is gone from `player_profile` and from `agent_profile`.

`belief_map` is `TINYINT(1) NOT NULL DEFAULT 0` on both, with a check that allows 0 or 1. Clear is the viewport only. Set is the local belief map. A game master, or an application admin, writes it on the same profile form as the display name. The page connects as `gameweb`. Communication reads the column at login. A set flag allocates that login's belief map. A clear flag stays on the viewport path.

`team` and `team_member` are created empty. `login_type` 1 is a player (`core.users.id`). `login_type` 2 is an agent (`agent.id`). A login may belong to at most one team. Communication selects membership at login. `gameweb` may select, insert, update, and delete both tables. `gamed_comm` and `gamed_message` may select them.

## Phase 3

`teams.php` (lives in /var/www/html) lets a game master:
- create and delete teams,
- subscribe or unsubscribe a player or agent login (at most one team per login),
- view current membership.

Follows the same simple pattern used for adding players to a game. Deleting a team removes the membership rows.

`message_log` table is created for the message process logging thread. PHP log page gains a card for it, placed below agent_log and above simulation_log.

Membership changes and team deletion do not require a full game restart; the message process re-reads on SIGHUP. A live session whose team vanishes is forced to disconnect by communication.

MySQL remains outside the game loop.
