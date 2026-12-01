#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# macOS only: uses AppKit/CoreGraphics to render every platform asset from
# tool/icon/app_icon.png.
xcrun swift tool/generate_icons.swift
python3 tool/pack_windows_ico.py
echo "Icons regenerated."
