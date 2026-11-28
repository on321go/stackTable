# Stacktable (was Turntable): handoff (2026-11-28, build 24)

Read this first, then `README.md` (rules, scoring, tuning) and the design doc:
https://claude.ai/artifact/ShbKP4kLLLWHwz3BdBijvS

## What it is
Tetris-like arcade puzzle, Godot 4.7, GDScript, everything drawn from code in `_draw()`
(fake isometric, K = 0.5 vertical squash), portrait 1080 x 1920, iOS first.
Turn the plate, drop the lead piece into its matching socket, stack 5 to call the vacuum.
Easy mode has a bin for misfit pieces; Hard has none. That is the only difference.

## Files
- `scripts/game_state.gd`: rules model (RefCounted, signals). No drawing.
- `scripts/game_config.gd` + `config/default.tres`: every tunable.
- `scripts/main.gd`: the whole view (~65 KB): menu, looks, HUD, plate, stacks, vacuum, effects, settings.
- `scripts/prism.gd`: wireframe prism renderer for pieces. `Prism.bg` is the fill colour, set by the look.
- `scripts/sfx.gd`: 14 synthesized sounds.
- `tests/test_rules.gd`: `godot --headless -s tests/test_rules.gd` -> 114 checks, 0 failures.
- `docs/look-options.png`: mockups for the looks; `docs/looks-build23.png`: the looks as built (folder has `.gdignore`).

## State
- Build 24, version 0.1.0 (build 1) in the iOS preset. Bundle ID `com.josemv3.turntable`.
- Export preset has the encryption key, launch colour, privacy reasons. Not yet uploaded.
- Xcode shows "conflicting code signing identity Apple Distribution": set Build Settings ->
  Code Signing Identity (Release) to Apple Development. Godot re-export overwrites this;
  trying `application/code_sign_identity_release="Apple Development"` in the preset is untested.
- Possible iPad validation error (portrait only, both device families): switch the preset to
  iPhone only or add `UIRequiresFullScreen` to the additional plist content.
- Name is Stacktable (build 24): `config/name` in project.godot (the name under the icon) and the two in-game titles. Folder, bundle ID, export path and save file keep "turntable".
- Decide which looks ship; the rest come out of `LOOKS`.
- Test UI still in: SETTINGS (growth preset 10/20 vs 5/10), build label. Remove before App Store review.
- Layout is centred on any screen (`_fit_screen`, `_at(event)` for touch, `FULL` rect for overlays).

## Looks (build 23): built, not yet playtested
The main screen has a LOOK button under the modes (tap: left third steps back, the rest steps on;
Up / Down on a keyboard). Saved as `prefs/look` (an id) in `user://turntable_best.cfg`.
The menu thins out for a moment after a change so the board shows through.
`docs/looks-build23.png` shows all five; `docs/look-options.png` is the original mockup.

| id | name | palette | plate | stacks |
| --- | --- | --- | --- | --- |
| classic | CLASSIC | cool | round | hang below |
| warm | WARM | warm | round | hang below |
| facets | FACETED | warm | polygon | hang below |
| wells | GLASS WELLS | cool | round | wells above |
| all | ALL THREE | warm | polygon | wells above |

How it is built (all in `main.gd`, rules untouched, 114 checks still pass):
- `LOOKS` is the table above; `PALETTES` holds the colours. `_apply_look()` copies a palette into
  the `COL_*` variables (constants until now, names kept so no call site changed), sets
  `look_facets`, `look_wells`, `PIECE_H` (80, or 58 in wells), `Prism.bg` and the clear colour.
  A new combination is one more row in `LOOKS`.
- Warm palette: values from the mockup. Mine, and open to change: piece colours 4 and 5
  (b99cf5, f1e9e2), bonus colours (chain a6e36a, clean 4fd6c4, flush ffd166, house c9a3f5,
  rescue ff6f9c) and the dark surfaces (`COL_WALL`, `COL_TOP`, `COL_PEDESTAL`, `COL_PANEL`,
  `COL_INK`, `COL_HOLE`), which used to be literals in the drawing code.
- Faceted plate: `_facet_pts`, `_draw_facets`. The sides stay `FACET_APOTHEM` (392) from the
  centre whatever the slot count, so the corner radius changes instead (554 with 4 slots,
  485 with 5). While the board gains a slot the new side grows from nothing.
  The vacuum is still placed by angle (`_rim_radius` gives the edge distance at that angle),
  so the sweep gating is unchanged. Rim flash, shockwaves and the base ring use the polygon
  (`_plate_ring`). The front slot's side takes the preview colour (`_marker_col`) and the
  ring under the drop slot is not drawn.
- Glass wells: `_draw_well` draws the tube, fill marks and all pieces but the newest;
  `_draw_top_piece` draws the newest. A landing piece falls `WELL_DROP` of its height onto
  the stack instead of pushing it through the plate. `_stack_top` moves popups and bursts
  to the top of the stack. `_draw_column` draws nothing for a socket; the bin still hangs below.

For Joey to judge on the phone:
- Wells: a tall front stack covers the hub, the back socket and that socket's "n/5" label.
  Slots are drawn back to front, so it is correct, but is it readable at speed?
- Wells: the landing is a short fall with no squash. Does it have enough weight?
- Facets, hard mode before level 10: the plate is a square, and its corners reach 14 px past
  the 1080 layout mid-turn (hidden on a phone, visible on an iPad).
- Facets: the vacuum's speed along the edge varies (slowest mid-side, fastest at corners).
- Warm: are yellow pieces (f2d24e) distinct enough from the amber plate and the gold flush text?
- The boot splash and launch screen stay the cool background, so a warm look flashes cool first.
- The base ring's side tab is dropped on the faceted plate.

## Also planned (design doc, "Road to TestFlight")
Local daily challenge (seeded piece order), then a Game Center daily leaderboard.

## Working method
- Claude works on a copy, runs tests, captures frames with xvfb
  (`--rendering-driver opengl3 --resolution 594x1056 -s tests/_capture.gd`, script deleted after),
  then writes changed files into `~/turntable`. Bump `BUILD` in main.gd on every change.
- Never overwrite `project.godot` or `export_presets.cfg` wholesale; edit single lines.
  Joey reloads the project in Godot afterwards and re-exports for the phone.
- Claude has never played or heard the game. Feel and sound are verified only by Joey.

## Open questions for Joey
Sound levels and iOS silent-switch behaviour; whether numbers on pieces duplicate "n/5";
"NEXT" vs "INCOMING" label; clean-sweep frequency; `bin_cap` feel; rescue big reward (deferred).
