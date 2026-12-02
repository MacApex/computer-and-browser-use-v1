# Computer & Browser Use - V1

Portable Antigravity plugin bundling **Background Computer Use** (`cua-driver` + Gemini), **Persistent Browser Automation** (`chrome-devtools-mcp`, built-in `browser` subagent routing, and Playwright helpers), and optional **Blender 3D Automation** (`blender-mcp`) into a single toggleable unit.

## Included in This Bundle

- **MCP Servers (`mcp_config.json`, auto-configured per machine by the installer)**
  - `chrome-devtools-mcp`: Live Google Chrome automation, accessibility snapshots, console/network inspection, Lighthouse profiling, and extension tools with a persistent profile (`~/.cache/chrome-devtools-mcp/chrome-profile`) and `--backgroundNewPages`.
  - `cua-driver`: Background-first native GUI, window, menu, virtual-display (`agent_display`), and browser target automation (`cua-driver mcp`). Automatically enabled when `cua-driver` is installed on the machine.
  - `blender-mcp` *(optional)*: Blender 5.1+ 3D scene modeling, shading, and rendering over MCP. Automatically enabled when `blender-mcp` is installed.
- **Always-On Rule (`rules/AGENTS.md`)**
  - Automatic tool routing (`browser` subagent vs. `chrome-devtools-mcp` vs. `cua-driver` vs. `blender-mcp`), strict non-intrusive background execution rules (no focus/cursor theft), and mandatory human-in-the-loop pause/resume for login/2FA/CAPTCHA/payment gates.
- **Skills (`skills/`)**
  - `cua-driver`: Complete Cua Driver workflow, macOS, browser, visual, and recording runbooks.
  - `gemini-computer-use-workflows`: Environment health preflight (`check_automation_env.sh`), standalone `google-genai` + `cua-driver` Python agent (`gemini_cua_agent.py`), and persistent Chrome Playwright helper (`browser_session_helper.py`).

---

## Install on Any Device

### macOS / Linux (Recommended — auto-detects paths & installed tools)

```bash
curl -fsSL https://raw.githubusercontent.com/MacApex/computer-and-browser-use-v1/main/install.sh | bash
```

Or clone and run locally:

```bash
git clone https://github.com/MacApex/computer-and-browser-use-v1.git
cd computer-and-browser-use-v1
bash ./install.sh
```

> Pass `--include-all` if you want `cua-driver` and `blender-mcp` written into `mcp_config.json` even before installing their binaries.

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/MacApex/computer-and-browser-use-v1/main/install.ps1 | iex
```

### Direct Antigravity CLI Install

```bash
agy plugin install https://github.com/MacApex/computer-and-browser-use-v1
```

*(Note: `install.sh` / `install.ps1` is preferred because it writes your machine's exact `$HOME` profile path and auto-detects optional binaries like `cua-driver` and `blender-mcp`.)*

---

## Per-Device Prerequisites

Because MCP servers drive local apps on each device, install the tools you need on each machine:

1. **Browser Automation (`chrome-devtools-mcp`)**: Requires **Node.js** (`npx`) and **Google Chrome**. Works out of the box on macOS, Windows, and Linux.
2. **Desktop GUI Control (`cua-driver`)**: Install `cua-driver` on the device, then re-run `install.sh` (or `install.ps1`).
   - **macOS**: Grant **Accessibility** and **Screen Recording** permissions by running `cua-driver permissions grant` (or enabling **CuaDriver** in **System Settings → Privacy & Security**).
3. **3D Automation (`blender-mcp`, optional)**: Install **Blender 5.1+** and `blender-mcp`, then re-run `install.sh`.

---

## Quick Health Check (macOS / Linux)

```bash
bash ~/.gemini/config/plugins/computer-and-browser-use-v1/skills/gemini-computer-use-workflows/scripts/check_automation_env.sh
```
