# TODO

## Code

- [ ] Fix `git c --author "X <x>" msg` putting the author into the message. The fix changes how `git c` reads flags. [app-audit]
- [ ] Remove the personal email from old commits in this public repo. It needs a history rewrite. [app-audit]

## Other

- [ ] On machines with an old checkout, run `git pull`: it brings `bin/_shared.sh` and `bin/_prune.sh` in place of `bin/_lib.sh`. Any local script that sources `bin/_lib.sh` needs the new names. [rewrite-repo]
