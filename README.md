# historian

Schema, grant scripts, and architecture notes. PHP pages are live in `/var/www/html` for testing, not in a directory beside the other repositories.

Lanes:

- `main` is the integration branch.
- `code`: Grok Build CLI (implementation + living docs/markdowns)
- `docs`: Grok.com web UI (snapshot, overwritten from code milestones)

Merge `code` back to `main` through a pull request. Overwrite `docs` from that milestone so the web UI sees the same state.
