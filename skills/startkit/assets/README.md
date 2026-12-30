# PROJECT_NAME

A strict, fast, minimal TypeScript starter.

## What's included

| Tool                       | Purpose                                                          |
| -------------------------- | ---------------------------------------------------------------- |
| [Bun](https://bun.com)     | Runtime, package manager, linter, type checker, formatter, tests |
| TypeScript                 | Ultra-strict mode                                                |

No ESLint. No Prettier. No vitest. Bun does it all.

## Getting started

```bash
bun install
bun dev
```

## Commands

```bash
bun dev            # Run the app (watch mode)
bun test           # Run tests once
bun test --watch   # Run tests in watch mode
bun verify         # lint + check + format:check + test (CI runs this)
bun fix            # Auto-fix lint then format
bun lint           # Lint (type-aware)
bun check          # Type check
bun format         # Format
```

## Conventions

- Ultra-strict TypeScript -- no `any`, no `as` casts
- All filenames kebab-case, even React components
- No semicolons, double quotes, imports auto-sorted
- Tests colocated as `*.test.ts`, run with `bun test`
