# Ruleset 6 (historian)

## Phase 2

`spawn_location` is gone from `player_profile` and from `agent_profile`.

`belief_map` is `TINYINT(1) NOT NULL DEFAULT 0` on both, with a check that allows 0 or 1. Clear is the viewport only. Set is the local belief map. A game master, or an application admin, writes it on the same profile form as the display name. The page connects as `gameweb`. Communication reads the column at login. A set flag allocates that login's belief map. A clear flag stays on the viewport path.

`team` and `team_member` are created empty. `login_type` 1 is a player (`core.users.id`). `login_type` 2 is an agent (`agent.id`). Communication selects membership at login and discards the row. This phase does not publish or receive. `gameweb` may select, insert, update, and delete both tables. `gamed_comm` and `gamed_message` may select them. `gamed_message` does not write them.

An existing game does not gain the column or the tables from `CREATE TABLE IF NOT EXISTS`. The operator changes `game_alpha` in `lamp/phase2-belief-map.sql` and runs it once. That file does not mark a catalog row ready. The commented call is how the new grants are applied after `lamp/grant-game-accounts.sql` is sourced and after `gamed_message` exists:

```sql
ALTER TABLE player_profile
  DROP COLUMN spawn_location,
  ADD COLUMN belief_map TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT player_profile_belief_map CHECK (belief_map IN (0, 1));

ALTER TABLE agent_profile
  DROP COLUMN spawn_location,
  ADD COLUMN belief_map TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT agent_profile_belief_map CHECK (belief_map IN (0, 1));

CREATE TABLE IF NOT EXISTS team (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS team_member (
  team_id BIGINT UNSIGNED NOT NULL,
  login_type TINYINT NOT NULL,
  login_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (team_id, login_type, login_id),
  CONSTRAINT team_member_type CHECK (login_type IN (1, 2)),
  CONSTRAINT team_member_team FOREIGN KEY (team_id) REFERENCES team (id)
    ON DELETE CASCADE
) ENGINE=InnoDB;
```

## Phase 3

Game-master PHP page (lives in /var/www/html) creates teams and assigns player or agent logins. It works the way the Players pane adds a user to a game: a master of that game, or an application admin, creates the team and adds the login. Notes for the page stay here. Membership takes effect on next login. A type-2 agent on a team places every instantiated caste under that login on the team. The page is not built in this cut.

MySQL remains outside the game loop.
