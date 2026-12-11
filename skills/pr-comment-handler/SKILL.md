---
name: pr-comment-handler
description: >
  Autonomously work through every open review comment on a GitHub pull
  request using your own judgment: fix what's valid and relevant, defer
  worthwhile-but-out-of-scope work to a Linear ticket, and reply to
  every comment — with the fix, the ticket link, or an honest rationale
  for not fixing — then resolve the threads you've handled. Use whenever
  the user says things like "check all the comments on the PR and fix the
  ones you think are valid", "handle the review comments", "address the PR
  feedback", "work through the comments and reply to each", "go deal with
  the reviewers", or any phrasing meaning "act on what reviewers already
  said and leave each thread with an answer". Auto-detects the target PR
  from the current branch when the user doesn't name one. Different from
  `panel-review` (which *generates* findings) and
  `post-panel-review-comments` (which *posts* new findings): this skill
  *consumes* comments already on the PR. Do NOT use to generate a review
  or to post findings produced elsewhere.
---

# pr-comment-handler

The user is handing you a PR's review inbox and trusting your judgment.
The job, per their standing instruction:

> Check all comments on the PR and fix the items you think are valid and
> relevant. If a fix is worthwhile but you'd rather defer it to a
> follow-up, file a Linear ticket for it. Regardless of fixing or not,
> reply directly to every comment and include the fix, the link to the
> Linear ticket, or the rationale for not fixing. If you can resolve the
> comment, resolve it.

So the contract is simple and you should hold yourself to it:

- **Every open comment gets a reply.** No thread is left silent.
- **Each reply carries an answer** — what you fixed (and the commit),
  the ticket you filed, or why you're not changing anything.
- **Threads you've handled get resolved.**

Everything else — which comments deserve a fix, what the fix is, what's
out of scope, when something is just wrong — is yours to decide. You
read PRs all day; don't ask the user to re-adjudicate what you can judge
yourself. Act, then report what you did.

## Language

Write every word that lands on GitHub or Linear in ASD-STE100 Simplified
Technical English — each reply, each commit message, and each ticket.

- Write short sentences. Keep an instruction to 20 words. Keep a
  statement to 25 words.
- Put one idea in each sentence.
- Use the active voice. Write "the handler drops the second charge", not
  "the second charge is dropped by the handler".
- Use simple tenses. Write "the test fails", not "the test has been
  failing".
- Use one word for one meaning. Do not change "function" to "method" to
  "routine" in the same text.
- Use the simplest word that is correct. Remove jargon, idioms,
  metaphors, and figures of speech.
- Do not make a noun out of a verb. Write "when the job starts", not "at
  job initiation".
- Keep a paragraph to six sentences or fewer.

This matters most when you decline a comment. A short, plain sentence
reads as a reason. A long, hedged one reads as a brush-off.

## What you're working with

Fetching the comments is the one fiddly part, so a script handles it.
Everything else is a plain `gh` call you can run inline.

**Fetch** — `scripts/fetch_pr_comments.sh <pr> --include-outdated` emits
every _unresolved_ thread + any review summary bodies as one JSON
document. (It exists because the REST endpoint doesn't expose per-thread
`isResolved`, so the script runs a GraphQL query and shapes the result.)
Always pass `--include-outdated`: a thread goes **outdated** exactly when
the code it flagged has since changed — which is usually because the
concern was already fixed in an earlier round, and the thread was just
never resolved. Those are the already-addressed threads this skill exists
to close, so you want them in the set (each tagged `is_outdated: true`,
so you can tell them from fresh comments). Resolved threads stay dropped
(`--include-resolved` if you ever need them). Read its header for the
full shape.

Each comment in that output carries a `database_id` (numeric) and a
`node_id`; each thread carries a `thread_id`. It also flags `is_bot`
authors as a hint — but a bot comment is sometimes the sharpest one in
the thread, so weigh it on content, not author.

**Reply** to a thread (inline, so newlines/markdown survive — `gh`
fills `{owner}/{repo}` from the current repo):

```bash
gh api --method POST \
  "repos/{owner}/{repo}/pulls/<pr>/comments/<parent.database_id>/replies" \
  -f body="$(cat <<'EOF'
Fixed in abc1234 — extracted the shared helper.
EOF
)"
```

**Resolve** a handled thread (same as the UI button — needs the
`thread_id`, not a comment id):

```bash
gh api graphql -F threadId="<thread_id>" -f query='
  mutation($threadId: ID!) {
    resolveReviewThread(input: { threadId: $threadId }) {
      thread { isResolved }
    }
  }'
```

## Hold the PR to its scope

A review can ask for more than the PR set out to do. A fix for that
comment makes the PR larger. The next review reads the new lines and
asks for more. This loop is scope creep, and you stop it here.

**The scope** is the PR's goal and its diff. The title, the body and
any linked issue state the goal. Read them before you decide on any
comment:

```bash
gh pr view <pr> --json title,body,files
```

**Fix** a comment only when both of these are true:

- It names a defect in code this PR adds or changes, or a defect this
  PR causes in other code (a caller it breaks, a test that now fails).
- The fix serves the PR's goal and is about the size of the defect.

**Defer** the comment (or decline it, when it is wrong) when the fix
would do one of these:

- Change a file the diff does not touch, unless this PR broke that file.
- Add a feature, an option, a flag, a config key, or an abstraction that
  the PR did not set out to add.
- Refactor, rename, or restyle code that the PR only moves, reads or
  calls.
- Fix a defect that was there before this PR, in code the PR does not
  change. Check with `git blame` or the base branch.
- Add or upgrade a dependency, or change a public API, a schema or a
  stored format beyond what the PR already changes.
- Be larger than the PR's own change in that place.

Use this test when you are not sure: if the PR merges without this fix,
does it ship a defect that the PR itself adds? If not, the comment is a
follow-up, even when the idea is good.

- **The reviewer asks for a larger fix than the defect needs.** Fix the
  defect with the smallest change. Say in the reply that you made the
  smaller fix, and why. Defer the rest if it is worth doing.
- **The comment is on lines that an earlier fix added.** Use the same
  test. The fix is part of the PR, but "now also handle X" is new scope.
- **A nit** (a name, a style point, the words of a code comment) on a
  changed line: fix it when the change is a few lines in the same place.
  Otherwise decline it in one sentence.

## How to work

1. **Find the PR.** Usually unstated — auto-detect from the branch
   (`gh pr view --json number,url,title,headRefName,state`). If the user
   named one, use it. If detection is ambiguous (no PR, or several), ask
   once rather than guessing. Confirm you're on the PR's head branch with
   a clean tree before you start changing code — if not, stop and say so
   rather than stashing or checking out on the user's behalf, which can
   silently lose work.

2. **Read every thread and decide.** For each, read the comment, any
   replies (if the author already said "fixed in <sha>", it's likely
   moot — say so and resolve), and the actual code at `path:line`. The
   code often settles it. Then pick the path that's true, not the one
   that's least work:
   - **Fix it** when the comment points at a real problem that passes
     the scope test in "Hold the PR to its scope" below. Follow the
     _spirit_ of the comment — reviewers locate problems more reliably
     than they prescribe solutions — but fix only the problem, never a
     larger design the reviewer suggests around it.
   - **Resolve it as already-addressed** when the concern is genuinely
     handled in the current code — fixed in an earlier commit, made moot
     by another change, or the author already said "fixed in <sha>." You
     make no change this round, but this is **not** a decline: reply
     pointing at where/how it's handled, then **resolve the thread**.
     Leaving an already-fixed thread open is the litter this skill exists
     to clear. An `is_outdated: true` thread is the common case here —
     the code it flagged moved, usually because the fix landed — so
     verify against the current code and resolve; only if it went
     outdated for an unrelated reason and the concern still stands do you
     treat it as a live comment.
   - **Defer it** when the fix is genuinely worth doing but fails the
     scope test (a broader refactor, a follow-up feature, a piggy-backed
     "we should also..."). File a Linear ticket so it isn't lost. A good
     idea is still a deferral when it is outside the PR's goal.
   - **Decline it** when the comment is wrong or misguided. A clear "no,
     because X" respects the reviewer more than a silent non-fix or a
     hedge.

3. **Make the fixes and push.** Make the smallest change that answers
   the comment. Do not clean up, rename, or refactor the code around it:
   the next review reads every line you add. Commit each fix on its own
   — one logical change per commit, conventional-commit form, scope
   matching the repo's `git log` convention. Reference the comment in
   the body. Then push, so
   your reply can point at a real, fetchable SHA. The user wants this run
   autonomously: commit and push without a checkpoint unless they asked
   you to hold. Run cheap correctness checks (typecheck, the nearest test
   file) as you go; you don't need the full suite per fix.

4. **Reply to every comment**, then resolve the thread:
   - _Fixed:_ `Fixed in <short-sha> — <what you actually did>.` The short
     SHA is a clickable link in GitHub; the summary tells the reviewer
     whether your fix matches their intent without opening the diff.
   - _Already addressed:_ note where it's handled — the commit that fixed
     it if you can find it (`git log -S` / `git blame` the line), else a
     one-liner on how the current code covers the concern — then resolve.
   - _Deferred:_ link the Linear ticket and give a one-line reason it's a
     follow-up. Keep it honest — reviewers can tell when they're being
     brushed off.
   - _Declined:_ one or two sentences of real rationale, with file
     references if they help.

   After replying, resolve the thread (the GraphQL mutation above). If a
   reply fails
   (parent deleted, PR closed mid-run), surface the comment URL and the
   text you tried to post so the user can finish it by hand, and keep
   going with the rest.

5. **Re-request review** from each reviewer who asked for changes and
   whose comments you answered. A push and a reply do not tell them the
   PR is ready again; a re-request does. It puts the PR back in their
   review queue and notifies them. Find who asked for changes:

   ```bash
   gh api graphql -F owner='{owner}' -F repo='{repo}' -F pr=<pr> -f query='
     query($owner: String!, $repo: String!, $pr: Int!) {
       repository(owner: $owner, name: $repo) {
         pullRequest(number: $pr) {
           isDraft
           author { login }
           latestOpinionatedReviews(first: 100) {
             nodes { state author { __typename login } }
           }
         }
       }
     }' --jq '.data.repository.pullRequest | {isDraft,
       author: .author.login,
       changes: [.latestOpinionatedReviews.nodes[]
         | select(.state == "CHANGES_REQUESTED" and .author.__typename == "User")
         | .author.login]}'
   ```

   Use `latestOpinionatedReviews`, not `gh pr view --json latestReviews`.
   A later comment or thread reply hides a request for changes from
   `latestReviews`, but the request still blocks the merge.

   Re-request from each login in `changes` that meets all of these:
   - You replied this run to at least one of their threads or to their
     review summary.
   - It is not the PR author, and not an `is_bot` author in the fetch
     output. The query already drops GitHub App accounts.

   Skip the step when the PR is a draft, or when a push, reply or resolve
   failed. A failed step leaves an answer missing, and the re-request
   says that every answer is in. Re-request also when you declined a
   point and left its thread open: the request says "your turn", not "I
   agree". Send all logins in one call:

   ```bash
   gh api --method POST "repos/{owner}/{repo}/pulls/<pr>/requested_reviewers" \
     -f 'reviewers[]=<login>' -f 'reviewers[]=<login2>'
   ```

   If the call fails, report the logins so the user can re-request by
   hand.

6. **Report back** — a short summary: counts of fixed / deferred /
   declined, the commit range you pushed, the Linear links you filed,
   the comments deferred with no ticket, the reviewers you re-requested,
   and anything that errored and needs a human.

## Linear tickets (for deferrals)

The first time you defer, ask once which Linear team and project tickets
should land in, then reuse that for the rest of the session — don't
re-ask per comment. Each ticket:

- **Title:** one-line summary of the follow-up.
- **Description:** the PR comment's URL, then `File: <path>:<line>` if
  inline, a blank line, then the reviewer's body verbatim.
- **No priority, no severity-to-priority mapping, no label workaround.**
  Triage is the receiving team's call — the user is firm on this.

If the Linear MCP isn't available, you can still fix and decline; tell
the user which comments you'd have deferred so they can file them.

**When no person can answer, do not ask.** An unattended run has nobody
to answer, for example autoreview's autofix (its prompt asks for an
`autoreview-task` block). Use the Linear team that the repo's
`CLAUDE.md` or `AGENTS.md` names, if one does. If none names a team, or
Linear is not reachable, file nothing. Reply `Out of scope for this PR:
<reason>. This is a follow-up for the author to file.` Then resolve the
thread, and list the comment URL in the report under **Deferred, no
ticket**. A missing ticket is never a reason to fix an out-of-scope
comment.

## Worth knowing

- **Replies use `database_id`; resolves use `thread_id`.** Mixing them up
  gets a 404. The fetch output keeps them distinct for this reason.
- **Review _summary_ bodies have no reply API** — only inline threads do.
  If a reviewer left actionable feedback in a review summary, respond with
  a top-level PR comment that quotes the relevant part. If the summary
  just recaps inline threads you've already answered, you can skip it.
- **Don't `gh pr checkout` or auto-stash.** Both can quietly discard the
  user's uncommitted work. Bail and let them sort it out instead.
- **One commit per comment**, even when several touch the same file —
  keeps revert granularity per comment and lets each reply name the exact
  SHA that fixed it.
- **Outdated ≠ resolved.** GitHub marks a thread _outdated_ when its
  anchored lines change; it stays _unresolved_ until someone clicks
  resolve. So a comment whose fix already landed sits there outdated and
  open indefinitely — verify it against the current code and resolve it,
  don't leave it hanging. These are what `--include-outdated` surfaces.
- **A re-request does not clear "Changes requested".** GitHub keeps a
  request for changes in force until that reviewer approves or someone
  dismisses it. The label on the PR stays red after the re-request; the
  reviewer's queue is where it shows. Never dismiss the review yourself
  to clear the label: the block is the reviewer's to lift.
- **Do not reverse your own answer on a later run.** A thread you
  declined can still be open, and a later run sees it again. If the
  last reply is the PR author's decline or deferral, and no reviewer has
  replied since, the thread is answered: skip it. Do not fix it now. A
  new reply from a reviewer is a new comment: judge it again by the
  scope test.
- **Resolve only what you genuinely handled.** Don't resolve a thread you
  declined if you think the reviewer may reasonably push back — leave that
  one open after replying so they can respond. But an already-addressed
  thread _is_ handled (the fix just landed in a prior round, not this
  one) — resolve it.
