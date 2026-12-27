# AGENTS

If you are an AI coding agent working in this repository, read **[AI_README.md](AI_README.md)** first for the complete runbook, constants, failure modes and hard rules.

Quick orientation:
- Goal: make the x86_64-only Stardew Valley 1.6.15 macOS build run on arm64 macOS without Rosetta 2.
- Main entry point: `./patch.sh "/path/to/Stardew Valley.app"`.
- Never redistribute game files; this repo contains only the patcher, docs, and open-source arm64 native libs under `libs/`.
- Tested build: GOG Stardew Valley 1.6.15.24357.8705766150. Do not claim other versions are supported.
