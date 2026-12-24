# Piton Beta — Parametric 3D CAD Workbench, CLI & Agent Skills

**Piton** is a local-first parametric 3D mechanical CAD workbench powered by OpenCASCADE B-rep, Manifold, SQLite WASM, and WebGL2 — built for both direct human modeling and live AI agent collaboration via MCP (`piton-mcp`) and CLI (`piton`).

This repository hosts Piton's public beta **pre-built releases** (macOS, Linux, Windows), **Agent Skills** (`skills/piton/`), and **public issue tracker**.

> **Beta note:** Piton's source repository is currently private during early beta. Public bug reports and feature requests filed in [Issues](https://github.com/berryhill/piton-beta/issues) will carry forward when Piton transitions to open source.

---

## Install

Each release bundle is completely self-contained (includes a pinned Node.js runtime, OpenCASCADE + SQLite WASM workbench, `piton` CLI, `piton-mcp` stdio server, and `skills/piton/`).

### macOS & Linux

```sh
curl -fsSL https://github.com/berryhill/piton-beta/releases/latest/download/install.sh | sh
```

Supported targets: `darwin-arm64` (Apple Silicon), `darwin-x64` (Intel Mac), `linux-x64`, `linux-arm64`.

### Windows (PowerShell)

```powershell
irm https://github.com/berryhill/piton-beta/releases/latest/download/install.ps1 | iex
```

Supported target: `win32-x64`.

> **macOS Gatekeeper / Windows SmartScreen note:** Early beta archives are SHA-256 checksum verified (`SHA256SUMS.txt`) and not yet Apple-notarized or Authenticode-signed. On macOS, if Gatekeeper blocks the first launch, run `xattr -dr com.apple.quarantine ~/.piton`.

---

## Quickstart

```sh
# Check installation, runtime, and detected agent harnesses
piton doctor

# Launch the local CAD workbench and open it in your browser
piton start --open

# Print installed version and release metadata
piton version

# Check for or install the latest release (updates CLI, workbench & skills)
piton update --check
piton update
```

Once the workbench is open in your browser, you can drive it from any terminal or MCP-compatible agent harness:

```sh
piton sessions
piton inspect
piton create-part "Mounting Bracket"
piton export-step --out bracket.step
```

---

## Agent Skills (`skills/piton/`)

The full Piton CAD agent skill pack lives publicly in [`skills/piton/`](skills/piton/SKILL.md) (and is also bundled inside every installed release at `~/.piton/current/skills/piton` on macOS/Linux):

- [`skills/piton/SKILL.md`](skills/piton/SKILL.md) — Core modeling, assembly, terrain, MEP, print-plate, and safety workflow
- [`skills/piton/references/harness-setup.md`](skills/piton/references/harness-setup.md) — MCP & skill setup for **Claude Code**, **Codex CLI**, **Antigravity (`agy`)**, **OpenCode**, **OpenClaw**, and **Hermes**
- [`skills/piton/references/features-schema.md`](skills/piton/references/features-schema.md) — Typed Part feature schemas
- [`skills/piton/references/assemblies-schema.md`](skills/piton/references/assemblies-schema.md) — Typed Assembly & mate schemas
- [`skills/piton/references/modeling-recipes.md`](skills/piton/references/modeling-recipes.md) — Multi-step Part recipes
- [`skills/piton/references/assembly-recipes.md`](skills/piton/references/assembly-recipes.md) — Parametric Assembly recipes

### Automatic skill sync

The macOS, Linux, and Windows installers automatically link/sync `skills/piton/` into `~/.agents/skills/piton` and any detected agent harness directories (`~/.claude/skills/piton`, `~/.codex/skills/piton`, `~/.config/opencode/skills/piton`, `~/.openclaw/skills/piton`) on every install and upgrade (set `PITON_SKIP_SKILL_SYNC=1` to opt out).

To link manually on macOS / Linux:

```sh
# Shared agent skills directory (Antigravity / Hermes / compatible harnesses)
mkdir -p ~/.agents/skills && ln -sfn ~/.piton/current/skills/piton ~/.agents/skills/piton

# Claude Code
mkdir -p ~/.claude/skills && ln -sfn ~/.piton/current/skills/piton ~/.claude/skills/piton

# OpenAI Codex CLI
mkdir -p ~/.codex/skills && ln -sfn ~/.piton/current/skills/piton ~/.codex/skills/piton
```

Because `~/.piton/current` updates automatically whenever you re-run the installer, symlinked skills stay in sync with your installed Piton release with zero drift.

---

## Feedback & Bug Reports

Please open an issue in [Issues](https://github.com/berryhill/piton-beta/issues/new/choose):

- **Bug reports:** Include your OS/architecture, `piton version`, and `piton doctor` output.
- **Feature requests:** Describe the CAD, assembly, export, CLI, or MCP workflow you need.

---

## Safety & Authority Boundaries

- **Local browser authority:** Authored CAD feature source (`browser-typescript/v1`) and immutable revisions live locally in your browser workspace.
- **Human-in-the-loop by default:** Every committed revision starts with `review_state = needs_human_review`, `fabrication_release = false`, and `machine_actuation = false`.
- **Exports are review artifacts:** STEP, STL, 3MF print plates, and 2D drawings never grant engineering approval or fabrication release automatically.

---

## License

Piton is licensed under the [Apache License, Version 2.0](LICENSE) (see also [NOTICE](NOTICE)). Third-party open-source software bundled in Piton releases—including OpenCASCADE Technology via `replicad-opencascadejs` (`LGPL-2.1-only`), Manifold (`Apache-2.0`), SQLite WASM (`Apache-2.0`), Three.js (`MIT`), React (`MIT`), `geotiff` (`MIT`), and the Node.js runtime—is attributed in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
