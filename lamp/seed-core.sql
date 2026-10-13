-- Lab seed for core. Run once, as the operator, after bootstrap-core.sql.
-- Does not insert a catalog row and does not mark a game ready.
--
-- The testing password for gameadmin is gameadmin.
-- The users row stores the full PHP password_hash result, not the password.
-- Signup records the new user id and the username. It does not record the secret.

USE core;

START TRANSACTION;

INSERT INTO users (username, password_hash, application_admin)
VALUES (
  'gameadmin',
  '$2y$12$9Zv6sXLlWph4hGwGN0oE8ODKHomSmfSeAMnd6sWvE/nrMnFx97e2.',
  1
);

INSERT INTO operator_audit (actor_user_id, actor, target, action, outcome)
SELECT id, username, username, 'signup', 'ok'
FROM users
WHERE username = 'gameadmin';

COMMIT;
