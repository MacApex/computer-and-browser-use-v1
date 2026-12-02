---
name: gemini-computer-use-workflows
description: >-
  Diagnoses, verifies, and runs Gemini Computer Use + Cua Driver workflows and persistent standard browser
  automation scripts on macOS. Use when checking macOS Computer Use readiness/permissions, running standalone
  Python Gemini + Cua Driver agent loops (google-genai + cua-driver), or building persistent-session Playwright
  scripts with human-in-the-loop sign-in/verification pauses.
---

# Gemini Computer Use & Persistent Browser Workflows (macOS)

Use this skill alongside the `cua-driver` and `chrome-devtools` skills when verifying the macOS automation stack or building standalone Python automation scripts.

## 1. Environment & Preflight Verification

Run [check_automation_env.sh](./scripts/check_automation_env.sh) whenever you need to verify that Cua Driver, macOS TCC permissions (`Accessibility` and `Screen Recording`), plugin MCP servers, Google Chrome, and Python SDKs are healthy:

```bash
bash ~/.gemini/config/plugins/computer-and-browser-use-v1/skills/gemini-computer-use-workflows/scripts/check_automation_env.sh
```

If `accessibility` or `screen_recording` is `false` in the output:
1. Do **not** attempt workarounds or modify system databases.
2. Ask the user to run `cua-driver permissions grant` (or `~/.local/bin/cua-driver permissions grant`) in their terminal, or toggle **CuaDriver** ON in **System Settings > Privacy & Security > Accessibility** and **Screen & System Audio Recording**.

## 2. Zero-Code vs. SDK Computer Use

- **Inside Antigravity Sessions (Default)**: Use the `cua-driver` MCP tools directly (documented in `../cua-driver/SKILL.md`).
- **Standalone Python Agent Loop (`google-genai` + `cua-driver`)**: Based on Google AI Studio's official Cua + Gemini Computer Use guide (`https://aistudio.google.com/learn/partner-cua-computer-use-gemini`). Run [gemini_cua_agent.py](./scripts/gemini_cua_agent.py) using `uv` (no manual virtualenv setup needed anywhere on the Mac):

```bash
GEMINI_API_KEY="YOUR_API_KEY" uv run \
  --python 3.12 --with google-genai --with cua-driver \
  ~/.gemini/config/plugins/computer-and-browser-use-v1/skills/gemini-computer-use-workflows/scripts/gemini_cua_agent.py \
  "Open Notes in the background and summarize the pinned note"
```

## 3. Standard Browser Automation & Human-in-the-Loop Sessions

Choose the simplest official browser tool for the job:

1. **Antigravity `browser` Subagent**: Best for interactive browsing, multi-step UI checks, and authenticated flows inside Antigravity App (automatically pauses for manual sign-in or verification).
2. **`chrome-devtools-mcp`**: Best for inspecting live DOM snapshots (`take_snapshot`), console errors (`list_console_messages`), network traces (`list_network_requests`), CSS rules (`get_css_styles`), and Lighthouse/CWV profiling. Uses persistent profile `~/.cache/chrome-devtools-mcp/chrome-profile`.
3. **Standalone Playwright Python Script (Persistent Chrome Profile)**: When the user explicitly asks for a standalone Python Playwright script, use [browser_session_helper.py](./scripts/browser_session_helper.py) as the template:
   - Launches visible system Google Chrome (`channel="chrome"`, `headless=False`) backed by a persistent user data directory (`~/.cache/playwright-chrome-profile`) so legitimate authenticated sessions persist across runs.
   - Detects login walls or verification gates cleanly, leaves the visible browser open, and waits for explicit human completion (`input("Complete sign-in/verification in the browser, then press Enter to continue...")`)—never attempting automated bypass or evasion.
