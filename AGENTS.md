# Project instructions

- This repo holds schema, grant scripts, and architecture notes. PHP pages are live in `/var/www/html` for testing. They are not a directory beside the server and client repositories. Do not redefine a protocol layout or an agent decision here.
- Context notes live in docs/architecture.

## Branch rules

- Work on `code`. That branch is the source of truth for the programs and the notes. Update markdown there.
- `docs` is the branch the Grok.com web UI pushes. A session may add markdown under `docs/architecture` there. `merge-to-main.sh docs` merges that branch into `main`. `merge-to-main.sh code` merges `code` into `main`. Then `sync-lanes.sh` brings `main` back into `code` and `docs`.
