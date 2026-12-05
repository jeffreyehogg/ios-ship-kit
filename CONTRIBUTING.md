# Contributing to iOS Ship Kit

Contributions are welcome — especially real-world App Review checks, clean presets, and beginner-friendly improvements!

## Principles
- **Zero external dependencies:** Scripts in `scripts/` must run on stock macOS tools (`python3`, `swift`, `openssl`, `sips`, `xcrun`) with no `pip`, `npm`, or `gem` installs.
- **Plain language:** Keep docs short, clear, and approachable for first-time iOS shippers.

## Before Opening a PR
Run the checks locally:
```bash
python3 -m py_compile scripts/preflight.py scripts/asc_sync.py
bash -n scripts/init.sh scripts/screenshots.sh ci_scripts/ci_post_clone.sh
swiftc -parse scripts/frame_screenshots.swift
make preflight
```
