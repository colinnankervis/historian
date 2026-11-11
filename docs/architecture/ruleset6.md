# Ruleset 6 (historian)

## Phase 2 — team tables

Create two tables in the game schema (empty):

- `team` — master list of teams in a game (id, name, created_at, …)
- `team_member` — membership by login (team_id, login_type, login_id)

login_type distinguishes player (1) from agent (2). login_id is user_id or agent.id.

Grants: game-master role may INSERT/UPDATE/DELETE; communication and message accounts may SELECT.
Tables stay empty in Phase 2. The “is this login on a team?” query returns false for every existing login, so current logins continue to work unchanged.

MySQL remains outside the game loop. No simulation or communication data is stored here.

## Phase 3 — game-master UI

A PHP page (living in the html tree under /var/www/html) lets a game master:
- create and delete teams,
- assign or remove player logins and agent logins.

Architectural notes for that page live in this historian repository (the html tree has no docs branch).
Membership changes take effect on next login (client restart or agent unload/reload).
A type-2 agent login on a team places every instantiated caste under that login on the same team.
