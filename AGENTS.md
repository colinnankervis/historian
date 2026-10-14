# Project instructions

- This repo holds schema, grant scripts, and architecture notes. PHP pages are live in `/var/www/html` for testing. They are not a directory beside the server and client repositories. Do not redefine a protocol layout or an agent decision here.
- Context notes live in docs/architecture.

## Branch rules

- Work on `code`. That branch is the source of truth for the programs and the notes. Update markdown there.
- `docs` is for the grok.com web UI. A discussion there may add a new context file. Bring that new file to `main`, then into `code`. Do not take any other change from `docs`.
- Overwrite `docs` from `main` after `code` is merged. Do not merge `docs` into `main` or `code`.
