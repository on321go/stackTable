class_name GameConfig
extends Resource
## Every tunable value for a run. Edit config/default.tres in the inspector.

@export_group("Board")
## Sockets at the start of a run. Slot 0 takes shape 0, and so on.
@export_range(3, 8) var slots: int = 4
## How many extra shapes with no socket are dealt (from odd_from_level).
@export_range(0, 2) var odd_shapes: int = 1
## How often a shape with no socket is dealt, relative to a socket shape.
## 1.0 = as often as any other shape; 0.5 = half as often.
@export_range(0.1, 2.0) var odd_weight: float = 0.75
@export_range(1, 5) var colours: int = 3
@export_range(2, 8) var queue_size: int = 5
## On: the queue gains a place each time the board gains a socket.
@export var queue_grows_with_board: bool = true
@export_range(2, 8) var stack_cap: int = 5

@export_group("Levels")
## The level is 1 + the number of full stacks banked.
## Shapes with no socket start arriving at this level.
@export var odd_from_level: int = 3
## Colours, and the colour bonuses, start at this level.
@export var colours_from_level: int = 5
## The board gains one socket on reaching each of these levels. The shape that
## had no socket gets the new one, and a new shape with no socket starts arriving.
@export var expand_levels: Array[int] = [10, 20]

@export_group("Rewards")
## The queue is emptied on reaching every level that is a multiple of this. 0 = never.
@export var queue_flush_every: int = 10
## Past this level the queue is emptied more often: every late_flush_every
## levels. 0 = no extra clears. Applies in both modes.
@export var late_flush_from: int = 20
@export var late_flush_every: int = 5
## The queue is also emptied whenever the board gains a socket.
@export var queue_flush_on_expand: bool = true
## Points per piece cleared from the queue, times the level.
@export var flush_points: int = 5

@export_group("Pace")
## Seconds between arriving pieces at level 1.
@export var arrival_start: float = 3.0
## Seconds removed from the interval per level.
@export var arrival_step: float = 0.1
@export var arrival_floor: float = 0.9
## In both modes, from level late_pace_from the pace holds steady
## for late_pace_band levels at a time. late_pace_speeds lists the seconds per
## piece for each band in turn (20-24, 25-29, ...). Past the end of the list each
## band is arrival_step faster than the last, down to arrival_floor.
## An empty list switches this off.
@export var late_pace_from: int = 20
@export_range(1, 20) var late_pace_band: int = 5
@export var late_pace_speeds: Array[float] = [1.7, 1.55, 1.4, 1.3, 1.2]
## Each new pace starts this many levels early, so the last level before a queue
## clear (24, 29, 34 ...) is already at the faster pace. 0 = change on the clear.
@export_range(0, 4) var late_pace_lead: int = 1
## Seconds handed back to the interval each time the board gains a socket,
## so a bigger board starts at a calmer pace. 0 = no relief.
@export var expand_relief: float = 0.3

@export_group("Scoring")
@export var flush_mult: float = 3.0
@export var full_house_mult: float = 2.0
## On: a stack's points are multiplied by the current level.
@export var level_multiplier: bool = true
## Multiplier when the vacuum is called with no wasted slot on the board.
## Only counts once shapes with no socket are arriving.
@export var clean_mult: float = 2.0
## Rescue: multiplier by how many wasted slots the vacuum clears at once.
## Index = slots cleared (the last entry covers anything higher). One wasted
## slot is the normal state of play, so it pays nothing extra.
@export var rescue_mults: Array[float] = [1.0, 1.0, 3.0, 5.0, 8.0]
## Back to back: a stack completed with at most this many other pieces dropped
## since the last completed stack continues the chain.
@export_range(0, 4) var chain_window: int = 1
## The chain multiplier is the chain length, up to this cap.
@export_range(1, 10) var chain_cap: int = 5

@export_group("Bin")
## On: the plate has one extra slot that is a bin. Any piece can be dropped in
## it, and the vacuum empties it when a stack is completed. Sockets are then
## only blocked by a wrong drop, and a blocked socket takes no more pieces.
## Off: the earlier rules, where a piece with no socket must waste a slot.
@export var bin_slot: bool = true
## Pieces the bin holds before it refuses drops.
@export_range(1, 8) var bin_cap: int = 4

@export_group("Rule variants")
## On: a wasted slot keeps taking pieces until it reaches the stack cap.
## Off: a wasted slot refuses every drop until the vacuum clears it.
@export var dead_slots_take_pieces: bool = true
## On: the vacuum clears every wasted slot when it comes for a full stack.
@export var vacuum_clears_dead: bool = true
## Zen/controller experiment: the lead piece drops by itself when it fits the front slot.
@export var auto_fall: bool = false
## Highlights the socket that matches the lead piece and colours the front marker.
@export var show_preview: bool = true
## One-line prompts at the bottom of the screen.
@export var show_hints: bool = true

@export_group("Run")
## 0 picks a random seed each run.
@export var run_seed: int = 0
## For testing: start a run at this level, with the board already expanded to match.
@export_range(1, 40) var start_level: int = 1
