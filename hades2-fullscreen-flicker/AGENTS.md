# AGENTS

If you are an AI coding agent working in this repository, read **[AI_README.md](AI_README.md)** first for the full runbook, constants, troubleshooting and hard rules.

Quick orientation:
- Goal: fix Hades II (1.143476, arm64 macOS) fullscreen flicker on virtualized Metal GPUs by injecting `libNoDirectDisplay.dylib` via a launcher script + `DYLD_INSERT_LIBRARIES`.
- Entry point: `./install.sh "/Applications/Hades II.app"` (app must be a writable copy; never patch the read-only DMG).
- Never redistribute game files. This repo only contains scripts, docs, source, and our own small dylib.
- Launch with `open`, not by running the raw binary in a terminal (arm64e arch mismatch otherwise).
