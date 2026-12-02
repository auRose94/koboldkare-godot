# AGENTS.md — Guide for AI Coding Agents Contributing to This Project

AI coding agents (ZCode, Claude Code, Cursor, etc.) are welcome contributors
here — a large part of this port was built with them, openly (see
[AI_DISCLOSURE.md](AI_DISCLOSURE.md)). This file tells you what you need to
work on this codebase without breaking it.

## What this project is

A Godot 4 fan recreation of KoboldKare (Unity). Three moving parts:

| Part | Where | What it is |
|---|---|---|
| This repo | the Godot 4.7 project | ported gameplay code (GDScript), exported maps/meshes/materials, tools |
| `assetstudio-kk` | sister repository | the Unity→GLB/tscn exporter (a fork of AssetStudio) that generates most files in `models/`, `resources/` |
| The original game | your own legally-obtained copy | source data; never committed here |

## Non-negotiables

1. **Z-flip is law.** Unity transforms compose into Godot as
   `(x, y, −z)` — position, basis, everything. Godot 4.3+ reads `.tscn` basis
   row-major. If something "looks rotated wrong", do NOT fix it by eyeballing;
   numeric-audit the composed transform against the Unity source. Nine times
   out of ten the artifact or the exporter is wrong, not the convention.
2. **Generated files are pipeline output.** `models/**/*.glb`,
   `resources/materials/*.tres`, and the map `.tscn` files under
   `resources/scenes/` are produced by the exporter. If a generated artifact is
   wrong, fix the **exporter** and re-export — do not hand-patch artifacts,
   except as a documented one-off awaiting an exporter fix.
3. **Licensing is a hard gate.** Never add an asset (model, texture, audio,
   font) without (a) a known license or explicit permission and (b) an entry in
   `ATTRIBUTIONS.md`. Assets are removed on request from rights holders,
   immediately and without argument.
4. **Numbers over vibes.** Verify claims with a tool — headless scene dumps,
   numeric transform audits, material dumps — and cite `file:line` for any
   factual claim about the codebase. The editor's subtree-AABB metadata is
   unreliable; diagnose visually only with camera renders, statically only
   with scripts.
5. **AI contributions must be disclosed** and must remain consistent with
   AI_DISCLOSURE.md. Run the verification gates below before handing work to a
   human; report failures plainly (tests failed = say so with the output).

## Known traps (learned expensively — read before debugging)

- **Stale import cache**: after re-exporting GLBs, Godot may keep rendering the
  OLD compiled `.scn` because the `.md5` sidecar falsely matches (the GLB md5
  can be unchanged across exports that only alter embedded materials).
  Delete the `.scn`/`.md5` sidecars for the affected GLB, then reimport.
- **Compiled scenes are LZ4-compressed RSCC**: `grep`/`strings` see nothing.
  To check what a scene really contains, load it headless
  (`godot --headless --path . -s <tool>.gd`) and inspect the live object.
- **dotnet SDK 10**: the exporter targets net8; run it with
  `DOTNET_ROLL_FORWARD=Major`. The vendored SharpGLTF rebuild breaks under
  SDK 10 — the project references pinned last-good DLLs; do not "fix" this by
  removing those references.
- **deps.json**: references marked `Private=false` silently vanish from
  `TestCLI.deps.json`, producing runtime `FileNotFoundException` that blames
  an unrelated type initializer. Explicit references are already configured.

## Workflow conventions

- Parallel agents each edit **only their own files**; an orchestrator runs the
  gates and commits between waves. Don't refactor across ownership boundaries
  in the same change.
- Before declaring done, run what exists of the smoke scenes and verification
  tools; a green gate beats a plausible-sounding summary.
- Keep commits titled by area (`Wave N:`, `exporter:`, `port:`), and keep
  generated-artifact changes separate from source changes when possible.

## Further reading

- `ATTRIBUTIONS.md` — asset licensing (hard gate above)
- `AI_DISCLOSURE.md` — how AI is used in this project
- `CODE_OF_CONDUCT.md` — community rules (adult project; 18+ spaces)
