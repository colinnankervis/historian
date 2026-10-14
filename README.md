# historian

Schema, grant scripts, and architecture notes. PHP pages are live in `/var/www/html` for testing, not in a directory beside the other repositories.

Lanes:

- `main` is the integration branch.
- `code` is the working branch and the source of truth.
- `docs` is what the web UI reads. Overwrite it from `main`. A new file that exists only on `docs` can be added to `main` and then to `code`. Do not merge `docs` back.
