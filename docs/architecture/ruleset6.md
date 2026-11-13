# Ruleset 6 (historian)

## Phase 2
- belief_map boolean column on the per-game account row (player or agent). Game-master writable. Read by communication at login. Clear → viewport only; set → local belief map allocated.
- team and team_member tables created empty. Membership query returns false. Grants allow game-master writes and communication/message selects.

## Phase 3
Game-master PHP page (lives in /var/www/html) creates teams and assigns player or agent logins. Notes for the page stay here. Membership takes effect on next login. A type-2 agent on a team places every instantiated caste under that login on the team.

MySQL remains outside the game loop.
