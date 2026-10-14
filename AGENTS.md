# Project instructions

- This repo holds schema, grant scripts, and architecture notes. PHP pages are live in `/var/www/html` for testing. They are not a directory beside the server and client repositories. Do not redefine a protocol layout or an agent decision here.
- Context notes live in docs/architecture.

## Branch rules

- Grok Build CLI sessions work only on the `code` branch (or feature branches off it).
- Never switch to, check out, or write on the `docs` branch.
- Update documentation, AGENTS.md, and other markdown files in the `code` branch alongside the code.
- The `docs` branch is for Grok.com web UI sessions. It is periodically overwritten from the current milestone state of the code side so web sessions see up-to-date results. Do not treat `docs` as a place for ongoing implementation work.
