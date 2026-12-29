# AGENTS.md

## Commands

```bash
bun install        # Install dependencies
bun dev            # Run the app in watch mode
bun test           # Run tests once
bun test --watch   # Run tests in watch mode

bun verify         # lint + check + format:check + test (what CI runs)
bun fix            # Auto-fix lint then format
bun lint           # Lint, with type-aware rules
bun check          # Type check
bun format         # Format
```

`bun lint`, `bun check`, and `bun test` are built into Bun. Do not add `lint` or
`check` scripts to `package.json`: they replace the built-in commands.

Lint, format, and install settings are in `bunfig.toml`.

## Coding Rules

- Use `bun` for everything. Never `npm`, `pnpm`, or `yarn`. Do not add ESLint,
  Prettier, or vitest.
- ALL filenames are kebab-case, including React components
  (`user-card.tsx`, not `UserCard.tsx`).
- ALWAYS strict TypeScript. NEVER use `any`.
- AVOID inline casting with `as`; validate with `valibot` or `zod` instead.
- ALWAYS create new objects/arrays; never mutate. Immutability matters.
- Use `bun:test` for tests, colocated with source as `*.test.ts`.
- PREFER many small, focused files over few large ones; organize by
  feature/domain, not by type.
- PREFER thin input layers (route handlers, CLI commands) that validate and
  delegate to services.
- AVOID unnecessary try/catch.
- AVOID mocking in tests where a real implementation is cheap.
- Use clear names over inline comments; block comments for multi-line notes.

## UI & styling

- For ANY CSS/styling, use the latest **Tailwind CSS** (v4, global CSS file
  format) by default. Do not reach for CSS Modules, styled-components, or plain
  stylesheets unless there is a specific reason.
- For UI components, use **shadcn/ui** whenever possible instead of hand-rolling
  or pulling in another component library.
- When using shadcn/ui, use **Base UI** (`@base-ui/react`) as the primitive
  layer, NOT Radix. Install shadcn components in their Base UI variant.

## Before marking work complete

- [ ] `bun verify` passes
- [ ] Files are focused, functions small, no deep nesting
- [ ] No `console.log`, hardcoded values, or secrets
- [ ] No mutation (immutable patterns used)
