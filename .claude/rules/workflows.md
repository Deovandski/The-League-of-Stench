---
paths:
  - ".github/workflows/**"
---
# Workflows

People wait for the checks on a pull request, so those stay short. In Sinoi-the-fisherman the first three rules took them from 33 to 39 minutes down to under 4, with no test dropped ([its pull request 1186](https://github.com/Deovandski/Sinoi-the-fisherman/pull/1186)). What the workflows build and deploy is in [publishing.md](publishing.md).
- **Slow tests are split over several machines.** A public repo gets 4 cores on each for free, so first run one test per core (the `game` part's `tools/game-tests.ts` does), each with a user folder of its own so no two share a save. When that still takes more than a few minutes, add a `matrix` of parts with `fail-fast: false`, so one run shows every failure. Each machine spends about half a minute setting up, so don't split what is quick already. To copy: Sinoi's `.github/workflows/pages.yml` and `tools/run_tests.py`.
- **A check in a browser waits for what it needs, never for a number of seconds.** Ask every 200 ms or so whether it's there, and give up after a longest wait that says what was missing. To copy: `until()` in Sinoi's `tools/check_fresh_deploy.py`.
- **A pull request builds only what a reviewer opens.** Slow builds (Android, Steam Deck, macOS) go to a nightly workflow, which skips the night when `main` hasn't moved since its last good run. Give each build workflow `workflow_dispatch`, to run it by hand on a branch, and `workflow_call`, so the nightly one runs the same file. To copy: `.github/workflows/nightly.yml` in the [template](https://github.com/Deovandski/Deovandski-repo-template/blob/main/.github/workflows/nightly.yml) or in Sinoi.
- **Workflows only read the repo** (`contents: read`). A job that has to write asks for it itself, does nothing else, and runs only after a merge, like `pills` in `ci.yml`.
- **An action that isn't GitHub's or Deovandski's is used by its full commit,** with the version in a comment, because its owner can move a version number to other code. `npm test` checks it. Why: [the security standard](https://github.com/Deovandski/Deovandski-repo-template/blob/main/docs/SECURITY-STANDARD.md).
- **Every job has a `timeout-minutes`,** a few times longer than it takes: GitHub's own limit is 6 hours. `npm test` checks it. It counts from when the job starts, so it doesn't shorten the wait for a free machine.
- **A scheduled run starts when GitHub has room,** not on the minute: Sinoi's 3:39 AM ones started 7 to 11 hours late five days in a row (December 2026), and on a busy day one can be dropped. Never count on the hour, or on yesterday's run having happened. In a public repo GitHub also turns schedules off after 60 days without activity; turn them back on in the Actions tab.
