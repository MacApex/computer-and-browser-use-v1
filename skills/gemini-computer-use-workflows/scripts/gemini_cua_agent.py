#!/usr/bin/env python3
"""Official Gemini + Cua Driver Computer Use Agent Loop (macOS background-first).

Reference: https://aistudio.google.com/learn/partner-cua-computer-use-gemini

Usage:
  export GEMINI_API_KEY="your-ai-studio-api-key"
  uv run --python 3.12 --with google-genai --with cua-driver gemini_cua_agent.py "Your desktop task"
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import sys
import time
from typing import Any

from cua_driver import CuaDriver
from google import genai
from google.genai import types

DEFAULT_MODEL = os.environ.get("GEMINI_MODEL", "gemini-4-argon")

SYSTEM_INSTRUCTION = """You are a macOS desktop automation agent operating real apps in the background via Cua Driver.
- Inspect window/accessibility state narrowly before acting (`list_apps`, `list_windows`, `get_window_state`).
- Do NOT steal focus or move the user's hardware pointer unless the user explicitly requested foreground control.
- Prefer `run_steps` with `observe: {}` and snapshot-bound `element_token` identifiers.
- Human-in-the-Loop Rule: Never attempt to bypass, solve, or click through login walls, 2FA/passkey prompts, macOS system permission dialogs, or CAPTCHA / human-verification challenges. Stop immediately and explain what manual step the user needs to complete.
"""


def check_driver_permissions(driver: CuaDriver) -> dict[str, Any]:
    """Run a non-intrusive permission check via Cua Driver before starting."""
    try:
        res = driver.call_tool("check_permissions", "{}")
        return {"summary": getattr(res, "summary", ""), "details": getattr(res, "details", None)}
    except Exception as exc:
        return {"error": str(exc)}


def main() -> int:
    parser = argparse.ArgumentParser(description="Run a Gemini + Cua Driver background macOS task.")
    parser.add_argument("task", help="Natural-language desktop task to perform.")
    parser.add_argument("--model", default=DEFAULT_MODEL, help=f"Gemini model ID (default: {DEFAULT_MODEL}).")
    parser.add_argument("--max-steps", type=int, default=40, help="Maximum tool-execution turns (default: 40).")
    args = parser.parse_args()

    api_key = os.environ.get("GEMINI_API_KEY") or os.environ.get("GOOGLE_API_KEY")
    if not api_key:
        print("Error: Set GEMINI_API_KEY (from https://aistudio.google.com/apikey) before running.", file=sys.stderr)
        return 1

    driver = CuaDriver.connect(None)
    perm_info = check_driver_permissions(driver)
    summary_text = json.dumps(perm_info)
    if '"accessibility":false' in summary_text.replace(" ", "") or '"screen_recording":false' in summary_text.replace(" ", ""):
        print(
            "Warning: CuaDriver is missing macOS Accessibility or Screen Recording permissions.\n"
            "Run `cua-driver permissions grant` in Terminal first so background control works.",
            file=sys.stderr,
        )

    raw_tools = driver.list_tools_json()
    tool_declarations = [json.loads(t) for t in raw_tools]

    client = genai.Client(api_key=api_key)
    chat = client.chats.create(
        model=args.model,
        config=types.GenerateContentConfig(
            system_instruction=SYSTEM_INSTRUCTION,
            tools=[types.Tool(function_declarations=tool_declarations)],
        ),
    )

    print(f"[Gemini + CuaDriver] Model: {args.model}")
    print(f"[Gemini + CuaDriver] Task:  {args.task}")
    response = chat.send_message(args.task)

    for step in range(1, args.max_steps + 1):
        function_calls = response.function_calls or []
        if not function_calls:
            print(f"\n[Completed in {step - 1} tool step(s)]\n{response.text or ''}")
            return 0

        print(f"\n--- Step {step} ({len(function_calls)} tool call(s)) ---")
        response_parts: list[types.Part] = []

        for call in function_calls:
            name = call.name
            call_args = dict(call.args or {})
            print(f"  -> {name}({json.dumps(call_args, ensure_ascii=False)[:200]})")
            try:
                result = driver.call_tool(name, json.dumps(call_args))
                payload = {
                    "status": "ok",
                    "summary": getattr(result, "summary", ""),
                    "details": getattr(result, "details", None),
                }
                print(f"     {payload['summary'][:200]}")
                response_parts.append(
                    types.Part.from_function_response(name=name, response=payload)
                )
                for shot_b64 in getattr(result, "screenshots", []) or []:
                    raw_bytes = base64.b64decode(shot_b64) if isinstance(shot_b64, str) else shot_b64
                    response_parts.append(
                        types.Part.from_bytes(data=raw_bytes, mime_type="image/png")
                    )
            except Exception as exc:
                err_payload = {"status": "error", "error": str(exc)}
                print(f"     ERROR: {exc}", file=sys.stderr)
                response_parts.append(
                    types.Part.from_function_response(name=name, response=err_payload)
                )

        response = chat.send_message(response_parts)
        time.sleep(0.25)

    print(f"\nStopped after reaching max_steps ({args.max_steps}).", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
