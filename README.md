<img width="2912" height="1464" alt="Gemini_Generated_Image_9pyfu69pyfu69pyf" src="https://github.com/user-attachments/assets/529aa43e-ff10-4c37-98d3-fa83f8d7ac42" />


# <picture><source media="(prefers-color-scheme: light)" srcset="site/src/assets/logo-light.svg" /><img src="site/src/assets/logo.svg" width="36" height="36" align="absbottom" alt="agent-qa logo" /></picture> agent-qa

[![npm](https://img.shields.io/npm/v/@rasmusjosefsson/agent-qa)](https://www.npmjs.com/package/@rasmusjosefsson/agent-qa)
[![docs](https://img.shields.io/badge/docs-site-blue)](https://rasmusjosefsson.github.io/agent-qa/)
[![CI](https://github.com/rasmusjosefsson/agent-qa/actions/workflows/ci.yml/badge.svg)](https://github.com/rasmusjosefsson/agent-qa/actions/workflows/ci.yml)

Record a user scenario in a real browser. Replay it later. See exactly what
changed.

agent-qa drives the browser and handles record, replay, and diff. App-specific
concerns — authentication, session policy, setup hooks — live in plugins you
add for your target app.

**Docs site:** https://rasmusjosefsson.github.io/agent-qa/ ·
**npm:** https://www.npmjs.com/package/@rasmusjosefsson/agent-qa

[Try the interactive playground](https://rasmusjosefsson.github.io/agent-qa/#playground) in your browser without installing anything.

## Install

Node.js 24 or newer. The bundled `agent-browser` package sets `engines.node` to `>=24`.

```bash
npm i -g @rasmusjosefsson/agent-qa
agent-qa browser install
agent-qa doctor
```

On Linux, if a browser command fails with a missing shared library, run `agent-qa browser install --with-deps`.

You will need at least one plugin for auth (e.g. `agent-qa-plugin-<vendor>`)
unless your target app needs no authentication. See
[`docs/plugins.md`](docs/plugins.md).

## Use with AI coding assistants

Install the discovery stub so your agent knows about agent-qa:

```bash
npx skills add rasmusjosefsson/agent-qa --skill agent-qa -y
```

This works with Claude Code, Codex, Cursor, Gemini CLI, GitHub Copilot,
Goose, OpenCode, Windsurf, and Pi. It adds a thin `SKILL.md` stub at
`.claude/skills/agent-qa/SKILL.md` (or the equivalent location for your
tool). The stub is intentionally minimal — it points the agent at
`agent-qa skills get core` to load the actual workflow content at runtime,
so instructions always match the installed CLI version instead of going
stale between releases.

Available skills (served by the CLI, embedded in the binary):

- **core** — record/replay + live-page inspection
- **byo** — bring-your-own-browser bridge
- **profiles** — profile bootstrap / status

```bash
agent-qa skills list
agent-qa skills get core           # required before recording
agent-qa skills get core --full    # + references + templates
```

### Adding vendor-specific behavior

Drop an `agent-qa.toml` in your repo to register plugins:

```toml
[plugins]
auth = "./plugins/acme-auth/agent-qa-plugin-acme-auth"
```

Then `agent-qa plugins doctor` to verify. See
[`docs/plugins.md`](docs/plugins.md).

## End-to-end record → replay → compare

```bash
# 1. Begin a recording
agent-qa start "open the homepage and check the URL"

# 2. Drive the page
agent-qa record-step do '{"intent":"land","verb":"goto",
  "value":{"from":"literal","literal":"https://example.com/"}}'
agent-qa record-step check '{"intent":"url is set",
  "claim":{"subject":{"url":true},"predicate":"contains","value":"example.com"}}'

# 3. Inspect the buffer + flush to scenario.json
agent-qa verify
agent-qa flush

# 4. Replay later (same scenario, fresh `_unique` token each run)
agent-qa replay <sid>

# 5. Diff two replay runs
agent-qa list <sid>
agent-qa compare <sid>

# 6. After inspecting a failed run, record a string correction and re-execute
agent-qa heal-respond <sid> --run <failed-run-id> --step s1 --value qa-other@example.com
agent-qa replay <sid> --heal-from-run <failed-run-id>
```

## Golden screenshots

`{"shot":"<stepId>"}` claims pixel-diff a run's screenshot against a checked-in
`baselines/<stepId>.png`; misses write a red delta map under `shots-diff/`.

```bash
agent-qa flush --auto-shots        # one shot claim per do-step
agent-qa replay <sid>              # captures screenshots
agent-qa shot-accept <sid>         # mint baselines
agent-qa replay <sid>              # now guarded
agent-qa replay <sid> --update-baselines   # re-mint on intentional change
```

Element-clipped diffs (`clip` locator), one-click re-mint in the workbench, and
the `ui-goldens` PR workflow: see [`docs/visual-testing.md`](docs/visual-testing.md).

## Verbs

The full verb set ships, plus a few inspection verbs.

| Group | Verbs |
| --- | --- |
| Recording | `start`, `record-step`, `fill-unique`, `smart-click`, `truncate`, `flush`, `verify` |
| Replay | `replay` (`--profile`/`--session`/`--param`/`--heal-from-run`/`--dry-run`/`--no-sidecars`/`--runs`/`--quiet`/`--tag`/`--output-audit`/`--from`/`--until`), `list` (`--json`/`--filter`/`--limit`), `compare` (alias `diff`), `audit` (`show`/`list`/`stats`/`stats-all`/`diff`/`summary`/`exit-code`/`field`/`count`/`duration`) |
| Heal | `heal-respond`, `heal-promote`, `heal-apply`, `heal-list` (`--mode`/`--applied`/`--unapplied`) |
| Profiles | `profile-add`, `profile-status`, `profile-bootstrap`, `profile-list` |
| Diagnostics | `doctor`, `info`, `config show`, `byo-doctor`, `perf-snapshot` |
| Operational | `version` (`--json`), `skills` (`list`/`get`/`path`, `--json`), `plugins` (`list`/`doctor`/`path`, `--json`), `scenario` (`validate`/`validate-all`/`summary`/`inputs`/`new`/`diff`/`hash`/`id`/`intent`/`step-ids`/`field`/`ls`/`latest`/`count`/`rename`/`copy`/`delete`/`prune-replays`/`prune-all`/`coverage`/`lint`/`lint-all`/`check`/`check-all`) |

The `do` verb dispatcher implements every scenario verb except
`upload`, which is blocked on agent-browser exposing a file-staging
primitive. Control-flow (`group`, `loop`, `useTemplate`) and the
`callGql` http verb are wired through the runner's flatten/dispatch
layer. Run any verb with `--help` for full flags.

## Architecture

```mermaid
flowchart TB
    Agent["Coding / QA agent (or human)"]
    CLI["agent-qa CLI<br/>(Rust binary, single crate)"]
    Plugin["Plugin<br/>(any-language subprocess<br/>over JSON+stdio)"]
    AB["agent-browser<br/>(Rust binary, CDP driver)"]
    Browser["Chromium tab"]
    App["Target web app"]
    Disk[("Scenario artefacts<br/>(audit.json, sidecars, screenshots, …)")]

    Agent --> CLI
    CLI -- "auth / session policy / hooks" --> Plugin
    CLI -- "spawn for every gesture" --> AB
    AB --> Browser
    Browser --> App
    CLI --> Disk
    AB --> Disk
```

```mermaid
flowchart LR
    Start["agent-qa start<br/>'&lt;intent&gt;'"] --> Drive["drive the page<br/>via agent-browser"]
    Drive --> Step["record-step / smart-click / fill-unique"]
    Step --> Flush["agent-qa flush"]
    Flush --> Scenario[("scenario.json")]
    Scenario --> Replay["agent-qa replay"]
    Replay --> Audit["&lt;sid&gt;/replays/&lt;runId&gt;/<br/>audit.json + sidecars"]
    Audit --> Compare["agent-qa compare<br/>snapshot + pixel diffs"]
```

See [`docs/architecture.md`](docs/architecture.md), the
plugin contract in [`docs/plugins.md`](docs/plugins.md), the
config surface in [`docs/configuration.md`](docs/configuration.md),
the full verb reference in [`docs/verbs.md`](docs/verbs.md), and the
lint rule catalogue in [`docs/lint-rules.md`](docs/lint-rules.md).

## Plugin protocol

Plugins are subprocesses that speak JSON over stdio. agent-qa invokes
the plugin binary as `<plugin> <kind> [<op>]`, writes a JSON request
on stdin, reads a JSON response on stdout. Discovery looks at the
`--plugin <path>` CLI flag, then `agent-qa.toml`, then
`AGENT_QA_PLUGINS` env var, then `$PATH` (any binary named
`agent-qa-plugin-*`). The reference plugin is 10 lines of POSIX shell:
[`examples/plugins/noop-auth/agent-qa-plugin-noop-auth`](examples/plugins/noop-auth/agent-qa-plugin-noop-auth).

## Development

```bash
cd cli
cargo build
cargo test       # 911 tests, zero warnings
```

The workbench UI is a generated bundle — a fresh checkout needs one build
before `agent-qa web` has a frontend (publishing/`npm pack` rebuilds it
automatically via `prepack`):

```bash
cd npm/agent-qa && npm run build:web   # web ci + vite build → lib/public/
```

Single Rust crate in `cli/`. Cross-compile + npm packaging in
[`docs/releasing.md`](docs/releasing.md).

## Repo layout

| Path | What |
| --- | --- |
| `cli/` | Rust crate — produces the `agent-qa` binary |
| `cli/src/` | One module per verb plus shared infrastructure |
| `extension/` | Chrome MV3 recorder — one-button capture → `agent-qa ingest` |
| `npm/agent-qa/` | Umbrella npm package (Node launcher + shim) |
| `schema/` | `scenario-schema.json` — the contract |
| `skill-data/` | Embedded agent runbooks (markdown), served by `agent-qa skills get` |
| `skills/` | Pi/Claude-Code discovery stubs (installed via `npx skills add`) |
| `test-fixtures/` | CI browser fixture + scenario corpus layout (corpus is empty) |
| `docs/` | Architecture, plan, plugin author guide |
| `site/` | Marketing + docs site (Astro Starlight); pages sync from `docs/`. `cd site && npm i && npm run dev` |
| `examples/plugins/` | Reference plugins |
