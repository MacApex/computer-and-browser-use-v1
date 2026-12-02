#!/usr/bin/env python3
"""Standard Persistent-Profile Playwright Helper (System Chrome + Human-in-the-Loop).

Uses your installed Google Chrome (`channel="chrome"`) with a dedicated persistent profile
so legitimate sign-in sessions persist cleanly across runs, and pauses in a visible window
whenever manual authentication or human verification is required.
"""

from __future__ import annotations

import argparse
from pathlib import Path
from playwright.sync_api import BrowserContext, Page, sync_playwright

DEFAULT_PROFILE_DIR = Path.home() / ".cache" / "playwright-chrome-profile"


def pause_for_human_if_needed(page: Page, reason: str = "manual sign-in or verification") -> None:
    """Pause automation cleanly so the user can complete sign-in or verification in the visible Chrome window."""
    print(f"\n[Human-in-the-Loop Pause] {reason}")
    print(f"Current URL: {page.url}")
    input("Complete the action in the open Chrome window, then press Enter here to resume... ")


def open_persistent_chrome(
    playwright_instance,
    profile_dir: Path = DEFAULT_PROFILE_DIR,
    headless: bool = False,
) -> BrowserContext:
    profile_dir.mkdir(parents=True, exist_ok=True)
    return playwright_instance.chromium.launch_persistent_context(
        user_data_dir=str(profile_dir),
        channel="chrome",
        headless=headless,
        viewport={"width": 1440, "height": 900},
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Open a persistent Chrome profile with Playwright.")
    parser.add_argument("url", nargs="?", default="https://example.com", help="URL to open.")
    parser.add_argument(
        "--pause-for-login",
        action="store_true",
        help="Keep the browser open and wait for manual sign-in so cookies persist for future runs.",
    )
    args = parser.parse_args()

    with sync_playwright() as p:
        ctx = open_persistent_chrome(p)
        page = ctx.pages[0] if ctx.pages else ctx.new_page()
        page.goto(args.url, wait_until="domcontentloaded")
        print(f"Loaded: {page.title()} ({page.url})")
        if args.pause_for_login:
            pause_for_human_if_needed(page, "Sign in to save your session in the persistent profile.")
        ctx.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
