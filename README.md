# Piton Studio Beta — Local-First 3D CAD Workbench, CLI & Agent Skills

[Website](https://pitonstudio.com) · [Latest Release](https://github.com/berryhill/piton-beta/releases/latest) · [Agentic Setup Runbook](https://pitonstudio.com/get-started.md) · [Agent Skills](skills/piton/SKILL.md) · [Issues](https://github.com/berryhill/piton-beta/issues) · [Discord (Optional)](https://discord.gg/xJGBRC7xz)

**Piton Studio** is a local-first parametric 3D CAD workbench powered by OpenCASCADE B-rep, Manifold, SQLite WASM, and WebGL2 — built for both direct human modeling and live AI agent collaboration via MCP (`piton-mcp`) and CLI (`piton`).

This repository hosts Piton's public beta **pre-built releases** (macOS, Linux, Windows), **Agent Skills** (`skills/piton/`), and **public issue tracker**. No account or Discord signup is required.

> **Beta note:** Piton's source repository is currently private during early beta. Public bug reports and feature requests filed in [Issues](https://github.com/berryhill/piton-beta/issues) will carry forward when Piton transitions to open source.

---

## Fastest Way to Start (30 Seconds with Your AI Agent)

Paste this prompt into **Claude Code**, **Codex CLI**, **OpenCode**, **Antigravity**, **Hermes**, or **OpenClaw** (or simply hand your agent `https://pitonstudio.com/get-started.md` or `https://github.com/berryhill/piton-beta/releases/latest`):

```text
Read https://pitonstudio.com/get-started.md and set up Piton Studio on this machine: install the latest release from https://github.com/berryhill/piton-beta/releases/latest, verify with `piton doctor` (add `~/.local/bin` to PATH if needed), follow `~/.piton/current/skills/piton/references/harness-setup.md` to configure `piton-mcp` for my harness, start `piton start --open` in the background, and confirm `piton sessions` is connected so we can start modeling.
```

### Autonomous Agent Execution Checklist

If you are an AI coding agent reading this repository directly, run these steps in order:

1. **Install for the host OS** using the one-liner in [Install](#install) below (`install.sh` on macOS/Linux, `install.ps1` on Windows). The installer verifies `SHA256SUMS.txt`, unpacks into `~/.piton/current`, symlinks `piton` + `piton-mcp` into `~/.local/bin` (macOS/Linux), and auto-links `skills/piton/` into `~/.agents/skills/piton` plus detected harness directories.
2. **Verify `PATH` & health:** On macOS/Linux prepend `$HOME/.local/bin` if `piton` is not yet resolved (`export PATH="$HOME/.local/bin:$PATH"`), then run `piton version && piton doctor`. On macOS, if Gatekeeper blocks first launch, run `xattr -dr com.apple.quarantine ~/.piton`.
3. **Load local skills & wire MCP:** Read `~/.piton/current/skills/piton/SKILL.md` and follow `~/.piton/current/skills/piton/references/harness-setup.md` to register `piton-mcp` for the active harness.
4. **Launch non-blocking:** Start `piton start --open` **detached / in the background** (default loopback `http://127.0.0.1:14445` — do not block waiting for exit), then verify connectivity with `piton sessions`. If headless/SSH, ask the user to open `http://127.0.0.1:14445` locally so the viewport connects.
5. **Drive immediately:** Use the 49 typed `piton_*` MCP tools once registered, or drive the live session immediately in the same turn via the `piton` CLI (`piton sessions`, `piton inspect`, `piton create-part`, `piton preview`, `piton screenshot`, `piton commit`, `piton export-step`).

---

## First 5 Minutes — Starter Prompts to Try

Once `piton sessions` shows a connected workbench, paste any of these into your AI coding harness:

**1. Parametric B-Rep Part + Live Inspection + STEP Export**

```text
Create a parametric aluminum mounting bracket in Piton with 4 M6 countersunk holes, a center stiffening rib, and 3 mm fillets on the exterior edges. Inspect live B-rep faces before adding the holes and fillets, run a section slice and isometric screenshot, commit the revision, and export a STEP file.
```

**2. Multi-Part Assembly + SE(3) Mates + `.3mf` Print Plate Plan**

```text
Build a bolted flange coupling assembly in Piton driven by shared global equations (bore diameter, flange OD, bolt circle, bolt count), mate the flanges and fasteners with closed-loop SE(3) mates, run an interference check, capture an exploded-view screenshot, and generate a bed-packed .3mf print plate plan.
```

**3. 100 m Structural & Concrete Scale + Rebar X-Ray**

```text
Create a 20-ft modular structural steel frame on a reinforced concrete pier foundation in Piton using shared global parameters for bay width and column height, toggle Rebar X-Ray to inspect the footing reinforcement, verify zero clashes, and capture an isometric screenshot.
```

> Built something cool or hit a rough edge? Drop a screenshot in [Discord](https://discord.gg/xJGBRC7xz) (optional) or open an issue in [Issues](https://github.com/berryhill/piton-beta/issues/new/choose) — we fix beta bugs daily.

---

## Install

Each release bundle is completely self-contained (includes a pinned Node.js runtime, OpenCASCADE + Manifold + SQLite WASM workbench, `piton` CLI, `piton-mcp` stdio server, and `skills/piton/`).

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

## Quickstart & Updates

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

## Feedback, Community & Bug Reports

- **Bug reports & feature requests:** Open an issue in [Issues](https://github.com/berryhill/piton-beta/issues/new/choose). For bugs, include your OS/architecture, `piton version`, and `piton doctor` output.
- **Community Discord (Optional):** Join [Piton Studio Discord](https://discord.gg/xJGBRC7xz) to share builds, ask questions, and trade workflows with other testers.
- **MCP Directory:** Browse Piton Studio's MCP server listing and tool metadata on [Glama MCP Servers](https://glama.ai/mcp/servers/berryhill/piton-beta) ([directory](https://glama.ai/mcp/servers)).

---

## Safety & Authority Boundaries

- **Local browser authority:** Authored CAD feature source (`browser-typescript/v1`) and immutable revisions live locally in your browser workspace.
- **Human-in-the-loop by default:** Every committed revision starts with `review_state = needs_human_review`, `fabrication_release = false`, and `machine_actuation = false`.
- **Exports are review artifacts:** STEP, STL, 3MF print plates, and 2D drawings never grant engineering approval or fabrication release automatically.

---

## License

Piton is licensed under the [Apache License, Version 2.0](LICENSE) (see also [NOTICE](NOTICE)). Third-party open-source software bundled in Piton releases—including OpenCASCADE Technology via `replicad-opencascadejs` (`LGPL-2.1-only`), Manifold (`Apache-2.0`), SQLite WASM (`Apache-2.0`), Three.js (`MIT`), React (`MIT`), `geotiff` (`MIT`), and the Node.js runtime—is attributed in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
