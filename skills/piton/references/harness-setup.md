# Connecting External Agent Harnesses to Piton

Any MCP-capable harness (**Antigravity**, **Hermes**, **Claude Code**, **Codex CLI**, **OpenCode**, **OpenClaw**) or shell script can drive a live Piton OpenCASCADE + WebGL2 browser workbench via `piton-mcp` (stdio JSON-RPC 2.0 MCP server) or the `piton` CLI.

> **Authority & safety invariants**: Browser-local TypeScript feature source (`browser-typescript/v1`) and immutable revisions remain the sole writable product authority across every harness (`review_state = needs_human_review`, `fabrication_release = false`, `machine_actuation = false`). Host credentials never enter the browser.

## Prerequisites

1. A running Piton workbench server (default loopback relay URL: `http://127.0.0.1:14445`).
2. An open Piton browser tab connected to that server (establishes the persistent SSE tool relay automatically).
3. Built `piton-mcp` and `piton` entrypoints (from `pnpm build:chat`, or symlinked into `~/.local/bin/piton-mcp` and `~/.local/bin/piton`).

## Environment Variables

| Variable | Default | Purpose |
|---|---|---|
| `PITON_RELAY_URL` | `http://127.0.0.1:14445` | Loopback Piton HTTP server hosting `/api/chat/bridge/*` |
| `PITON_CHAT_STATE` | _(service state dir)_ | Directory containing the private `0o600` `relay-token` file written by Piton on startup |
| `PITON_RELAY_TOKEN_FILE` | `$PITON_CHAT_STATE/relay-token` | Explicit path to the `0o600` relay bearer token file |
| `PITON_RELAY_TOKEN` | _(unset)_ | Optional direct bearer token override (prefer `PITON_CHAT_STATE` so tokens stay out of config files) |
| `PITON_PROJECT_ID` | _(unset)_ | Optional default project UUID to scope all MCP/CLI calls |

> **Security note**: Never commit or hardcode live bearer tokens or API keys in JSON/TOML config files or prompts. Always point `PITON_CHAT_STATE` at the runtime state directory so `piton-mcp` reads the rotating `0o600` token file on demand.

## Harness Modes & Capabilities (In-App Runtime Settings)

When running inside Piton's **Agent runtime settings** drawer, each server-owned harness advertises its real capabilities and mode truthfully:

| Harness | Mode | Live MCP CAD | Session Resume | Dynamic Models | Notes |
|---|---|---|---|---|---|
| **Antigravity (`agy`)** | `mcp-enabled` | Yes | Yes | Yes | Uses `agy models` + `--conversation` warm resume |
| **Claude Code (`claude`)** | `mcp-enabled` | Yes | Per adapter | Static | Scoped via `--mcp-config` + `--strict-mcp-config` + `--allowedTools` |
| **Codex CLI (`codex`)** | `mcp-enabled` | Yes | Per adapter | Static | Zero-mutation `-c mcp_servers.piton.*` + `--ignore-user-config` |
| **OpenCode (`opencode`)** | `mcp-enabled` | Yes | Per adapter | Per adapter | Ephemeral `OPENCODE_CONFIG_CONTENT` scoped to `piton-mcp` |
| **OpenClaw (`openclaw`)** | `mcp-enabled` / gateway | Yes (via gateway MCP) | Per adapter | Per adapter | Connects via `openclaw acp` (`PITON_OPENCLAW_*` server env) |
| **Hermes ACP** | `conversation-only` | No (in-app) | No | Static | Server-owned restricted ACP; attach `piton-mcp` externally for live CAD |
| **Direct API (OpenAI-compat)** | `conversation-only` | No | No | Static | Raw `/chat/completions` SSE stream with no MCP tool loop |

If a harness appears as `(unavailable)` in Runtime Settings, expand **Unavailable harnesses** in the drawer to inspect the exact non-secret server diagnostic (missing CLI binary or unset server env vars).

---

## 1. Antigravity (`agy`)

### Install the skill
Symlink `skills/piton` into the shared skills directory:
```bash
mkdir -p ~/.agents/skills
ln -sfn /path/to/piton/skills/piton ~/.agents/skills/piton
```

### Register the MCP server
Add `"piton"` to `~/.gemini/config/mcp_config.json`:
```json
{
  "mcpServers": {
    "piton": {
      "command": "piton-mcp",
      "args": [],
      "env": {
        "PITON_RELAY_URL": "http://127.0.0.1:14445",
        "PITON_CHAT_STATE": "/path/to/piton/state"
      }
    }
  }
}
```
(Use the absolute path to `piton-mcp`, e.g. `~/.local/bin/piton-mcp`, if `~/.local/bin` is not in the launcher's `PATH`.)

---

## 2. Hermes

### Install the skill
Symlink `skills/piton` to `~/.agents/skills/piton` (auto-discovered alongside `~/.hermes/skills/`):
```bash
mkdir -p ~/.agents/skills
ln -sfn /path/to/piton/skills/piton ~/.agents/skills/piton
```

### Register the MCP server (external Hermes sessions)
Add `piton` to your Hermes MCP configuration (or point directly at Piton's generated `<PITON_CHAT_STATE>/runtime/piton-mcp-config.json`):
```json
{
  "mcpServers": {
    "piton": {
      "command": "piton-mcp",
      "args": [],
      "env": {
        "PITON_RELAY_URL": "http://127.0.0.1:14445",
        "PITON_CHAT_STATE": "/path/to/piton/state"
      }
    }
  }
}
```

> **In-app note**: Piton's built-in Hermes ACP runtime (`PITON_RUNTIME_CONFIG`) runs in server-owned `conversation-only` mode with no tools or unrelated memory access. Use an external Hermes session with `piton-mcp` attached for live CAD tool execution.

---

## 3. Claude Code (`claude`)

### Install the skill
Symlink into Claude Code's skill directory (or the shared `~/.agents/skills/piton` directory):
```bash
mkdir -p ~/.claude/skills
ln -sfn /path/to/piton/skills/piton ~/.claude/skills/piton
```

### Register the MCP server
Choose one of the following three options:

**Option A — Project `.mcp.json`:**
```json
{
  "mcpServers": {
    "piton": {
      "command": "piton-mcp",
      "args": [],
      "env": {
        "PITON_RELAY_URL": "http://127.0.0.1:14445",
        "PITON_CHAT_STATE": "/path/to/piton/state"
      }
    }
  }
}
```

**Option B — Register via `claude mcp add`:**
```bash
claude mcp add piton \
  -e PITON_RELAY_URL=http://127.0.0.1:14445 \
  -e PITON_CHAT_STATE=/path/to/piton/state \
  -- piton-mcp
```

**Option C — Isolated single-server launch using Piton's generated `0o600` MCP config:**
```bash
claude \
  --mcp-config <PITON_CHAT_STATE>/runtime/piton-mcp-config.json \
  --strict-mcp-config
```

> **In-app Piton Runtime Settings**: When selected inside Piton, the server-owned Claude Code adapter automatically attaches `--mcp-config <PITON_CHAT_STATE>/runtime/piton-mcp-config.json --strict-mcp-config` and restricts tool execution to `--allowedTools "mcp__piton__*,Read(./uploads/**)"` so Claude can call live `piton_*` tools and inspect project uploads without accessing arbitrary host files.

---

## 4. OpenAI Codex CLI (`codex`)

### Install the skill
Symlink into Codex's skill directory (or the shared `~/.agents/skills/piton` directory):
```bash
mkdir -p ~/.codex/skills
ln -sfn /path/to/piton/skills/piton ~/.codex/skills/piton
```

### Register the MCP server
**Option A — `~/.codex/config.toml`:**
```toml
[mcp_servers.piton]
command = "piton-mcp"
args = []

[mcp_servers.piton.env]
PITON_RELAY_URL = "http://127.0.0.1:14445"
PITON_CHAT_STATE = "/path/to/piton/state"
```

**Option B — Register via `codex mcp add`:**
```bash
codex mcp add piton \
  --env PITON_RELAY_URL=http://127.0.0.1:14445 \
  --env PITON_CHAT_STATE=/path/to/piton/state \
  -- piton-mcp
```

> **In-app Piton Runtime Settings**: When selected inside Piton, the server-owned Codex adapter injects `piton-mcp` ephemerally per turn via `-c mcp_servers.piton.*` overrides combined with `--ignore-user-config`, achieving zero mutation of your `~/.codex/config.toml` while preventing unrelated user MCP servers from loading.

---

## 5. OpenCode (`opencode`)

### Install the skill
Symlink into OpenCode's skill directory (or the shared `~/.agents/skills/piton` directory):
```bash
mkdir -p ~/.config/opencode/skills
ln -sfn /path/to/piton/skills/piton ~/.config/opencode/skills/piton
```

### Register the MCP server
Add `mcp.piton` to `opencode.json` (in your project root or `~/.config/opencode/opencode.json`):
```json
{
  "mcp": {
    "piton": {
      "type": "local",
      "command": ["piton-mcp"],
      "environment": {
        "PITON_RELAY_URL": "http://127.0.0.1:14445",
        "PITON_CHAT_STATE": "/path/to/piton/state"
      },
      "enabled": true
    }
  }
}
```

> **In-app Piton Runtime Settings**: When selected inside Piton, the server-owned OpenCode adapter injects an isolated ephemeral JSON configuration via the `OPENCODE_CONFIG_CONTENT` environment variable so Piton drives `piton-mcp` cleanly without editing `~/.config/opencode/opencode.json`.

---

## 6. OpenClaw (`openclaw`)

### Install the skill
Symlink into OpenClaw's skill directory (or the shared `~/.agents/skills/piton` directory):
```bash
mkdir -p ~/.openclaw/skills
ln -sfn /path/to/piton/skills/piton ~/.openclaw/skills/piton
```

### Register outbound `piton-mcp` on the OpenClaw Gateway
Add `piton` under `mcp.servers` in your OpenClaw gateway configuration:
```json
{
  "mcp": {
    "servers": {
      "piton": {
        "command": "piton-mcp",
        "args": [],
        "env": {
          "PITON_RELAY_URL": "http://127.0.0.1:14445",
          "PITON_CHAT_STATE": "/path/to/piton/state"
        }
      }
    }
  }
}
```
Or register via the OpenClaw CLI:
```bash
openclaw mcp add piton \
  --env PITON_RELAY_URL=http://127.0.0.1:14445 \
  --env PITON_CHAT_STATE=/path/to/piton/state \
  -- piton-mcp
```

> **In-app Piton Runtime Settings (`openclaw acp`)**: Configure server-side environment variables on the Piton service unit (never inside browser code):
> - `PITON_OPENCLAW_URL` — OpenClaw Gateway URL (loopback or private Tailscale HTTPS endpoint)
> - `PITON_OPENCLAW_TOKEN_FILE` — Path to a `0o600` file holding the gateway bearer token
> - `PITON_OPENCLAW_AGENT` — Optional OpenClaw agent profile ID

---

## 7. Direct Shell / Script Usage (`piton` CLI)

Any terminal, CI check, or shell automation can invoke the `piton` CLI directly without an MCP client:

```bash
export PITON_RELAY_URL="http://127.0.0.1:14445"
export PITON_CHAT_STATE="/path/to/piton/state"

piton sessions
piton inspect
piton create-part "Corner Bracket"
piton preview --file bracket.json
piton screenshot --preset isometric --out preview.jpg
piton commit "<proposalKey>"
piton export-step --out bracket.step
```

You can also invoke the stdio MCP server directly with `piton-mcp`, `piton mcp`, or `node /path/to/piton/.piton/chat/piton-mcp.js`.

---

## 8. Multi-Harness Zero-Drift Skill Sync

Keep `SKILL.md` and `references/*.md` identical across every installed harness automatically:

- **Pre-built CLI releases (`install.sh` / `install.ps1`):** Re-running the installer automatically links/syncs `~/.agents/skills/piton` and every detected harness skill directory (`~/.claude`, `~/.codex`, `~/.config/opencode`, `~/.openclaw`) to `~/.piton/current/skills/piton` (set `PITON_SKIP_SKILL_SYNC=1` to opt out).
- **Source / release-worktree deployments:** Run `tools/sync-skills.mjs` on every deploy (or wire it into `ExecStartPre` on `piton-workbench.service`) to atomically update the `current` release symlink and every local harness skill directory and verify SHA-256 alignment:

```bash
node tools/sync-skills.mjs \
  --current-link /path/to/releases/piton/current \
  --all
```

Verify alignment without modifying any files:

```bash
node tools/sync-skills.mjs --check --all
```
