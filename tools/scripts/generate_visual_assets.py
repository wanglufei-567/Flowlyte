#!/usr/bin/env python3

import os
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOURCE_ICON = os.path.join(ROOT, "tools", "assets", "flowlyte-icon-source.png")
ICON_DIR = os.path.join(ROOT, "Sources", "Flowlyte", "Resources", "Assets.xcassets", "AppIcon.appiconset")
SIZES = [16, 32, 64, 128, 256, 512, 1024]


def resize_icon(size):
    output = os.path.join(ICON_DIR, f"icon-{size}.png")
    subprocess.run(
        ["sips", "-z", str(size), str(size), SOURCE_ICON, "--out", output],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def main():
    if not os.path.exists(SOURCE_ICON):
        raise SystemExit(f"Missing icon source: {SOURCE_ICON}")

    os.makedirs(ICON_DIR, exist_ok=True)
    for size in SIZES:
        resize_icon(size)


if __name__ == "__main__":
    main()
