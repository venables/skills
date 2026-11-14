# orchestrate-features

Build one or more features with an orchestrator pattern in Herdr. The session
you talk to becomes the orchestrator. Each feature gets a Claude worker in its
own herdr-core (`hc`) terminal and its own git worktree. The orchestrator holds
the goal, writes the briefs, coordinates overlap, checks each result against the
goal, and brings major architecture decisions, scope growth, and merges to you.
Each worker watches its own PR and fixes comments, failed checks, and conflicts.

This is not the Anthropic `feature-dev` plugin. `/feature-dev` is a
single-session workflow, and this skill leaves it alone.

## Install

```
npx skills add venables/skills --skill orchestrate-features
```

## How to use it

From inside the repo, in a Herdr terminal, ask Claude Code in plain English:

- "feature dev: add CSV export and rate limits"
- "lets build these three features"
- "new feature: webhooks for payouts"

One feature is enough.

## What it does

1. **Plans.** Splits the request into features (one branch and one PR each),
   reads the code, finds the files and contracts that features share, asks you
   only what it cannot decide, and writes a plan file with the goal and the
   non-goals.
2. **Makes the worktrees.** One worktree (using `wt`) per feature, on branch
   `feat/<slug>`, made one at a time.
3. **Writes a brief per feature.** Goal, scope, out of scope, starting points,
   shared contracts, and the standing rules.
4. **Starts the workers.** One `hc run --bg` per feature, as children of the
   orchestrator. They show in the agents sidebar of Herdr.
5. **Waits without blocking.** The orchestrator ends its turn. `hc` wakes it
   when a worker reports, is blocked, or exits. You can talk to it at any time.
6. **Holds the goal.** It checks each PR against the plan file and sends work
   that is out of scope back, or files a ticket.
7. **Escalates.** A new dependency, a schema or public API change, a new
   pattern, a security-sensitive change, scope growth, or a merge comes to you
   with options and a recommendation.
8. **Closes out.** When every PR is merged or closed, it ends the workers and
   removes the worktrees.

Each worker follows the [`ship`](../ship) playbook and opens a PR. Nothing
merges without you, and no worker sends a message to a person.

## Gotchas

- **Needs herdr-core.** `HC_TERMINAL_ID` set, plus `hc`, `gh`, and `wt` on
  PATH. Outside a herdr-core terminal the skill stops and says so.
- **Templates.** Workers use the `hc` template `worker`, and reviews use
  `reviewer`, when `hc templates` lists them. If not, plain `claude` runs.
- **Workers stay alive** until their PR is merged or closed. Review comments
  are handled in the same worktree.
- **The plan, the briefs, and the status files** live in
  `~/.cache/orchestrate-features/<repo-name>/`.

## Scripts

- `scripts/pr-watch.sh <pr-url> <terminal>` polls a PR and sends one line to
  the terminal with `hc send` when the state, the failed checks, the reviews,
  the comments, or the conflict state change. Then it exits. A worker starts
  it again after it handles the change.
- `tests/pr-watch.sh` tests the watch with fake `gh` and `hc` programs.
