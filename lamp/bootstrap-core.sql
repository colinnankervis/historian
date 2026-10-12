-- Bootstrap only. Not a second writer of completion.
-- Run as the provisioning account. Do not mark catalog rows ready.

CREATE DATABASE IF NOT EXISTS core;

-- Tables: users, membership, catalog, hosts, lobby board,
-- lobby messages, operator audit.
-- Column detail is schema.md. This file creates the database.
-- Fill tables when schema.md is landed as SQL.
