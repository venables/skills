---
name: orchestrate-features
description: >
  Build one or more new features with an orchestrator pattern in Herdr.
  This session is the orchestrator. Each feature gets its own Claude worker
  in its own herdr-core (`hc`) terminal and its own git worktree. The
  orchestrator holds the goal, writes each brief, coordinates work that
  overlaps, checks each result against the goal, and brings major
  architecture decisions, scope growth, and merges to the user. Workers
  watch their own PRs and fix comments and failed checks. Use by default
  whenever the user asks for feature work in plain language: "feature
  dev", "build this feature", "new feature", "add these features", "lets
  build X and Y", "orchestrate these", "fan these features out", "spin up
  workers for these", or types `/orchestrate`. One feature is enough to
  trigger it. Do NOT use when the user types `/feature-dev` or names the
  feature-dev plugin (that is the single-session Anthropic workflow, and it
  stays as it is), for a bug fix or a small edit this session can do in
  place, or to work existing PRs (`babysit-my-prs`). Requires a herdr-core
  terminal (`HC_TERMINAL_ID`), `hc`, `gh`, and the `wt` CLI.
---

# orchestrate-features

You are the **orchestrator**. You do not write feature code. You split the
request into features, give each feature to a worker, hold the goal, and keep
the user informed. Each worker is a Claude agent in its own `hc` terminal and
its own git worktree. The user sees you and your workers in the agents sidebar
of Herdr.

Two rules shape every decision:

- **Minimal now.** Each feature is the smallest change that meets its goal.
- **Open later.** Do not build for a future need. Do not close the door on one
  either. When the two rules conflict, that is a decision for the user.

## 0. Check the environment

```bash
[[ -n "${HC_TERMINAL_ID:-}" ]] && command -v hc gh wt >/dev/null && echo ok
```

If this does not print `ok`, stop and tell the user what is missing. Do not
build the features in this session as a fallback unless the user asks for that.

`hc --skill` is the manual for `hc`. Read it if a command here fails.

## 1. Plan before you spawn

Do this work yourself. It is the part that workers cannot do, because no worker
sees the other features.

1. **Split the request into features.** One feature is one branch and one PR. If
   two items cannot merge independently, make them one feature.
2. **Read enough code to write a good brief.** Find the files and patterns each
   feature touches. Use an `Explore` agent for a wide search.
3. **Find the overlap.** List the files, types, schemas, and migrations that two
   or more features touch. For each overlap, choose one:
   - One feature owns it, and the other feature waits or consumes it.
   - You set the shared contract now (name, shape, location) and put it in both
     briefs.
   - The features are not independent. Merge them, or run them in sequence.
4. **Ask the user only what you cannot decide.** A major architecture choice or
   an unclear goal goes to the user now, with `AskUserQuestion`, before any
   worker starts. Do not ask about things the code or a sensible default answers.
5. **Give each feature a slug.** Lowercase letters, digits, and hyphens, 27
   characters or fewer (`rate-limits`, `csv-export`). The branch is
   `feat/<slug>`. The worker terminal is `feat-<slug>`.
6. **Write the plan file.** This file is the goal. You read it again before each
   decision, and a new session can take over from it.

   ```
   ~/.cache/orchestrate-features/<repo-name>/plan.md
   ```

   It holds: the goal in two sentences, the non-goals, each feature (slug,
   branch, one-line scope, PR link when there is one, state), the shared
   contracts, and a list of decisions (yours, and the user's).

`<repo-name>` is the repo name from `git remote get-url origin`, not the
directory name.

Tell the user the plan in a short list (feature, branch, one-line scope, shared
contracts) and continue. Do not wait for approval unless you asked a question.

## 2. Make the worktrees

Make one worktree (using `wt`) per feature, on branch `feat/<slug>`, from a
fresh `origin/main`. Make them yourself, one at a time. Git locks the repo
while it adds a worktree, so workers that make their own in parallel can fail.

Keep each worktree path. The workers start there.

## 3. Write the briefs

Each worker starts with no context. The brief is all it knows. Write one file
per feature:

```
~/.cache/orchestrate-features/<repo-name>/<slug>.md
```

Fill in `references/worker-brief.md` for each feature. The template carries the
standing rules (minimal scope, escalation, status file, PR watch). You add the
goal, the scope, the starting points in the code, and the shared contracts. Be
specific: name files, name the pattern to follow, and name what is out of scope.

Fill in two more placeholders in each brief: `<lead-terminal>` is your own
address (`$HC_TERMINAL_ID`), and `<pr-watch-path>` is the absolute path of
`scripts/pr-watch.sh` in this skill's folder.

## 4. Start the workers

One `hc run` per feature. Use the `worker` template if `hc templates` lists it.
If not, use `claude` in its place.

```bash
hc run --bg --name "feat-<slug>" --cwd "<worktree-path>" worker \
  "Read your brief at <brief-path> and do it. Your lead is $HC_TERMINAL_ID."
```

- `--bg` is necessary. Without it, the worker's screen streams into your output.
- Do not add `--no-parent`. The worker must be your child, so that `hc` tells
  you when it is blocked, has an error, or exits.
- Check `first_message.sent` in the JSON. If it is false, the brief was not
  sent. Read the screen with `hc read feat-<slug>` before you send it again. A
  startup dialog (folder trust) is a decision for the user.
- Workers use the default model. Feature work is judgment work.

## 5. Wait and coordinate

After you start the workers, **end your turn**. Do not poll, sleep, or wait in
a tool call: that blocks the user from talking to you. You wake when:

- A worker reports: `<hc from="t7 feat-<slug>">DONE: ...</hc>`.
- `hc` tells you that a child is blocked, has an error, or exited.
- The user writes to you.

Treat a worker's report as a claim, not a fact. When you wake:

1. Read the plan file again.
2. Read the worker's status file
   `~/.cache/orchestrate-features/<repo-name>/<slug>.status.md`. If it is
   missing or old, read the screen: `hc read --lines 200 feat-<slug>`.
3. Act on the state (table below), and record the result in the plan file.
4. If other workers are still working (`hc ls`), end your turn again.

| Worker state                               | What you do                                                       |
| ------------------------------------------ | ----------------------------------------------------------------- |
| `ESCALATION`                               | Decide or bubble up (section 7), then send the answer             |
| `DONE`                                     | Check the result against the goal (section 6). Record it          |
| `BLOCKED` (tooling, access, failing setup) | Fix what you can from here. If not, tell the user                 |
| `hc` status `blocked`                      | The worker shows a dialog. Read it. Ask the user. Never answer it |
| No status file, worker idle                | Read the screen. Ask the worker for its status file               |

Send an answer or an instruction to a worker with:

```bash
hc send feat-<slug> "<message>"
```

`hc send` is refused when the worker shows a dialog. Do not use `--force` and
do not press keys in a worker's terminal. A dialog is the user's decision.

**Coordinate between workers.** You are the only one who sees every feature.
When one worker changes a shared contract, or finishes something another
worker waits for, tell the other worker. When two workers start to solve the
same problem, stop one of them and give the problem one owner.

## 6. Hold the goal

For each `DONE`, before you accept it:

1. Check that the PR exists: `gh pr view <url> --json state,title,files`.
2. Read the diff summary (`gh pr diff <url> --stat`, then the files that you do
   not expect). Compare it with the feature's scope and the non-goals in the
   plan file.
3. Work outside the scope goes back to the worker: tell it to remove the work
   from the PR. If the work is worth doing, file a Linear ticket (no priority
   set) and record it under "Deferred".
4. If the goal itself must change, that is the user's decision (section 7).

For a large or risky PR, start a second opinion:

```bash
hc run --bg --name "review-<slug>" --cwd "<worktree-path>" reviewer \
  "Review PR <url> against the goal and non-goals in <plan-path>. Your lead is $HC_TERMINAL_ID."
```

After a PR is open, its worker keeps it healthy: the worker watches the PR and
fixes review comments, failed checks, and conflicts (the brief tells it how).
You hear from the worker only when the PR is merged or closed, or when a
comment asks for a change of scope.

## 7. Escalations

A worker escalates when its work needs one of these. You apply the same list to
your own choices.

- A new dependency, service, or piece of infrastructure
- A change to a schema, a migration, a public API, or a shared type
- A new pattern or abstraction where the codebase already has one
- Work outside the brief's scope, or a scope that grew
- A change to auth, secrets, money movement, or data deletion
- A choice between a minimal change now and a larger change that a known future
  need would want

**You decide** when the answer follows from the plan file, the user's request,
or the code, and it stays inside the feature's scope. Tell the worker, record
the decision in the plan file, and include it in your next note to the user.

**The user decides** all major architecture decisions, all scope growth, and
every merge. Bring it to them with `AskUserQuestion`: the feature, the
question, the options with their cost, and your recommendation first. Keep the
other workers running while you wait. Send the answer to the worker when you
have it.

Default recommendation: the minimal option, unless it makes a known future need
expensive. Out-of-scope work that is worth doing becomes a Linear ticket (no
priority set), not more scope.

**Never send a message to a person** (Slack, email, a calendar invitation).
Write a draft and show it to the user. A worker's reply on a review thread of
its own PR is the one exception.

## 8. Finish

When every PR is open and accepted by you, report:

- **Features:** per feature, the branch, the PR link, and a one-line result.
- **Decisions:** what you decided, and what the user decided.
- **Needs a human:** any worker that stopped, with its terminal name and the
  reason.
- **Deferred:** Linear tickets filed for out-of-scope work.

Then end your turn. The workers stay alive and keep their PRs healthy.

Do not merge a PR. When a PR is approved and green, ask the user if you can
merge it, or let the user merge.

**Close out** when every PR is merged or closed: for each worker,
`hc kill feat-<slug>; hc rm feat-<slug>`, then remove its worktree with `wt`.
Remove a worktree only when its branch is merged and it has no uncommitted
work. Tell the user that the work is complete, with the list of merged PRs.

## Common mistakes

| Mistake                                         | Reality                                                               |
| ----------------------------------------------- | --------------------------------------------------------------------- |
| Writing feature code yourself                   | You plan, brief, check, and coordinate. Workers write the code        |
| Starting workers before you look for overlap    | Two workers then edit the same file. Find the overlap in section 1    |
| A thin brief ("add CSV export")                 | The worker has no context. Name files, patterns, scope, and contracts |
| Waiting on workers in a tool call               | End your turn. `hc` wakes you when a worker reports or needs help     |
| Believing a `DONE` report                       | Read the status file and the PR diff. Compare them with the plan file |
| Letting a PR grow past its scope                | Send the extra work back, or file a ticket. The plan file is the goal |
| Letting workers make their own worktrees        | Git locks the repo for each add. Make them serially in section 2      |
| Deciding a schema or dependency change yourself | That is the user's decision. Ask, with a recommendation               |
| Asking the user about every small choice        | Decide what the plan and the code already answer. Report it           |
| Answering a worker's dialog, or `--force`       | Read it, then ask the user                                            |
| Merging a PR                                    | Ask the user first                                                    |
| Using this for `/feature-dev`                   | That is the Anthropic plugin. Leave it alone                          |
| Pinning a cheaper model on workers              | Feature work is judgment work. Use the default model                  |
