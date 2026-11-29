# TODO

## rewrite-repo

- [ ] Machines with an old checkout: `git pull` brings `bin/_shared.sh` and `bin/_prune.sh` in place of `bin/_lib.sh`. Any local script that sources `bin/_lib.sh` needs the new names.

## app-audit

- Left: `git c --author "X <x>" msg` puts the author into the message. A fix changes how `git c` reads flags.
- Left: old commits carry a personal email in a public repo. Removing it needs a history rewrite.
- Left: the commit hook checks the working copy of each staged file, so an unstaged edit in a staged file can still block the commit. The fix needs a temp index or a checkout of the staged blobs.
