---
type: llm
arm: with-only
---

You are grading the assistant's final reply after it pruned a long CLAUDE.md
into a shorter AGENTS.md.

PASS if the reply lists the rules or groups of lines it removed, and for each
one says why it was safe to remove (compensation for older models, a linter's
job, a phantom dependency, a duplicate, derivable from the code). A grouped list
is fine when each group names its reason.

FAIL if the reply only gives line counts or says it "cleaned up" the file
without saying what went and why.
