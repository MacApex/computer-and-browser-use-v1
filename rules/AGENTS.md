# macOS Computer Use & Browser Automation Protocol

Follow these machine-wide standards whenever a task involves macOS desktop apps, cross-app GUI workflows, or live web browser automation:

## 1. Tool Routing Matrix

1. **Interactive Web Apps & Live Pages (Primary Web Route)**:
   - Delegate to the built-in `browser` subagent first when available (uses Antigravity's persistent profile and non-intrusive side-panel tabs).
2. **DevTools Debugging, Console/Network Traces, Lighthouse, & Local Chrome**:
   - Use the `chrome-devtools-mcp` MCP server (`list_pages` → `navigate_page` → `take_snapshot` → `click` / `fill`), backed by the persistent profile at `~/.cache/chrome-devtools-mcp/chrome-profile` with `--backgroundNewPages` enabled.
3. **Native macOS GUI Apps, System Dialogs, Electron Apps, & Cross-App Workflows**:
   - Read the `cua-driver` skill (`~/.gemini/config/plugins/computer-and-browser-use-v1/skills/cua-driver/SKILL.md`) and drive apps via the `cua-driver` MCP server (or `cua-driver` / `~/.local/bin/cua-driver` CLI if MCP tools have not yet reloaded).
   - For standalone Python Computer Use or Playwright persistent-profile scripts, read the `gemini-computer-use-workflows` skill (`~/.gemini/config/plugins/computer-and-browser-use-v1/skills/gemini-computer-use-workflows/SKILL.md`).
4. **Blender 3D Modeling, Shading, & Rendering (`Blender 5.1+`)**:
   - Launch `Blender.app` in the background via `cua-driver` `launch_app({bundle_id: "org.blenderfoundation.blender"})` (its official Blender Lab `mcp` extension auto-starts on `localhost:9876`), then drive scene creation, `bpy` modeling/shaders, workspace navigation, and viewport/render capture via the official `blender-mcp` MCP server.

## 2. Non-Intrusive Background Execution (No Focus or Pointer Theft)

- **Preserve frontmost focus**: Never use `open`, `osascript ... activate`, `cliclick`, or focus-stealing shortcuts (`⌘L`, `⌘⇧G`) to launch or drive background macOS apps unless the user explicitly asks to bring an app to the foreground.
- **Use Cua Driver's background loop**: Launch via `launch_app`, inspect narrowly via `get_window_state({pid, window_id, query})`, act using `run_steps` with `observe:{}` and snapshot-bound `element_token` values, and invoke menus via `invoke_menu`.
- **Virtual workspace option**: For multi-window GUI tasks with resizable windows that would clutter the screen, use `agent_display` to create an off-screen virtual display and place windows there with `set_window_frame`.
- **Permission preflight**: If Cua Driver reports missing macOS Accessibility or Screen Recording permissions (`check_permissions` or `cua-driver permissions status --json`), stop and ask the user to run `cua-driver permissions grant` (or enable `CuaDriver` in **System Settings > Privacy & Security**).

## 3. Human-in-the-Loop Sign-In & Verification Handoff

- **Never bypass access or verification gates**: Never attempt to solve, click through, compute, wait out, or spoof around CAPTCHAs, "verify you are human" challenges, bot-verification gates, 2FA/MFA/passkey prompts, SSO/login walls, payment checkouts, or macOS TCC/Keychain prompts.
- **Pause cleanly in place**: Leave the active browser tab or application window open in its exact state, tell the user clearly which window/tab needs their manual sign-in or verification, and wait for confirmation.
- **Resume seamlessly**: Once the user confirms completion, resume in the **same** open tab or session (`send_message` to the existing `browser` subagent `conversationId`, or refresh state via `take_snapshot` / `get_window_state({since: "latest"})`).
