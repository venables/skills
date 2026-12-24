---
name: startkit
description: >
  Scaffold a new strict-TypeScript project from the startkit standard:
  Bun for everything (runtime, install, lint, type check, format, test),
  ultra-strict tsconfig, kebab-case filenames, and a GitHub Actions check on PRs
  and main.
  Use whenever the user wants to start a new TypeScript project, app, package,
  library, or service from scratch, or says things like "make a starter app",
  "start a new typescript app", "new startkit app", "scaffold a typescript
  project", "make me a starter", "spin up a fresh TS repo", "start a new project
  with my standards", "bootstrap a node/typescript app", or "create a strict
  typescript starter". Trigger on any request to create/scaffold/bootstrap/spin
  up a new TS, Bun, or Node project, even when the word "startkit" is not used. This is
  the baseline; monorepo, CLI, and tanstack-start variants layer on top (see
  references/).
---

# startkit

Scaffold a new TypeScript project matching the baseline standard. The bundled
`assets/` are the source of truth for every config file. This skill copies them,
resolves the Bun version at scaffold time, installs, and verifies.

## When to reach for a variant

This SKILL builds the **base** single-package app. For a different shape, read
the matching reference AFTER the base steps and apply its deltas:

- Monorepo (Bun workspaces, apps/ + packages/) -> `references/monorepo.md`
- CLI (bin entry, arg parsing, build) -> `references/cli.md`
- TanStack Start web app (+ optional auth) -> `references/web.md`

If the user did not ask for a variant, build the base and stop.

## Steps

### 1. Get the target directory and project name

Ask for a project name/path if not given. Create the directory. The
`PROJECT_NAME` placeholder in `package.json` and `README.md` should become the
scoped or plain package name the user wants (default: the directory name).

### 2. Copy the bundled template

Copy every file from this skill's `assets/` into the project, renaming the
`dot-` prefixed files and the `github/` directory. Given `$SKILL` = this skill's
directory and `$DIR` = the target project:

```bash
mkdir -p "$DIR/src" "$DIR/.github/workflows"
cp "$SKILL/assets/tsconfig.json"        "$DIR/tsconfig.json"
cp "$SKILL/assets/bunfig.toml"          "$DIR/bunfig.toml"
cp "$SKILL/assets/package.json"         "$DIR/package.json"
cp "$SKILL/assets/AGENTS.md"            "$DIR/AGENTS.md"
cp "$SKILL/assets/CLAUDE.md"            "$DIR/CLAUDE.md"
cp "$SKILL/assets/README.md"           "$DIR/README.md"
cp "$SKILL/assets/dot-gitignore"        "$DIR/.gitignore"
cp "$SKILL/assets/src/index.ts"         "$DIR/src/index.ts"
cp "$SKILL/assets/src/index.test.ts"    "$DIR/src/index.test.ts"
cp "$SKILL/assets/github/workflows/check.yml" "$DIR/.github/workflows/check.yml"
```

### 3. Resolve the Bun version (do NOT hardcode a stale one)

Bun must be 1.5.0 or later: that is the version this skill is verified with, and
older versions can lack the built-in `bun lint`, `bun check`, and `bun fmt`. If
`bun -v` is older, tell the user to run `bun upgrade`, then continue.

Fill the placeholders:

- `PROJECT_NAME` -> the package name (`package.json` and `README.md`).
- `BUN_VERSION` -> the active version from `bun -v` (`package.json`, three
  places: `packageManager` and both `devEngines` entries). Pin the active
  version, not the newest published one, so local and CI runs agree.

### 4. Install dependencies

`bunfig.toml` sets `exact = true`, so installs pin exact versions. Run from
`$DIR`:

```bash
bun add -d @types/bun
```

This is the only dev dependency. Do not add `typescript`, ESLint, Prettier,
oxlint, oxfmt, or vitest: Bun has these tools built in.

Note: `minimumReleaseAge = 86400` blocks package versions published in the last
24h. If an install fails on that, tell the user rather than lowering the setting.

### 5. Initialize git and verify

```bash
cd "$DIR"
git init -q
bun fix      # apply lint fixes + format the copied files
bun verify   # lint + type check + format check + test, must pass
```

Run `bun fix` before `bun verify`: the bundled assets are not pre-formatted, so
`fix` normalizes them and then `verify` passes cleanly. Make an initial commit if
the user wants one.

## The standard (what these files encode)

- **Bun** is the single tool: runtime, package manager, linter, type checker,
  formatter, and test runner. The version is pinned in `package.json` via
  `packageManager` + `devEngines`.
- **One config file**: `bunfig.toml` holds the install, lint, and format
  settings. `tsconfig.json` holds the compiler options.
- **Ultra-strict TypeScript**: `strict` plus `noUncheckedIndexedAccess`,
  `exactOptionalPropertyTypes`, `noImplicitReturns`, `noUnusedLocals/Parameters`,
  `noPropertyAccessFromIndexSignature`, and more (see `assets/tsconfig.json`).
- **Tests** import from `bun:test`, colocated as `*.test.ts`.
- **kebab-case** filenames everywhere, including React components.
- **CI**: `.github/workflows/check.yml` runs `bun verify` on PRs to `main` and
  pushes to `main`.

Commands:

| Command       | Source   | What it does                             |
| ------------- | -------- | ---------------------------------------- |
| `bun install` | built in | Install dependencies                     |
| `bun lint`    | built in | Lint, with type-aware rules              |
| `bun check`   | built in | Type check only                          |
| `bun test`    | built in | Run tests once (`--watch` to watch)      |
| `bun format`  | script   | Runs `bun fmt`, the built-in formatter   |
| `bun fix`     | script   | Lint fixes, then format                  |
| `bun verify`  | script   | lint + check + format check + test       |
| `bun dev`     | script   | Run `src/index.ts` in watch mode         |

Do not add `lint` or `check` scripts to `package.json`. A script with one of
those names replaces the built-in command.

## Maintaining this skill

Edit the real files in `assets/` to change the standard — they are copied
verbatim (only the placeholders are resolved at scaffold time). Keep the placeholder
tokens (`PROJECT_NAME`, `BUN_VERSION`) intact.
