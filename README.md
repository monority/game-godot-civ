# NOVA

A 3D stylized civilization / city-builder made with Godot 4.8.

You direct a colony rather than micro-managing it: place infrastructure, choose what to
produce, organize logistics, balance growth against the environment, and push the
civilization through the ages. The simulation handles routine work — staffing,
distribution, trade — so the interesting decisions stay with the player.

## Status

The game is the Godot project in `godot/` (GDScript, Compatibility renderer). Age 1 is
playable: opening, buildings, roads, deposits, campfire and heating, worker cycles,
healer, inventory and info panels, and a governor that plays the colony. Ages 2 and 3
and save/load are not ported yet.

The earlier TypeScript version in `src/` stays as the reference. It plays from day 0
through Age 3, and its deterministic simulation generates the parity fixtures that check
the Godot rules. The simulation is deterministic (fixed ticks, seeded world), so a run is
reproducible and testable. `docs/STATE.md` records the current facts and the measurement
behind every closed item.

## Tech stack

Godot 4.8 · GDScript (Compatibility renderer, OpenGL 3)

Reference version: TypeScript (strict) · Vite · Three.js · Vitest · Playwright · pnpm

## Getting started

### Godot game

Requirements: Godot 4.8.

```bash
godot --path godot
```

### Reference version

Requirements: Node.js `24.19.0` (see `.nvmrc`) and pnpm `11.21.0` (via Corepack).

```bash
corepack enable
pnpm install
pnpm dev
```

Then open the URL printed by Vite (default `http://localhost:5173`).

## Controls

Godot (Age 1):

| Input | Action |
|---|---|
| Left click | Build, select, inspect, draw a road |
| Right-drag | Orbit the camera |
| Middle-drag | Pan |
| Wheel | Zoom |
| `W` `A` `S` `D` or arrows | Move the camera |
| `C` | Reset the camera |
| `Space` | Pause / resume |
| `1`–`9` | Choose a building tool |
| `R` | Road tool |
| `P` | Toggle construction priority |
| `G` | Toggle the governor |
| `I` | Inventory panel |
| `Esc` | Cancel the tool or clear the selection |

Reference version:

| Input | Action |
|---|---|
| Left click | Build, select, inspect |
| Drag | Orbit the camera |
| Wheel | Zoom |
| Right-drag | Pan |
| `Space` | Pause / resume |
| `1` `2` `4` `8` | Simulation speed |

## Scripts

Godot:

| Command | Purpose |
|---|---|
| `pnpm test:godot` | Godot headless tests (`godot --headless --path godot --script res://tests/run.gd`) |
| `pnpm run oracle:godot` | Regenerate the TypeScript parity fixtures for the Godot tests |

Reference version:

| Command | Purpose |
|---|---|
| `pnpm dev` | Dev server with hot reload |
| `pnpm build` | Typecheck + production bundle |
| `pnpm typecheck` | `tsc --noEmit` (strict) |
| `pnpm lint` | ESLint |
| `pnpm test` | Unit + self-play tests (Vitest) |
| `pnpm test:e2e` | Browser journeys (Playwright) |
| `pnpm test:audit` | Vacuity audit: every test must assert something |
| `pnpm test:mutations:fast` | Mutation probe: does the suite catch planted defects? |
| `pnpm check` | Typecheck + lint + audit + unit + fast mutation probe |
| `pnpm verify` | Full local CI gate: check + build + browser journeys |

## Project structure

```text
godot/            Godot 4.8 game (Age 1 playable)
  content/        game data definitions
  domain/         deterministic simulation rules
  application/    use cases and queries over the game state
  render/         3D presentation
  ui/             panels, toolbar, input and bootstrap
  tests/          headless GDScript tests and parity fixtures
src/domain/       TypeScript reference rules (no React, no Three.js)
src/application/  use cases and queries over the game state
src/content/      game data definitions (buildings, techs, resources)
src/renderer/     Three.js presentation
src/app/          UI, input and bootstrap
e2e/              Playwright browser journeys (reference)
tests/            Vitest unit and self-play tests (reference)
tools/agent/      Headless play + evaluation cockpit (JSONL over the real rules)
tools/godot/      Generators for the TypeScript-to-Godot parity oracles
```

Godot tests run headless, with no addon: `pnpm test:godot`.

## Validation

Godot checks:

```bash
godot --headless --path godot --import
godot --headless --path godot --script res://tests/run.gd
pnpm run oracle:godot   # then check that godot/tests/fixtures/*.json did not change
```

No TypeScript rule or oracle changes during Godot work: the fixtures are generated from
the TypeScript rules and must stay identical.

Reference version: `pnpm verify` replays the whole CI gate locally (typecheck, lint,
vacuity audit, unit, mutation probe, build, browser journeys); `pnpm check` and
`pnpm test:e2e` run the same steps separately. CI runs the chain on every push and pull
request to `main`.

The browser journeys need Playwright's Chromium (`pnpm exec playwright install chromium`, or
`./node_modules/.bin/playwright install chromium` when `pnpm` itself is broken).
Playwright starts the dev server itself, and calls Vite through `node` rather than `pnpm`,
so a broken `pnpm` cannot block the suite. On a bare Linux container Chromium still needs
the usual shared libraries — point `LD_LIBRARY_PATH` at them if the run dies with
`error while loading shared libraries`.
