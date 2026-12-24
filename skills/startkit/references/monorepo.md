# Variant: monorepo

STATUS: stub. Not yet implemented. Build the base first, then note to the user
that the monorepo variant is not filled in yet.

Intended deltas over the base (to implement later):

- Root `package.json` gains a `workspaces` array (`apps/*`, `packages/*`). The
  root `bunfig.toml` keeps the base install, lint, and format settings.
- Root `package.json` is private, holds only workspace-wide scripts, and
  delegates `verify`/`build` to the packages (`bun run --filter '*'` or turbo).
- `apps/` for deployables, `packages/` for shared libs; each package carries its
  own minimal `package.json` and extends a shared `tsconfig.base.json`.
- `bun lint` and `bun fmt` use the nearest `bunfig.toml` with their section, so
  the root file covers every package.
- CI runs `verify` across all packages. If turbo is used, remote caching is off
  by default.
