# ui-smells

Find and remove the details that make a UI look AI-generated. The skill gives one test for every visual detail and line of copy: if it does not show state, show what is most important, or help the user act, remove it.

## Install

```
npx skills add venables/skills --skill ui-smells
```

## How to use it

Ask in plain English:

- "this looks like AI, clean it up"
- "check this screen for UI smells"
- "de-slop this dashboard"

It also applies when an agent builds or restyles a screen.

## What it does

- **Finds context leakage:** text from the prompt, the brief, or the code that reached the user.
- **Removes false status:** badges that never change, dots that pulse for no reason, and invented numbers.
- **Removes default styling:** indigo accents, gradient blobs, and cards inside cards.
- **Fixes copy on controls:** hints that repeat the button, disabled buttons labeled with an instruction, and slogans.

## Gotchas

- **It does not choose a visual direction.** Use it with a design skill such as `frontend-design`.
- **The brief wins.** A smell that the user asked for is a requirement.
- **It is for UI only.** It does not check blog posts, emails, or tickets.

## Credit

Based on [LLM UI Smells](https://gist.github.com/birep/bb865b2799d3f86d55fde62d7911afbb) by [birep](https://github.com/birep).
