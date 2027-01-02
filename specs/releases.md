# Releases

## What it does for the person

Each qualifying push to `main` gets a GitHub release in this repo, such as `v2026.10.30.1`. Its notes list the commits since the
release before, so a reader sees what changed without reading the log.

## User flows

1. A PR merges into `main`.
2. Checks reports its result independently.
3. Release tags the current main commit and publishes the release notes.

## How it works

- **`.github/workflows/release.yml`** starts from a qualifying main push or a
  manual run on main. It verifies the source immediately before publication.
- The release workflow pins the shared change-detection action to a commit and
  checks out the release revision with credential persistence disabled. The
  publish step authenticates `gh` through `GH_TOKEN`.
- **`.github/scripts/next-version.sh`** picks the tag: the date, then the
  number of the release that day.
- **`.github/scripts/release-notes.sh`** writes the notes from the commits
  since the last tag. A `feat:`, `fix:` or `perf:` subject, or a plain one
  that starts with Add, Fix, Faster or Speed up, lands under New, Fixes or
  Faster. The body drops `Co-authored-by` and `Signed-off-by` in any case.

## Limits

- **Notes only** the repo builds no file, so the release carries none.

## Changes

### 2027-01-02 Dependabot checks (DB02)

[Shared CI plan DB02](https://github.com/workbench-soft/ci/blob/main/specs/shared-workflows.md#2027-01-02-dependabot-only-pre-merge-checks-and-recovery).

- [ ] DB02-git-aliases: run the existing Linux and Windows lint, E2E and Windows launcher smoke checks on same-repository Dependabot PRs. The trusted callback requires signed metadata, green checks and the exact head. Ordinary PRs retain their existing branch-check switch. Dispatch lint and Release after merge. State: implementation prepared; hosted validation and automated merge remain open.

### 2026-12-17 Publish releases independently of Checks

REL02 in the [workspace rollout](https://github.com/workbench-soft/workspace/blob/main/specs/release-check-independence.md)
moves release dispatch to source pushes and verifies main again before
publication. Existing diagnostics continue separately.

### 2026-10-30 a release after each passing check

- **Why** the repo had checks and shipped no release, so a merge left no
  tagged point to go back to.
- **Changes** the Release workflow and its two scripts come from the
  `repo-ci` templates. `.gitattributes` keeps LF endings on `*.sh`.
- **Steps** this spec, then the workflow and scripts, then the docs.
- **Docs** `README.md`, `CHANGELOG.md`, `docs/features.md` and `docs/architecture.md`.

### 2026-11-09 week review

- **Why** the parallel release change left stale comments, a tag pushed before its release and agent rules in the docs.
- **Changes** `release.yml` follows the `repo-ci` template, `wait-for-checks.sh` gets its run bit, and the pasted "Release build timing" sections go.
- **Docs** `README.md`, `docs/architecture.md`, `docs/user-flows.md`, `CHANGELOG.md`.

### 2026-11-10 Release starts on workflow_run

- **Why** f7cd252 moved Release from a push run that waited for lint to `workflow_run` of lint, so no job holds a runner while it waits.
- **Docs** the top of this spec and the README describe the `workflow_run` start.
