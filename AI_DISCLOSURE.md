# AI Usage Disclosure

This project is built **with substantial assistance from AI coding agents**,
openly and by design. This page states who did what, so contributors and
users can judge the work accordingly.

## What was used

- **AI coding agents**, currently **GLM-5.3-Flash** driven through the ZCode
  agent harness, have been used throughout the project's development — the
  porting effort was agent-built from its first commit. Commits authored by
  the agents appear in git history under the **Autonomous Port Agent** identity.
- Agents worked against the project's own verification tooling (headless Godot
  runs, numeric transform audits, material dumps, smoke-test scenes) rather
  than shipping unverified output.

## How the work divides

| Humans (Rosemary Mercury, maintainer) | AI agents |
|---|---|
| Project direction, scope, and all creative/licensing decisions | Unity → Godot code porting (C# → GDScript) |
| Review of every merged change | Exporter development (C#, AssetStudio fork: GLB/tscn export, materials, Unity Terrain, prefabs) |
| **In-game visual verification passes** — several significant placement bugs (e.g. a mis-rotated pipe, floating terrain) were caught by human eyes after automated audits reported "faithful" | Debugging scenes, materials, import caches, build tooling |
| Testing gameplay in the running game | Verification/diagnostic tooling and documentation |

## What this means for you

- Agent-written code is reviewed before it lands, but neither the humans nor
  the agents claim it is infallible. **Bug reports are genuinely welcome** —
  especially on gameplay behavior.
- The maintainer takes full responsibility for everything published in this
  repository, including AI-assisted contributions.
- All third-party assets carry their own licenses regardless of who or what
  did the porting work — see `ATTRIBUTIONS.md`.

## For agents contributing here

Start with [AGENTS.md](AGENTS.md) — it documents the transform conventions,
generated-file rules, licensing gates, and known environment traps.
