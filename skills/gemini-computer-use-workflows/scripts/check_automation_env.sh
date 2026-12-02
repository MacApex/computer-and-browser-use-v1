#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_PLUGIN_DIR="${HOME}/.gemini/config/plugins/computer-and-browser-use-v1"
PLUGIN_DIR="$(cd "${SCRIPT_DIR}/../../.." 2>/dev/null && pwd || echo "${DEFAULT_PLUGIN_DIR}")"
if [[ ! -f "${PLUGIN_DIR}/plugin.json" ]]; then
  PLUGIN_DIR="${DEFAULT_PLUGIN_DIR}"
fi

AGY_BIN="$(command -v agy 2>/dev/null || echo "${HOME}/.gemini/bin/agy")"
CUA_BIN="$(command -v cua-driver 2>/dev/null || echo "${HOME}/.local/bin/cua-driver")"
BLENDER_MCP_BIN="$(command -v blender-mcp 2>/dev/null || echo "${HOME}/.local/bin/blender-mcp")"

echo "=== 1. Plugin Bundle Check ==="
if [[ -f "${PLUGIN_DIR}/plugin.json" ]]; then
  echo "Plugin installed at: ${PLUGIN_DIR}"
  if [[ -x "${AGY_BIN}" ]]; then
    "${AGY_BIN}" plugin validate "${PLUGIN_DIR}"
  else
    echo "INFO: agy CLI not found on PATH; skipping plugin validate."
  fi
else
  echo "ERROR: Plugin not found at ${PLUGIN_DIR}"
  exit 1
fi

echo ""
echo "=== 2. Cua Driver Binary & Doctor ==="
if [[ -x "${CUA_BIN}" ]]; then
  "${CUA_BIN}" --version
  "${CUA_BIN}" doctor
else
  echo "WARNING: cua-driver not found (expected in PATH or ${HOME}/.local/bin/cua-driver)"
fi

echo ""
echo "=== 3. OS Permissions (macOS CuaDriver TCC Status) ==="
if [[ "$(uname -s)" == "Darwin" && -x "${CUA_BIN}" ]]; then
  PERM_JSON="$("${CUA_BIN}" permissions status --json)"
  echo "$PERM_JSON"
  if echo "$PERM_JSON" | grep -q '"accessibility": false\|"screen_recording": false'; then
    echo "ACTION NEEDED: Grant Accessibility & Screen Recording to CuaDriver:"
    echo "  Run in Terminal: ${CUA_BIN} permissions grant"
  else
    echo "OK: Both Accessibility and Screen Recording are granted."
  fi
else
  echo "INFO: Skipping macOS TCC check (OS=$(uname -s))."
fi

echo ""
echo "=== 4. Browser Stack (Chrome & Persistent Profiles) ==="
if [[ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]]; then
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --version
elif command -v google-chrome >/dev/null 2>&1; then
  google-chrome --version
elif command -v chromium >/dev/null 2>&1; then
  chromium --version
else
  echo "WARNING: Google Chrome / Chromium not found in standard locations"
fi
echo "Chrome DevTools MCP profile: ${HOME}/.cache/chrome-devtools-mcp/chrome-profile ($( [[ -d "${HOME}/.cache/chrome-devtools-mcp/chrome-profile" ]] && echo 'present' || echo 'created on first launch' ))"
echo "Antigravity Browser profile: ${HOME}/.gemini/antigravity-browser-profile ($( [[ -d "${HOME}/.gemini/antigravity-browser-profile" ]] && echo 'present' || echo 'created on first launch' ))"

echo ""
echo "=== 5. Optional Blender MCP ==="
if [[ -x "${BLENDER_MCP_BIN}" ]]; then
  echo "blender-mcp: ${BLENDER_MCP_BIN}"
else
  echo "INFO: blender-mcp not installed (optional; only needed for Blender 3D workflows)."
fi
