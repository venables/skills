# startkit

Scaffold a fresh, strict-TypeScript project from a single baseline standard: Bun for everything (runtime, install, lint, type check, format, test), an ultra-strict tsconfig, kebab-case filenames, and a GitHub Actions check. Bundled config files are the source of truth; the skill copies them, resolves the Bun version at scaffold time, installs, and verifies.

## Install

```
npx skills add venables/skills --skill startkit
```

Requires Bun 1.5.0 or later on PATH.

## How to use it

Ask Claude Code in plain English whenever you want to start a new TypeScript or Node project from scratch:

- "start a new typescript app"
- "make me a starter"
- "scaffold a typescript project"
- "spin up a fresh TS repo"
- "bootstrap a node/typescript app"
- "create a strict typescript starter"

## What it does

- **Copies the template:** lays down `tsconfig.json`, `bunfig.toml`, `package.json`, `.gitignore`, `src/` starter + test, agent docs, and a `.github/workflows/check.yml`.
- **Ultra-strict TypeScript:** `strict` plus `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `noImplicitReturns`, `noUnusedLocals/Parameters`, `noPropertyAccessFromIndexSignature`, and more.
- **One tool:** `bun install`, `bun lint` (type-aware), `bun check` (types), `bun format`, and `bun test`. The only dev dependency is `@types/bun`.
- **One config file:** `bunfig.toml` holds the install, lint, and format settings.
- **bun:test tests:** colocated as `*.test.ts`.
- **Pins your toolchain:** resolves the active Bun version at scaffold time into `packageManager` + `devEngines`, rather than hardcoding a stale version.
- **CI + verify:** runs `bun fix` then `bun verify` (lint + check + format check + test) locally, and installs a GitHub Actions check that runs `bun verify` on PRs and pushes to `main`.

## Gotchas

- **Base only.** This skill builds the single-package baseline app. If you did not ask for a variant, it builds the base and stops.
- **Variants are stubs.** The monorepo, CLI, and TanStack Start web variants are only sketched in `references/` (intended deltas, not implemented). The skill will build the base and tell you the variant is not filled in yet.
- **`bun check` is types only.** The full gate is `bun verify`.
- **Do not add `lint` or `check` scripts.** A script with one of those names replaces the built-in Bun command.
- **Bun version is pinned to what you run.** It pins your active `bun -v`, not the newest published version. Run `bun upgrade` first if you want the latest.
- **24h publish delay.** `minimumReleaseAge = 86400` blocks package versions published in the last 24 hours; a fresh release can make install fail until it ages in.
- **Fix before verify.** The bundled assets are not pre-formatted, so `bun fix` runs before `bun verify` to normalize them.
