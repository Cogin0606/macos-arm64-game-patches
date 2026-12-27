# AGENTS

If you are an AI coding agent working in this repository, read **[AI_README.md](AI_README.md)** (root map + shared hard rules) first, then the matching subproject runbook:

- `stardew-valley-arm64/AI_README.md` — Stardew Valley 1.6.15 macOS arm64 port (no Rosetta needed).
- `hades2-fullscreen-flicker/AI_README.md` — Hades II 1.143476 fullscreen flicker fix on virtualized Metal GPUs.

Quick orientation:
- Stardew entry point: `./stardew-valley-arm64/patch.sh "/path/to/Stardew Valley.app"`.
- Hades II entry point: `./hades2-fullscreen-flicker/install.sh "/Applications/Hades II.app"` (writable copy, never the read-only DMG).
- Never redistribute game files. Only scripts, docs, source, open-source/self-built native libs live here.
- Only the tested builds are supported (Stardew 1.6.15 GOG macOS; Hades II 1.143476 macOS arm64).
