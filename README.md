# KoboldKare — Godot Fan Recreation

A community, fan-made recreation of [KoboldKare](https://store.steampowered.com/app/1102930/KoboldKare/)
ported from Unity to **Godot 4**. This is not the original game or its
developer — it is an open porting effort that welcomes contributors.

## What this is

- A Godot 4 project containing the ported game code (GDScript ports of the
  original open-licensed C#), the ported maps, and the assets that came with
  the original project's source tree.
- The **AssetStudio-KK exporter** (sister repository) that converts the
  original Unity data into this project's Godot assets. If an asset you want
  isn't here, you can regenerate it from your own legally-obtained copy of
  the game.

## What this is not

- Not the original game, and not affiliated with or endorsed by
  [naelstrof](https://naelstrof.itch.io/) — buy the original, it's great.
- Not a distribution of workshop mods (the original Workshop has them; this
  repo only carries content whose licenses permit redistribution here).

## Licensing

KoboldKare is made out of many parts, and each part may or may not be
licensed to you — same as the original project says. In short:

- **Ported game code**: licensed under the original project's open-source
  license (see `LICENSE_ORIGINAL`), and plainly marked as an altered version
  per its terms — this is a fan port, not the original software.
- **Bundled assets**: each comes from a source with its own terms — see
  `ATTRIBUTIONS.md` and the per-pack license files under `assets_licenses/`.
  Assets without an explicit license remain the property of their authors;
  they are shipped here as part of a non-commercial fan recreation and **will
  be removed on request from any rights holder**. Where an asset is removed,
  the long-term goal is to replace it with original fan-made equivalents, as
  other fan ports do.

## Transparency: AI-assisted development

This port is built **openly with AI coding agents** (currently GLM-5.3-Flash
via the ZCode harness), under human direction and review. See
[AI_DISCLOSURE.md](AI_DISCLOSURE.md) for exactly how the work divides, and
[AGENTS.md](AGENTS.md) if you're an agent (or a human) contributing here.

## Contributing

PRs welcome — placement fixes, shader ports, gameplay scripting, exporter
improvements. The exporter run-book (how to regenerate assets from your own
game copy) lives in `docs/EXPORT_RUNBOOK.md`. All contributors and their
agents are bound by the [Code of Conduct](CODE_OF_CONDUCT.md) — note this is
an adult project; community spaces are 18+.

## Repo layout

- `KoboldKare/Scripts/` — GDScript ports of the original C# gameplay code
- `resources/scenes/`, `models/`, `resources/materials/` — exported maps,
  meshes and materials
- `README_ORIGINAL.md` — the game-design documentation: gameplay loop, body
  transformation and physics systems, and the adult-simulation internals
  contributors will be porting
- `tools/` — verification + diagnostics tooling
- `asset_catalog/` — GUID catalogs mapping exported assets to their sources
