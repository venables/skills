---
name: ui-smells
description:
  Find and remove the details that make a UI look AI-generated, such as
  build or prompt details in user-facing copy, status badges that never change,
  default purple gradients, nested cards, and hints that repeat their button. Use
  when building, restyling, or reviewing a screen, component, landing page, or
  dashboard, or when the user says "this looks like AI", "remove the slop",
  "de-slop this UI", "clean up this screen", or "why does this look generic".
  Use it with a visual design skill, which sets the direction. Do not use for
  prose such as blog posts, emails, or tickets.
---

# UI smells

Remove each detail that does not help the person who uses the screen. This skill
lists what to remove. It does not choose a visual direction.

- For palette, type, and layout, use the `frontend-design` skill when it is
  installed. It also covers eyebrow labels, numbered markers, the cream and
  serif look, identical card grids, and scattered motion.
- The brief wins. If the user asks for a purple gradient, build it.

## The test

For each badge, border, gradient, animation, icon, and line of copy, ask what it
does for the user:

- It shows a state or a change of state.
- It shows what is most important.
- It helps the user decide or act.

If it does none of these, remove it. "The screen looked too plain" is not a
reason. Fix a plain screen with type size, spacing, and order.

## Context leakage

Text from the prompt, the brief, or the code reaches the user. Check this first,
because each string looks correct to the person who wrote the prompt.

| Leak                        | Example                               | Fix                                                |
| --------------------------- | ------------------------------------- | -------------------------------------------------- |
| The tech stack              | "Runs on WebAssembly in your browser" | Delete it                                          |
| The brief                   | "One team. One app." as a header      | Name the screen: "Schedule"                        |
| An instruction to the agent | "Uses real data, no mocks"            | Delete it, also from test names and code comments  |
| A field or enum name        | `Save as relation: known`             | Use the user's word: "Save to contacts"            |
| The state of the system     | "Job queued, not processed"           | Say what the user gets: "Ready in about 2 minutes" |

Keep a technical fact when the user needs it to decide. "Files stay on your
device" is useful beside an upload field for tax documents. It is noise in the
header of an internal tool.

Do not invent a fact to replace a leak. If the app does not know the wait time,
do not show one.

## Badges and status

- Show a badge only for a state that is not normal, or that the user must act
  on: `Disconnected`, `Payment failed`, `3 items syncing`.
- Remove badges that never change: `Active` on the profile of the signed-in
  user, `Live` on a static page, `Verified` beside your own logo.
- Animate a badge only while work is in progress. Stop when the work stops.
- Never show invented numbers, uptime, or activity as if they were real.

## Color

- Do not use indigo or violet (`#6366f1`, `#8b5cf6`) because no color was given.
  Take the accent from the brand or the subject. If there is no source, use
  neutrals and one accent, and tell the user which one you chose.
- Remove blurred gradient blobs, glows, and glass blur behind content.
- Use a solid color where a gradient carries no meaning.

## Containers

- Do not put a card inside a card. Separate the inner content with space, a
  heading, or one rule.
- Remove colored tabs and notches on card edges, unless the color is a category
  that the user can read elsewhere on the screen.

## Copy on controls

- Delete a hint that repeats its button. If the button is not clear alone,
  rename the button.
- Label a button with its action, also when it is disabled: "Import", not
  "Select items to import". Put the missing step beside the button.
- Use one heading on a sign-in or empty screen. Delete the slogans.
- Name a page for what it holds: "Open tasks", not "Welcome back, Alex!".
- Do not use emojis as icons. Use one icon set, and only where an icon makes the
  control faster to find.

## How to run it

1. Look at the rendered screen, not only the code. Take a screenshot if you can.
2. List every user-facing string in the change, including empty, loading, error,
   and disabled states. Check each one for context leakage.
3. Apply the test to each visual detail.
4. When you build, make the fixes. When you review, report each smell with its
   `file:line` and the smallest fix, and change nothing.
5. Look at the screen again. Make sure that no state, label, or accessible name
   that the user needs is gone.

## Credit

The smells come from [LLM UI Smells](https://gist.github.com/birep/bb865b2799d3f86d55fde62d7911afbb)
by [birep](https://github.com/birep), rewritten and shortened.
