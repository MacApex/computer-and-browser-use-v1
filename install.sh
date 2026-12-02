#!/usr/bin/env bash
set -euo pipefail

PLUGIN_NAME="computer-and-browser-use-v1"
REPO_SLUG="MacApex/computer-and-browser-use-v1"
TARGET_DIR="${HOME}/.gemini/config/plugins/${PLUGIN_NAME}"
INCLUDE_ALL=0

for arg in "$@"; do
  case "$arg" in
    --include-all) INCLUDE_ALL=1 ;;
    -h|--help)
      echo "Usage: sh ./install.sh [--include-all]"
      echo "  --include-all  Write cua-driver and blender-mcp into mcp_config.json even if not installed yet."
      exit 0
      ;;
  esac
done

# Resolve source directory (local checkout vs. piped curl install)
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

TMP_DIR=""
cleanup() {
  if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

if [[ -n "${SCRIPT_DIR}" && -f "${SCRIPT_DIR}/plugin.json" ]]; then
  SRC_DIR="${SCRIPT_DIR}"
else
  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/${PLUGIN_NAME}-install.XXXXXX")"
  echo "Downloading ${REPO_SLUG}..."
  curl -fsSL "https://github.com/${REPO_SLUG}/archive/refs/heads/main.tar.gz" | tar -xz -C "${TMP_DIR}"
  SRC_DIR="$(find "${TMP_DIR}" -maxdepth 2 -name plugin.json -exec dirname {} \; | head -n 1)"
  if [[ -z "${SRC_DIR}" ]]; then
    echo "ERROR: Failed to locate plugin.json in downloaded archive." >&2
    exit 1
  fi
fi

echo "Installing ${PLUGIN_NAME} to ${TARGET_DIR}..."
mkdir -p "${HOME}/.gemini/config/plugins"
rm -rf "${TARGET_DIR}"
mkdir -p "${TARGET_DIR}"

cp -R "${SRC_DIR}/plugin.json" "${SRC_DIR}/README.md" "${SRC_DIR}/assets" "${SRC_DIR}/rules" "${SRC_DIR}/skills" "${TARGET_DIR}/"
[[ -f "${SRC_DIR}/install.sh" ]] && cp "${SRC_DIR}/install.sh" "${TARGET_DIR}/"
[[ -f "${SRC_DIR}/install.ps1" ]] && cp "${SRC_DIR}/install.ps1" "${TARGET_DIR}/"
[[ -f "${SRC_DIR}/LICENSE" ]] && cp "${SRC_DIR}/LICENSE" "${TARGET_DIR}/"
chmod +x "${TARGET_DIR}/skills/gemini-computer-use-workflows/scripts/check_automation_env.sh" 2>/dev/null || true

# Detect local binaries
CUA_BIN="$(command -v cua-driver 2>/dev/null || true)"
if [[ -z "${CUA_BIN}" && -x "${HOME}/.local/bin/cua-driver" ]]; then
  CUA_BIN="${HOME}/.local/bin/cua-driver"
fi

BLENDER_MCP_BIN="$(command -v blender-mcp 2>/dev/null || true)"
if [[ -z "${BLENDER_MCP_BIN}" && -x "${HOME}/.local/bin/blender-mcp" ]]; then
  BLENDER_MCP_BIN="${HOME}/.local/bin/blender-mcp"
fi

BLENDER_PATH_VAL=""
if [[ -x "/Applications/Blender.app/Contents/MacOS/Blender" ]]; then
  BLENDER_PATH_VAL="/Applications/Blender.app/Contents/MacOS/Blender"
elif command -v blender >/dev/null 2>&1; then
  BLENDER_PATH_VAL="$(command -v blender)"
fi

CHROME_PROFILE_DIR="${HOME}/.cache/chrome-devtools-mcp/chrome-profile"

# Generate machine-specific mcp_config.json without hardcoded usernames
python3 - "${TARGET_DIR}/mcp_config.json" "${CHROME_PROFILE_DIR}" "${CUA_BIN}" "${BLENDER_MCP_BIN}" "${BLENDER_PATH_VAL}" "${INCLUDE_ALL}" <<'PY'
import json, sys

out_path, chrome_profile, cua_bin, blender_mcp_bin, blender_path, include_all = sys.argv[1:]
include_all = include_all == "1"

servers = {}

if cua_bin or include_all:
    servers["cua-driver"] = {
        "command": cua_bin or "cua-driver",
        "args": ["mcp"],
        "env": {}
    }

servers["chrome-devtools-mcp"] = {
    "command": "npx",
    "args": [
        "-y",
        "chrome-devtools-mcp@latest",
        f"--userDataDir={chrome_profile}",
        "--backgroundNewPages",
        "--categoryExtensions"
    ],
    "env": {}
}

if blender_mcp_bin or include_all:
    env = {}
    if blender_path:
        env["BLENDER_PATH"] = blender_path
    servers["blender-mcp"] = {
        "command": blender_mcp_bin or "blender-mcp",
        "args": [],
        "env": env
    }

with open(out_path, "w", encoding="utf-8") as f:
    json.dump({"mcpServers": servers}, f, indent=2)
    f.write("\n")
PY

echo ""
echo "Configured MCP servers in ${TARGET_DIR}/mcp_config.json:"
echo "  - chrome-devtools-mcp : enabled (profile: ${CHROME_PROFILE_DIR})"
if [[ -n "${CUA_BIN}" ]]; then
  echo "  - cua-driver          : enabled (${CUA_BIN})"
elif [[ "${INCLUDE_ALL}" -eq 1 ]]; then
  echo "  - cua-driver          : enabled (command: cua-driver; install binary before use)"
else
  echo "  - cua-driver          : skipped (not installed; re-run install.sh after installing cua-driver)"
fi
if [[ -n "${BLENDER_MCP_BIN}" ]]; then
  echo "  - blender-mcp         : enabled (${BLENDER_MCP_BIN})"
elif [[ "${INCLUDE_ALL}" -eq 1 ]]; then
  echo "  - blender-mcp         : enabled (command: blender-mcp; install binary before use)"
else
  echo "  - blender-mcp         : skipped (optional; not installed)"
fi

AGY_BIN="$(command -v agy 2>/dev/null || echo "${HOME}/.gemini/bin/agy")"
if [[ -x "${AGY_BIN}" ]]; then
  echo ""
  "${AGY_BIN}" plugin validate "${TARGET_DIR}" || true
  "${AGY_BIN}" plugin enable "${PLUGIN_NAME}" || true
fi

echo ""
echo "Done! Restart Antigravity (or start a new session) to load ${PLUGIN_NAME}."
