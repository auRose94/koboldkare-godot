# Hand-tuned UI scenes — DO NOT silently re-export

These files were hand-tuned by Rose (in-editor) AFTER the exporter run, and are
the better ground truth for their screens. A plain `--export-ui` re-run would
clobber them — re-export to a scratch dir and diff first, or port the change
into `UiExporter.cs` first.

| File | What was hand-tuned |
|---|---|
| `Canvas___18Check.tscn` | Full layout rework to match the original: anchors, Panel → NinePatchRect (source sprite is 9-sliced), button sizes/positions, WARNING title + Play/Quit label colors |
| `Canvas___MasterCanvas.tscn` | Container + version-number panel anchors so panels sit in their screen corners; editor-normalized resave (adds stable uid= headers) |
| `Canvas___FPSView.tscn` | HUD pass: elements made visible/working as intended |
| `Canvas___AlphaPopup.tscn` | Popup polish |
| `Canvas___MasterCanvas.tscn` (ongoing) | Options menu: Unity UI controls replaced with Godot-native sliders/checkbox/textbox; ScrollRect -> ScrollContainer conversion (options done, map select pending) |

## Rose's exporter guidance (adopt into UiExporter — layout fidelity round)
- **LayoutGroup parents → emit real `VBoxContainer` / `HBoxContainer`** with the
  Unity alignment + spacing, instead of baking stale serialized rects (Unity
  layout children's stored rects are last-edit-state, not runtime truth).
- **Buttons need `custom_minimum_size`** or containers mis-align them.
- **Anchor corrections**: corner panels (version number etc.) must anchor to
  their actual screen corners.
- **Sliced sprites → `NinePatchRect`** (Unity Image.type==2), not TextureRect.
- **In-paragraph colored spans** (`<color>` in TMP text) → RichTextLabel round
  (deferred; labels are stripped-plain today).
