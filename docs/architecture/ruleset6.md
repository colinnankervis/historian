# Ruleset 6 (historian)

## Phase 2

`spawn_location` is gone from `player_profile` and from `agent_profile`. Players have `spawn_x` and `spawn_y`, both `INT NULL`. Both null is no suggestion. Both set is one absolute world cell. A check requires the pair. `agent_profile` has no login location.

`team_map` is `TINYINT(1) NOT NULL DEFAULT 0` on both, with a check that allows 0 or 1. The flag gates publish and receive of viewports. Communication publishes each stitched viewport and the receiver forwards it as MAP_DELTA. Communication keeps no local image. A flag-clear account ignores map traffic and still uses chat, desire, and inspect. A game master, or an application admin, writes it on the same profile form as the display name. The page connects as `gameweb`. Communication reads the column at login. The message process stores no map.

`team` and `team_member` are created empty. A team name is unique in that game. `login_type` 1 is a player (`core.users.id`). `login_type` 2 is an agent (`agent.id`). A login may belong to at most one team. Communication selects membership at login. `gameweb` may select, insert, update, and delete both tables. `gamed_comm` and `gamed_message` may select them.

## Phase 3

`teams.php` (in `/var/www/html`, beside Players and Agents) is present. A game master, or an application admin, can:
- create and delete teams,
- subscribe or unsubscribe a player or agent login (at most one team per login),
- view current membership.

It follows the same pattern as adding players to a game. Deleting a team removes the membership rows. `team_member` has `UNIQUE (login_type, login_id)`.

`message_log` is created for the message process logging thread. The kinds are `start`, `stop`, `reload`, `forward`, and `drop`. A `forward` row is written when a viewport copy is dropped, and its detail names the publishing login. A delivery that drops nothing is not inserted. The Logs pane has a Message log card after the agent log and before the simulation log. A failed select says `This log is not available.` An empty table says `No rows.`

A new game gets the table from the master's schema and from `lamp/bootstrap-game.sql`. `core.grant_game_accounts` inserts `message_log` for `gamed_message` and selects it for `gameweb`. Do not run `lamp/grant-message.sql`. That file creates a user with a sample password.

A saved team change in `teams.php` is a row in `team` or `team_member`. The pane does not send a control frame. Communication reads the membership at the next login and announces it to message. A socket that is already open keeps the team from that login until it disconnects or a game-master kick or destroy closes it.

Chat (team/world/whisper) rides the same bus; no additional tables are required for the basic cut.

MySQL remains outside the game loop.
