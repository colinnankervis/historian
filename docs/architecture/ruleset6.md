# Ruleset 6 (historian)

## Phase 2

`spawn_location` is gone from `player_profile` and from `agent_profile`.

`belief_map` is `TINYINT(1) NOT NULL DEFAULT 0` on both, with a check that allows 0 or 1. Clear is the viewport only. Set is the local belief map. A game master, or an application admin, writes it on the same profile form as the display name. The page connects as `gameweb`. Communication reads the column at login. A set flag allocates that login's belief map. A clear flag stays on the viewport path.

`team` and `team_member` are created empty. A team name is unique in that game. `login_type` 1 is a player (`core.users.id`). `login_type` 2 is an agent (`agent.id`). A login may belong to at most one team. Communication selects membership at login. `gameweb` may select, insert, update, and delete both tables. `gamed_comm` and `gamed_message` may select them.

## Phase 3

`teams.php` (in `/var/www/html`, beside Players and Agents) is present. A game master, or an application admin, can:
- create and delete teams,
- subscribe or unsubscribe a player or agent login (at most one team per login),
- view current membership.

It follows the same pattern as adding players to a game. Deleting a team removes the membership rows. `team_member` has `UNIQUE (login_type, login_id)`.

`message_log` is created for the message process logging thread. The kinds are `start`, `stop`, `reload`, `forward`, and `drop`. A `forward` row is written when a viewport copy is dropped, and its detail names the publishing login. A delivery that drops nothing is not inserted. The Logs pane has a Message log card after the agent log and before the simulation log. A failed select says `This log is not available.` An empty table says `No rows.`

A new game gets the table from the master's schema and from `lamp/bootstrap-game.sql`. `core.grant_game_accounts` inserts `message_log` for `gamed_message` and selects it for `gameweb`. Do not run `lamp/grant-message.sql`. That file creates a user with a sample password.

After a saved team change, `teams.php` tries catalog opcode `reload-teams` when the game is `ready` and `opcode` is NULL. The master signals the message child. If the host is missing, the opcode is already set, or the frame fails, the team change stays and the page says the message process re-reads on SIGHUP. It does not roll the team change back. A live session whose team vanishes is forced to disconnect by communication.

Chat (say/team/world/whisper) rides the same bus; no additional tables are required for the basic cut.

MySQL remains outside the game loop.
