# Stacktable (formerly Turntable) - test build

Godot 4.7. Open `project.godot` and press Play.

## Controls
| Action | Keyboard | Controller | Touch / mouse |
| --- | --- | --- | --- |
| Rotate | Left / Right or A / D | D-pad, left stick, LB / RB | Drag sideways |
| Drop into front slot | Space or Down | A | Release |

Hold a direction to auto-repeat. After game over, drop again to restart.

## Modes
The main screen offers EASY (the plate has a bin) and HARD (no bin: a piece with no socket wastes a slot). Each keeps its own best score. The bin is the only difference between them. In both, the queue is also cleared every fifth level past 20, and from level 20 the game holds its pace for five levels at a time: 1.7 s a piece, then 1.55, 1.4, 1.3, 1.2, and 0.1 s faster per band after that down to 0.9. Each step up lands one level before a queue clear (24, 29, 34 ...).

## How it plays
- The plate has a BIN: a round white slot that takes any piece. Use it for shapes with no socket. It holds 4 and is emptied when you complete a stack. With the bin, a socket is only blocked by a wrong drop.
- (The bullets below about wasting a slot describe HARD mode.)
- Each slot on the plate is a socket for one shape. Turn the matching socket to the front and drop.
- Five of a shape calls the vacuum: it collects the stack for points and clears every wasted slot.
- A piece dropped on the wrong socket wastes that slot (pink). A wasted slot takes more unwanted pieces until it holds five.
- Level = 1 + stacks collected. Level 3 adds a shape with no socket; level 5 adds colours and colour bonuses. Each level is faster.
- At levels 10 and 20 the board gains a socket. The shape that had no socket gets it, and a new shape with no socket starts arriving.
- The run ends when a piece arrives and the queue is already full. The queue gains a place each time the board gains a socket.

## Rewards
- Every tenth level, and whenever the board gains a socket, the queue is emptied. Each piece cleared pays 5 x level.
- Each time the board gains a socket, pieces arrive 0.3 s slower than they otherwise would.

The INCOMING pad to the right of the queue shows the piece that arrives next; its ring counts down to the arrival.

## Scoring
A full stack is worth 25 x the current level, then multiplied by any bonuses:
- Back to back: at most one other piece dropped since the last full stack. x2, x3 ... up to x5 as the chain continues.
- Clean sweep: no wasted slot on the board when the vacuum is called (from level 3). x2.
- Rescue: the vacuum clears two or more wasted slots at once. x3 for two, x5 for three, x8 for four or more.
- Flush (five of one colour) x3, full house (three and two) x2, from level 5.
The best run is saved on the device: the furthest level, then the score. Screens lead with the level and show the score in short form (21.4K).

## Looks
The LOOK button on the main screen steps through five looks (Up / Down on a keyboard); the choice is remembered. CLASSIC is the original. WARM changes the colours only. FACETED gives the plate one flat side per socket, and the front side shows what a drop would do. GLASS WELLS stands the stacks in tubes above the plate instead of hanging them below. ALL THREE combines them. None of them changes the rules.

## Screen fit
The game is laid out on 1080 x 1920 and centred on any screen; the background runs to the edges, so taller phones and iPads show no black bars and nothing sits under the notch.

## Tuning
Every value is in `config/default.tres` (select it and edit in the Inspector).
Set `start_level` to 10 or 20 there to open a run on the five- or six-socket board.
The SETTINGS button (bottom-left, or Esc) pauses the run, switches board growth between levels 10 and 20 and levels 5 and 10, and returns to the main screen.
Rule variants there: `dead_slots_take_pieces`, `vacuum_clears_dead`, `auto_fall`, `show_preview`, `show_hints`.

## Sound
All effects are generated in code at start-up (`scripts/sfx.gd`); there are no audio files. SETTINGS has a SOUND ON/OFF switch, remembered on the device.

## Layout
- `scripts/game_state.gd` - the rules, no nodes. Emits a signal per event.
- `scripts/game_config.gd` - tunable values.
- `scripts/main.gd` - isometric view, input, animation.
- `scripts/prism.gd` - wireframe prism drawing.
- `scripts/sfx.gd` - sound effects, synthesised in code.
- `tests/test_rules.gd` - rules tests: `godot --headless -s tests/test_rules.gd`

A one-line run summary is printed to the output panel at game over.
