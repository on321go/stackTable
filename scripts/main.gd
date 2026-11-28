extends Node2D
## View and input for the test build. All rules live in GameState; this file
## mirrors its signals into a small visual model so animations can lag the rules.

const StateScript := preload("res://scripts/game_state.gd")
const ConfigScript := preload("res://scripts/game_config.gd")
const PrismScript := preload("res://scripts/prism.gd")
const SfxScript := preload("res://scripts/sfx.gd")

@export var config: GameConfig

const K := 0.5
const CENTER := Vector2(540, 1060)
const R_RIM := 440.0
const R_SLOT := 290.0
const RIM_THICKNESS := 46.0
const PIECE_SIZE := 70.0
const PUSH_TIME := 0.22
const QUEUE_LEAD := Vector2(150, 520)
const QUEUE_SPACING := 165.0
const BEST_PATH := "user://turntable_best.cfg"
const BUILD := "build 24"
# The game is laid out on a 1080 x 1920 area. On taller or wider screens that
# area is centred and the background runs to the screen edges, so nothing sits
# under a notch or the home indicator and there are no black bars.
const VIEW := Vector2(1080, 1920)
const FULL := Rect2(-1620, -1920, 4320, 5760)
# Test settings: a button bottom-left opens a panel that pauses the run.
const SETTINGS_BTN := Rect2(40, 1826, 220, 64)
const PANEL := Rect2(130, 520, 820, 840)
const GROW_PRESETS: Array = [[10, 20], [5, 10]]
const GROW_BTNS: Array[Rect2] = [Rect2(180, 720, 340, 120), Rect2(560, 720, 340, 120)]
const SOUND_BTN := Rect2(340, 930, 400, 100)
const MENU_BTN := Rect2(340, 1070, 400, 100)
const CLOSE_BTN := Rect2(340, 1210, 400, 100)
# Main screen: two big buttons. Index 0 is easy (bin), 1 is hard (no bin).
const MODE_BTNS: Array[Rect2] = [Rect2(120, 820, 840, 250), Rect2(120, 1110, 840, 250)]
const MODE_NAMES: Array[String] = ["EASY", "HARD"]
const MODE_LINES: Array[String] = ["a bin takes the pieces that don't fit", "no bin: a piece that doesn't fit wastes a slot"]
const OVER_MENU_BTN := Rect2(390, 1290, 300, 90)
const LOOK_BTN := Rect2(120, 1400, 840, 170)
const GRIND_TIME := 0.5
const RESCUE_NAMES: Array[String] = ["", "", "DOUBLE RESCUE", "TRIPLE RESCUE", "MEGA RESCUE"]
const EMITTER := Vector2(950, 500)
const FLY_TIME := 0.26
const DAS_DELAY := 0.17
const DAS_REPEAT := 0.05
const DRAG_STEP := 120.0
const VACUUM_PARK := PI * 0.80
const SWEEP_TIME := 1.1

# Looks: a palette, a plate shape and where the stacks go. Chosen on the main
# screen and saved by id. Everything here is view only; the rules never see it.
const LOOKS: Array[Dictionary] = [
	{"id": "classic", "name": "CLASSIC", "line": "round plate, stacks hang below", "palette": 0, "facets": false, "wells": false},
	{"id": "warm", "name": "WARM", "line": "amber plate on plum, new piece colours", "palette": 1, "facets": false, "wells": false},
	{"id": "facets", "name": "FACETED", "line": "one side per socket; the front side lights up", "palette": 1, "facets": true, "wells": false},
	{"id": "wells", "name": "GLASS WELLS", "line": "stacks stand in tubes above the plate", "palette": 0, "facets": false, "wells": true},
	{"id": "all", "name": "ALL THREE", "line": "faceted plate, glass wells, warm colours", "palette": 1, "facets": true, "wells": true},
]
# Each key is the name of one of the colour variables below; _apply_look copies them in.
const PALETTES: Array[Dictionary] = [
	{   # Sampled from the reference video.
		"COL_BG": Color("0c0f17"), "COL_TEXT": Color("e4e6ea"), "COL_DIM": Color("6c7080"),
		"COL_PLATTER": Color("5f93c4"), "COL_DEAD": Color("c8627f"), "COL_VACUUM": Color("d19a3e"),
		"COL_OK": Color("6fd9b0"), "COL_UNDER": Color("a9a6ee"),
		"COL_BIN": Color("f4f6fa"), "COL_BINNED": Color("8b90a0"),
		"COL_CHAIN": Color("6fd9b0"), "COL_CLEAN": Color("6fb1ee"), "COL_FLUSH": Color("f0b24a"),
		"COL_HOUSE": Color("b3adf2"), "COL_RESCUE": Color("ff7aa8"),
		"COL_WALL": Color("0e131d"), "COL_TOP": Color("131a25"), "COL_PEDESTAL": Color("151b27"),
		"COL_PANEL": Color("121824"), "COL_INK": Color("080a12"), "COL_HOLE": Color("040509"),
		"PIECE_COLS": [Color("6fd9b0"), Color("6fb1ee"), Color("b3adf2"), Color("e7a15a"), Color("e4e6ea")],
	},
	{   # Warm: amber plate on plum. The vacuum turns cyan because amber is the plate.
		"COL_BG": Color("130d14"), "COL_TEXT": Color("f1e9e2"), "COL_DIM": Color("7f6f7c"),
		"COL_PLATTER": Color("eba43c"), "COL_DEAD": Color("e2476f"), "COL_VACUUM": Color("57c8ea"),
		"COL_OK": Color("a6e36a"), "COL_UNDER": Color("d9a0c8"),
		"COL_BIN": Color("f7f3ee"), "COL_BINNED": Color("93868f"),
		"COL_CHAIN": Color("a6e36a"), "COL_CLEAN": Color("4fd6c4"), "COL_FLUSH": Color("ffd166"),
		"COL_HOUSE": Color("c9a3f5"), "COL_RESCUE": Color("ff6f9c"),
		"COL_WALL": Color("1c131d"), "COL_TOP": Color("251a24"), "COL_PEDESTAL": Color("281c28"),
		"COL_PANEL": Color("1e1520"), "COL_INK": Color("0b070c"), "COL_HOLE": Color("070508"),
		"PIECE_COLS": [Color("ff8466"), Color("4fd6c4"), Color("f2d24e"), Color("b99cf5"), Color("f1e9e2")],
	},
]
const FACET_APOTHEM := 392.0   # centre to the middle of a side: clears every socket outline
const WELL_PIECE_H := 58.0     # five of these fit in a well above the plate
const WELL_DROP := 0.45        # a landing piece falls this share of its height into the well

# The current look's colours. Capitals because they were constants until build 23.
var COL_BG := Color("0c0f17")
var COL_TEXT := Color("e4e6ea")
var COL_DIM := Color("6c7080")
var COL_PLATTER := Color("5f93c4")
var COL_DEAD := Color("c8627f")
var COL_VACUUM := Color("d19a3e")
var COL_OK := Color("6fd9b0")
var COL_UNDER := Color("a9a6ee")
var COL_BIN := Color("f4f6fa")      # the bin is the only white thing on the plate
var COL_BINNED := Color("8b90a0")   # pieces inside it lose their colour
var COL_CHAIN := Color("6fd9b0")
var COL_CLEAN := Color("6fb1ee")
var COL_FLUSH := Color("f0b24a")
var COL_HOUSE := Color("b3adf2")
var COL_RESCUE := Color("ff7aa8")
var COL_WALL := Color("0e131d")     # plate wall and hub
var COL_TOP := Color("131a25")      # plate top
var COL_PEDESTAL := Color("151b27")
var COL_PANEL := Color("121824")
var COL_INK := Color("080a12")      # text outline
var COL_HOLE := Color("040509")     # inside the bin
var PIECE_COLS: Array[Color] = [Color("6fd9b0"), Color("6fb1ee"), Color("b3adf2"), Color("e7a15a"), Color("e4e6ea")]
var PIECE_H := 80.0
var look: int = 0
var look_facets: bool = false
var look_wells: bool = false
var look_peek: float = 0.0     # the menu thins out for a moment after a look change

var state: GameState
var sfx: Sfx
var font: Font
var spin: float = 0.0   # how far the plate still has to turn to show state.front at the drop position
var front_tween: Tween
var vis: Array = []      # per slot: {"pieces": Array (oldest first), "dead": bool, "flash": float, "push": float}
var events: Array = []   # per slot: FIFO of visual events; some wait on a flight or on the vacuum
var flights: Array = []
var particles: Array = []
var popups: Array = []
var queue_slide: float = 0.0
var arrive_anim: float = 0.0
var shake: float = 0.0
var over_time: float = 0.0
var clock: float = 0.0
var hold_dir: int = 0
var hold_t: float = 0.0
var touch_id: int = -1
var drag_acc: float = 0.0
var auto_fall_dwell: float = 0.0
var sweep_u: float = -1.0      # -1 while the vacuum is parked, else 0..1 round the rim
var sweep_again: bool = false
var level_flash: float = 0.0
var has_dropped: bool = false
var shown_score: float = 0.0   # counts up toward the real score
var score_punch: float = 0.0
var milestone: Dictionary = {}  # level call-outs, shown below the plate: same shape as a banner
var banners: Array = []        # big bonus call-outs: {"lines": Array, "points": int, "life": float}
var rings: Array = []          # shockwaves across the plate: {"life": float, "col": Color}
var sparks: Array = []         # {"pos": Vector2, "vel": Vector2, "life": float, "col": Color}
var rim_flash: float = 0.0
var rim_col: Color = COL_FLUSH
var screen_flash: float = 0.0
var warp: float = 1.0           # game-time scale; dips for a moment on a rescue
var rescue_size: int = 0        # wasted slots the vacuum is clearing on this lap
var screen: String = "menu"    # "menu" or "play"
var menu_sel: int = 0
var bests := {"easy": [0, 1], "hard": [0, 1]}
var settings_open: bool = false
var grow_preset: int = 0
var touch_on_ui: bool = false
var best_score: int = 0
var best_level: int = 1
var new_best: bool = false
var view_slots: float = 4.0    # eases to the slot count when the board grows
var slots_tween: Tween


func _ready() -> void:
	if config == null:
		config = ConfigScript.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["SF Mono", "Menlo", "JetBrains Mono", "DejaVu Sans Mono", "Courier New", "monospace"])
	mono.font_weight = 600
	font = mono
	RenderingServer.set_default_clear_color(COL_BG)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()
	sfx = SfxScript.new()
	add_child(sfx)
	_load_best()
	_apply_look()
	menu_sel = 0 if config.bin_slot else 1
	_new_game()


func _fit_screen() -> void:
	position = ((get_viewport_rect().size - VIEW) / 2.0).floor()


func _apply_look() -> void:
	var def: Dictionary = LOOKS[look]
	var pal: Dictionary = PALETTES[def["palette"]]
	for key: String in pal:
		if key == "PIECE_COLS":
			PIECE_COLS.assign(pal[key])
		else:
			set(key, pal[key])
	look_facets = def["facets"]
	look_wells = def["wells"]
	PIECE_H = WELL_PIECE_H if look_wells else 80.0
	PrismScript.bg = COL_BG
	RenderingServer.set_default_clear_color(COL_BG)


func _cycle_look(dir: int) -> void:
	look = posmod(look + dir, LOOKS.size())
	_apply_look()
	_save_best()
	look_peek = 1.0
	sfx.play("tick")


## A touch position in the game's own 1080 x 1920 coordinates.
func _at(event: InputEvent) -> Vector2:
	return event.position - position


func _new_game() -> void:
	state = StateScript.new(config)
	state.rotated.connect(_on_rotated)
	state.dropped.connect(_on_dropped)
	state.stack_banked.connect(_on_banked)
	state.dead_cleared.connect(_on_dead_cleared)
	state.piece_arrived.connect(_on_arrived)
	state.level_changed.connect(_on_level)
	state.game_over.connect(_on_game_over)
	state.board_expanded.connect(_on_expanded)
	state.queue_flushed.connect(_on_queue_flushed)
	view_slots = float(state.slots.size())
	vis.clear()
	events.clear()
	for i in state.slots.size():
		vis.append({"pieces": [], "dead": false, "flash": 0.0, "push": 0.0})
		events.append([])
	flights.clear()
	particles.clear()
	popups.clear()
	spin = 0.0
	over_time = 0.0
	queue_slide = 0.0
	sweep_u = -1.0
	sweep_again = false
	has_dropped = false
	warp = 1.0
	rescue_size = 0
	shown_score = 0.0
	banners.clear()
	milestone = {}
	rings.clear()
	sparks.clear()
	new_best = false
	best_score = bests[_mode_key()][0]
	best_level = bests[_mode_key()][1]


# ---------------------------------------------------------------- input

func _process(delta: float) -> void:
	clock += delta
	if settings_open or screen == "menu":
		look_peek = move_toward(look_peek, 0.0, delta / 1.6)
		queue_redraw()
		return
	# Slow motion eases back to full speed in real time. Input stays at full speed.
	warp = move_toward(warp, 1.0, delta * 0.9)
	var game_delta := delta * warp
	state.tick(game_delta)
	if state.over:
		over_time += delta

	var dir := int(Input.is_action_pressed("rotate_right")) - int(Input.is_action_pressed("rotate_left"))
	if dir != hold_dir:
		hold_dir = dir
		hold_t = 0.0
		if dir != 0:
			_step(dir)
	elif dir != 0:
		hold_t += delta
		while hold_t >= DAS_DELAY:
			hold_t -= DAS_REPEAT
			_step(dir)

	if config.auto_fall and not state.over:
		var pv := state.preview()
		if pv == "grow" or pv == "start":
			auto_fall_dwell += delta
			if auto_fall_dwell >= 0.12:
				auto_fall_dwell = 0.0
				state.drop()
		else:
			auto_fall_dwell = 0.0

	_animate(game_delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		settings_open = not settings_open
	elif event is InputEventScreenTouch and event.pressed and (settings_open or SETTINGS_BTN.has_point(_at(event))):
		# A touch that starts on the settings button or panel never turns or drops.
		touch_on_ui = true
		_settings_tap(_at(event))
	elif event is InputEventScreenTouch and not event.pressed and touch_on_ui:
		touch_on_ui = false
	elif settings_open:
		pass
	elif screen == "menu":
		_menu_input(event)
	elif state.over and event is InputEventScreenTouch and event.pressed and OVER_MENU_BTN.has_point(_at(event)):
		touch_on_ui = true
		screen = "menu"
	elif event.is_action_pressed("drop"):
		_drop()
	elif event is InputEventScreenTouch:
		if event.pressed:
			touch_id = event.index
			drag_acc = 0.0
		elif event.index == touch_id:
			touch_id = -1
			_drop()
	elif event is InputEventScreenDrag and event.index == touch_id:
		drag_acc += event.relative.x
		while absf(drag_acc) >= DRAG_STEP:
			var s := signf(drag_acc)
			drag_acc -= s * DRAG_STEP
			# Dragging right carries the left-hand slot round to the front.
			state.rotate(int(s))


func _mode_key() -> String:
	return "easy" if config.bin_slot else "hard"


## Main screen: tap a mode, or pick with left/right (or up/down) and press drop.
func _menu_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for i in MODE_BTNS.size():
			if MODE_BTNS[i].has_point(_at(event)):
				touch_on_ui = true
				_start_mode(i)
		if LOOK_BTN.has_point(_at(event)):
			# The left third steps back, the rest steps on.
			touch_on_ui = true
			_cycle_look(-1 if _at(event).x < LOOK_BTN.position.x + LOOK_BTN.size.x / 3.0 else 1)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_UP, KEY_DOWN]:
		_cycle_look(-1 if event.keycode == KEY_UP else 1)
	elif event.is_action_pressed("rotate_left") or event.is_action_pressed("rotate_right"):
		menu_sel = 1 - menu_sel
	elif event.is_action_pressed("drop"):
		_start_mode(menu_sel)


func _start_mode(index: int) -> void:
	menu_sel = index
	config.bin_slot = index == 0
	_save_best()
	_new_game()
	screen = "play"
	sfx.play("start")
	# Held keys from the menu should not turn the plate on the first frame.
	hold_dir = int(Input.is_action_pressed("rotate_right")) - int(Input.is_action_pressed("rotate_left"))


func _settings_tap(at: Vector2) -> void:
	if not settings_open:
		settings_open = true
		return
	for i in GROW_BTNS.size():
		if GROW_BTNS[i].has_point(at) and i != grow_preset:
			_set_grow_preset(i)
			_save_best()
			_new_game()
			return
	if SOUND_BTN.has_point(at):
		sfx.enabled = not sfx.enabled
		_save_best()
		sfx.play("tick")
		return
	if MENU_BTN.has_point(at):
		settings_open = false
		screen = "menu"
		return
	if CLOSE_BTN.has_point(at) or not PANEL.has_point(at):
		settings_open = false


func _set_grow_preset(index: int) -> void:
	grow_preset = clampi(index, 0, GROW_PRESETS.size() - 1)
	var levels: Array[int] = []
	levels.assign(GROW_PRESETS[grow_preset])
	config.expand_levels = levels


## Keys and pads move the selection: right picks the slot to the right of front.
func _step(dir: int) -> void:
	state.rotate(-dir)


func _drop() -> void:
	if state.over:
		if over_time > 0.8:
			_new_game()
		return
	state.drop()


# ---------------------------------------------------------------- signals

func _on_rotated(dir: int) -> void:
	# The rules have already moved the front slot. Offset the plate by the same
	# amount so nothing jumps, then ease the offset away.
	spin -= dir
	sfx.play("tick", randf_range(0.96, 1.04), -4.0)
	if front_tween:
		front_tween.kill()
	front_tween = create_tween()
	front_tween.tween_property(self, "spin", 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_arrived(_piece: Dictionary) -> void:
	arrive_anim = 1.0
	sfx.play("arrive", 1.0, -6.0)


func _on_dropped(slot: int, piece: Dictionary, result: String) -> void:
	if result == "refused":
		shake = 0.18
		var why := "FULL"
		if state.is_bin(slot):
			why = "BIN FULL"
		elif state.bin_index() != -1:
			# With a bin, a blocked socket takes nothing more, however few pieces it holds.
			why = "BLOCKED"
		_popup(_stack_top(slot) + Vector2(0, -110), why, COL_DEAD)
		sfx.play("deny")
		return
	has_dropped = true
	queue_slide = 1.0
	var ev := {"type": "land", "piece": piece, "result": result, "ready": false}
	events[slot].append(ev)
	flights.append({"ev": ev, "slot": slot, "piece": piece, "t": 0.0})


func _on_banked(slot: int, info: Dictionary) -> void:
	events[slot].append({"type": "bank", "info": info, "ready": false})
	rescue_size = info["rescued"]
	_call_vacuum()


func _on_dead_cleared(slot: int) -> void:
	events[slot].append({"type": "clear", "ready": false})
	_call_vacuum()


func _on_level(_level: int) -> void:
	level_flash = 1.0


func _on_expanded(_slot: int) -> void:
	vis.append({"pieces": [], "dead": false, "flash": 0.0, "push": 0.0})
	events.append([])
	if slots_tween:
		slots_tween.kill()
	slots_tween = create_tween()
	slots_tween.tween_property(self, "view_slots", float(state.slots.size()), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var lines: Array = [{"text": "NEW SOCKET", "col": COL_FLUSH}]
	if config.queue_grows_with_board:
		lines.append({"text": "QUEUE +1", "col": COL_CLEAN, "small": true})
	_add_milestone(lines, 0)
	_burst(CENTER, COL_FLUSH, 3, 0)
	sfx.play("expand")


## The queue was emptied as a reward: its pieces fly off and the level is called out.
func _on_queue_flushed(pieces: Array, points: int) -> void:
	for i in pieces.size():
		var piece: Dictionary = pieces[i]
		particles.append({"piece": piece, "pos": _queue_pos(i), "vel": Vector2(randf_range(-160, 160), -900 - 60 * i),
			"yaw": 0.0, "rot": 0.0, "spin": randf_range(-6.0, 6.0), "life": 0.0, "dead": false})
		for k in 8:
			sparks.append({"pos": _queue_pos(i), "vel": Vector2.from_angle(randf() * TAU) * randf_range(200, 700),
				"life": 0.0, "col": COL_CLEAN.lerp(Color.WHITE, randf() * 0.5)})
	queue_slide = 0.0
	sfx.play("sparkle")
	_add_milestone([{"text": "LEVEL %d" % state.level, "col": COL_TEXT}, {"text": "QUEUE CLEARED", "col": COL_CLEAN}], points)
	_burst(CENTER, COL_CLEAN, 3, 0)


## Lines added within a moment of each other share one call-out.
func _add_milestone(lines: Array, points: int) -> void:
	if milestone.is_empty() or milestone["life"] > 0.4:
		milestone = {"lines": [], "points": 0, "life": 0.0}
	milestone["lines"].append_array(lines)
	milestone["points"] += points


func _on_game_over() -> void:
	sfx.play("over")
	if state.level > best_level or (state.level == best_level and state.score > best_score):
		new_best = best_score > 0
		best_score = state.score
		best_level = state.level
		bests[_mode_key()] = [best_score, best_level]
		_save_best()
	var s := state.stats
	print("run: time=%.1fs level=%d score=%d drops=%d kills=%d dumps=%d hands=%d flushes=%d full_houses=%d" % [
		state.elapsed, state.level, state.score, s["drops"], s["kills"], s["dumps"], s["hands"], s["flushes"], s["full_houses"]])


func _call_vacuum() -> void:
	if sweep_u < 0.0:
		sweep_u = 0.0
	else:
		sweep_again = true


## Applies queued visual events in order, stopping at one that is still waiting.
func _pump(slot: int) -> void:
	var q: Array = events[slot]
	var v: Dictionary = vis[slot]
	while not q.is_empty():
		var ev: Dictionary = q[0]
		if not ev["ready"]:
			return
		var pos := _stack_top(slot)
		match ev["type"]:
			"land":
				v["pieces"].append(ev["piece"])
				v["push"] = 1.0
				pos = _stack_top(slot)
				if ev["result"] == "bin":
					# The bin grinds the piece down: see _draw_bin_grind.
					v["grind"] = 1.0
					v["grind_piece"] = ev["piece"]
					v["push"] = 0.0
					sfx.play("grind")
				elif ev["result"] == "kill":
					v["dead"] = true
					v["flash"] = 1.0
					shake = 0.2
					sfx.play("wrong")
					_popup(pos + Vector2(0, -110), "BLOCKED" if state.bin_index() != -1 else "WASTED", COL_DEAD)
				else:
					v["flash"] = 0.6
					# Each piece on a stack lands a little higher in pitch than the last.
					sfx.play("land", Sfx.semitones(2.0 * (v["pieces"].size() - 1)))
			"bank":
				_scatter(slot, false)
				_celebrate(ev["info"], pos)
				v["pieces"].clear()
			"clear":
				_scatter(slot, true)
				sfx.play("clear", randf_range(0.9, 1.1), -3.0)
				if state.is_bin(slot):
					_burst(pos, COL_BIN, 0, 14)
					_popup(pos + Vector2(0, -110), "EMPTIED", COL_BIN, 0.9)
				else:
					# Each wasted pile bursts as the vacuum reaches it; bigger on a rescue.
					_burst(pos, COL_RESCUE, 1 if rescue_size >= 2 else 0, 8 + 14 * rescue_size)
				if rescue_size >= 2 and not state.is_bin(slot):
					_popup(pos + Vector2(0, -120), "CLEARED", COL_RESCUE, 1.1)
					shake = maxf(shake, 0.18)
				v["pieces"].clear()
				v["dead"] = false
		q.pop_front()


## Turns a slot's pieces into loose particles sucked toward the vacuum.
func _scatter(slot: int, dead: bool) -> void:
	var v: Dictionary = vis[slot]
	var pos := _slot_pos(slot)
	var count: int = v["pieces"].size()
	var toward := (_vacuum_pos() - pos).normalized()
	for i in count:
		var depth := count - 1 - i
		var vel := toward * 620.0 + Vector2(randf_range(-80, 80), -420 - 60 * depth)
		var at := pos + Vector2(0, PIECE_H * depth)
		if look_wells and not state.is_bin(slot):
			at = pos - Vector2(0, PIECE_H * i)
		particles.append({"piece": v["pieces"][i], "pos": at, "vel": vel,
			"yaw": _slot_yaw(slot), "rot": 0.0, "spin": randf_range(-5.0, 5.0), "life": 0.0, "dead": dead, "bin": state.is_bin(slot)})


func _popup(pos: Vector2, text: String, col: Color, scale_by: float = 1.0) -> void:
	popups.append({"pos": pos, "text": text, "col": col, "life": 0.0, "scale": scale_by})


## Every collected stack: points pop up and the score counts up. A bonus adds
## a banner, shockwaves across the plate, sparks, a rim flash and a shake.
func _celebrate(info: Dictionary, pos: Vector2) -> void:
	var lines: Array = []
	if info["rescue_mult"] > 1.0:
		var title: String = RESCUE_NAMES[mini(info["rescued"], RESCUE_NAMES.size() - 1)]
		lines.append({"text": "%s  x%d" % [title, int(info["rescue_mult"])], "col": COL_RESCUE})
		warp = 0.28
	if info["chain"] >= 2:
		lines.append({"text": "BACK TO BACK  x%d" % info["chain_mult"], "col": COL_CHAIN})
	if info["clean"]:
		lines.append({"text": "CLEAN SWEEP  x%d" % int(info["clean_mult"]), "col": COL_CLEAN})
	if info["hand"] == "flush":
		lines.append({"text": "FLUSH  x%d" % int(info["hand_mult"]), "col": COL_FLUSH})
	elif info["hand"] == "full_house":
		lines.append({"text": "FULL HOUSE  x%d" % int(info["hand_mult"]), "col": COL_HOUSE})
	score_punch = 1.0
	if lines.is_empty():
		var label := "+%s" % _commas(info["points"])
		if info["level_mult"] > 1:
			_popup(pos + Vector2(0, -190), "%d x LEVEL %d" % [info["base"], info["level_mult"]], COL_DIM, 0.6)
		_popup(pos + Vector2(0, -130), label, COL_TEXT, 1.5)
		_burst(pos, COL_TEXT, 1, 10)
		sfx.play("bank")
		return
	if info["level_mult"] > 1:
		lines.push_front({"text": "%d x LEVEL %d" % [info["base"], info["level_mult"]], "col": COL_TEXT, "small": true})
	banners.append({"lines": lines, "points": info["points"], "life": 0.0})
	var col: Color = lines[lines.size() - 1]["col"]
	if info["rescue_mult"] > 1.0:
		col = COL_RESCUE
	_burst(pos, col, 2 + lines.size() + info["rescued"], 28 * lines.size() + 30 * info["rescued"])
	shake = 0.2 + 0.06 * lines.size() + 0.05 * info["rescued"]
	sfx.play("bank")
	if info["rescue_mult"] > 1.0:
		sfx.play("rescue")
	else:
		# More bonuses at once play the arpeggio higher.
		sfx.play("bonus", Sfx.semitones(2.0 * (lines.size() - 1)))


func _burst(pos: Vector2, col: Color, ring_count: int, spark_count: int) -> void:
	for i in ring_count:
		rings.append({"life": -0.12 * i, "col": col})
	for i in spark_count:
		var dir := Vector2.from_angle(randf() * TAU)
		sparks.append({"pos": pos + Vector2(0, -PIECE_H * 0.5), "vel": Vector2(dir.x, dir.y * 0.7) * randf_range(350, 1100) + Vector2(0, -300),
			"life": 0.0, "col": col.lerp(Color.WHITE, randf() * 0.5)})
	if ring_count > 1:
		rim_flash = 1.0
		rim_col = col
		screen_flash = 1.0


## A score short enough to say out loud: 950, 9.4K, 21.4K, 214K, 1.2M.
func _short(value: int) -> String:
	if value < 1000:
		return str(value)
	if value < 100000:
		return "%.1fK" % (floorf(value / 100.0) / 10.0)
	if value < 1000000:
		return "%dK" % int(value / 1000.0)
	return "%.1fM" % (floorf(value / 100000.0) / 10.0)


func _commas(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


func _load_best() -> void:
	var file := ConfigFile.new()
	if file.load(BEST_PATH) == OK:
		# Scores from before the modes existed were all made without the bin.
		bests["hard"] = [int(file.get_value("best_hard", "score", file.get_value("best", "score", 0))),
			int(file.get_value("best_hard", "level", file.get_value("best", "level", 1)))]
		bests["easy"] = [int(file.get_value("best_easy", "score", 0)), int(file.get_value("best_easy", "level", 1))]
		# Scores saved before a stack was worth 25 are ten times too big.
		if int(file.get_value("prefs", "score_scale", 1)) < 2:
			for key: String in bests:
				bests[key][0] = int(bests[key][0] / 10.0)
		_set_grow_preset(int(file.get_value("test", "grow_preset", 0)))
		config.bin_slot = bool(file.get_value("test", "bin", config.bin_slot))
		sfx.enabled = bool(file.get_value("prefs", "sound", true))
		var saved := str(file.get_value("prefs", "look", "classic"))
		for i in LOOKS.size():
			if LOOKS[i]["id"] == saved:
				look = i


func _save_best() -> void:
	var file := ConfigFile.new()
	for key: String in bests:
		file.set_value("best_" + key, "score", bests[key][0])
		file.set_value("best_" + key, "level", bests[key][1])
	file.set_value("test", "grow_preset", grow_preset)
	file.set_value("test", "bin", config.bin_slot)
	file.set_value("prefs", "sound", sfx.enabled)
	file.set_value("prefs", "score_scale", 2)
	file.set_value("prefs", "look", LOOKS[look]["id"])
	file.save(BEST_PATH)


func _animate(delta: float) -> void:
	queue_slide = move_toward(queue_slide, 0.0, delta / 0.14)
	arrive_anim = move_toward(arrive_anim, 0.0, delta / 0.3)
	shake = move_toward(shake, 0.0, delta)
	level_flash = move_toward(level_flash, 0.0, delta / 1.2)
	score_punch = move_toward(score_punch, 0.0, delta / 0.5)
	rim_flash = move_toward(rim_flash, 0.0, delta / 0.9)
	screen_flash = move_toward(screen_flash, 0.0, delta / 0.35)
	var gap := float(state.score) - shown_score
	shown_score = move_toward(shown_score, float(state.score), maxf(400.0, absf(gap) * 5.0) * delta)
	if not milestone.is_empty():
		milestone["life"] += delta
		if milestone["life"] > 2.1:
			milestone = {}
	for i in range(banners.size() - 1, -1, -1):
		banners[i]["life"] += delta
		if banners[i]["life"] > 2.1:
			banners.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		rings[i]["life"] += delta
		if rings[i]["life"] > 0.75:
			rings.remove_at(i)
	for i in range(sparks.size() - 1, -1, -1):
		var sp: Dictionary = sparks[i]
		sp["life"] += delta
		sp["vel"] += Vector2(0, 1500) * delta
		sp["pos"] += sp["vel"] * delta
		if sp["life"] > 0.7:
			sparks.remove_at(i)
	for i in vis.size():
		var bin_v: Dictionary = vis[i]
		var grind: float = bin_v.get("grind", 0.0)
		if grind <= 0.0:
			continue
		var at := _slot_pos(i)
		bin_v["grind"] = maxf(grind - delta / GRIND_TIME, 0.0)
		bin_v["spin"] = float(bin_v.get("spin", 0.0)) + delta * 16.0
		# Chips fly off the rim while the bin chews.
		var chip_col := _piece_colour(bin_v["grind_piece"]).lerp(COL_BINNED, 1.0 - grind)
		for k in 5:
			var dir := Vector2.from_angle(randf() * TAU)
			sparks.append({"pos": at + Vector2(dir.x, dir.y * K) * PIECE_SIZE * 1.1, "vel": Vector2(dir.x, dir.y * 0.5) * randf_range(300, 900) + Vector2(0, -480),
				"life": 0.2, "col": chip_col})
		if bin_v["grind"] <= 0.0:
			_burst(at, COL_BIN, 1, 12)
	for v: Dictionary in vis:
		v["flash"] = move_toward(v["flash"], 0.0, delta / 0.25)
		v["push"] = move_toward(v["push"], 0.0, delta / PUSH_TIME)

	for i in range(flights.size() - 1, -1, -1):
		var f: Dictionary = flights[i]
		f["t"] += delta / FLY_TIME
		if f["t"] >= 1.0:
			f["ev"]["ready"] = true
			flights.remove_at(i)
			_pump(f["slot"])

	# The vacuum does one lap of the rim, front slot first, and collects each waiting slot as it passes.
	if sweep_u >= 0.0:
		sweep_u += delta / SWEEP_TIME
		for slot in state.slots.size():
			var frac := fposmod(VACUUM_PARK - _slot_angle(slot), TAU) / TAU
			if sweep_u >= frac:
				_release(slot)
		if sweep_u >= 1.0:
			for slot in state.slots.size():
				_release(slot)
			sweep_u = 0.0 if sweep_again else -1.0
			sweep_again = false

	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["life"] += delta
		p["vel"] += Vector2(0, 1900) * delta
		p["pos"] += p["vel"] * delta
		p["rot"] += p["spin"] * delta
		if p["life"] > 0.9:
			particles.remove_at(i)
	for i in range(popups.size() - 1, -1, -1):
		var u: Dictionary = popups[i]
		u["life"] += delta
		u["pos"] += Vector2(0, -70) * delta
		if u["life"] > 1.1:
			popups.remove_at(i)


## Lets the vacuum's waiting events for a slot run.
func _release(slot: int) -> void:
	var changed := false
	for ev: Dictionary in events[slot]:
		if ev["type"] != "land" and not ev["ready"]:
			ev["ready"] = true
			changed = true
	if changed:
		_pump(slot)


# ---------------------------------------------------------------- geometry

func _slot_angle(slot: float) -> float:
	# Always measured from the rules' own front slot, so the slot the next piece
	# will drop into is the one drawn at the drop position, whatever the slot count.
	return PI / 2.0 + (slot - (state.front + spin)) * TAU / view_slots


func _slot_yaw(slot: int) -> float:
	return _slot_angle(slot) - PI / 2.0


func _slot_pos(slot: int) -> Vector2:
	var a := _slot_angle(slot)
	return CENTER + Vector2(cos(a) * R_SLOT, sin(a) * R_SLOT * K)


func _vacuum_angle() -> float:
	return VACUUM_PARK - maxf(sweep_u, 0.0) * TAU


func _vacuum_pos() -> Vector2:
	var a := _vacuum_angle()
	# On the faceted plate the vacuum runs along the outside of each side. It is still
	# placed by angle, so it passes every slot at the same moment as on the round plate.
	var r := _rim_radius(a) + (34.0 if look_facets else 8.0)
	return CENTER + Vector2(cos(a) * r, sin(a) * r * K)


## The top of a slot's stack: the plate, or the newest piece in a well.
func _stack_top(slot: int) -> Vector2:
	var pos := _slot_pos(slot)
	if look_wells and not state.is_bin(slot):
		pos.y -= PIECE_H * maxi(vis[slot]["pieces"].size() - 1, 0)
	return pos


## Corner radius of the faceted plate. The sides stay the same distance from the
## centre whatever the slot count, so the sockets always fit.
func _facet_radius() -> float:
	return FACET_APOTHEM / cos(PI / view_slots)


## The faceted plate's corners: side k (corner k to k + 1) belongs to slot k.
## While the board is gaining a slot the new side grows from nothing.
func _facet_pts(center: Vector2, grow: float = 0.0, scale_by: float = 1.0) -> PackedVector2Array:
	var r := (_facet_radius() + grow) * scale_by
	var pts := PackedVector2Array()
	for k in state.slots.size():
		var a := _slot_angle(k - 0.5)
		var pt := center + Vector2(cos(a) * r, sin(a) * r * K)
		if k > 0 and pt.distance_to(pts[0]) < 2.0:
			continue
		pts.append(pt)
	return pts


## Distance from the centre to the plate's edge in the direction a, before the squash.
func _rim_radius(a: float) -> float:
	if not look_facets:
		return R_RIM
	var r := _facet_radius()
	var n := state.slots.size()
	var dir := Vector2.from_angle(a)
	for k in n:
		var p := Vector2.from_angle(_slot_angle(k - 0.5)) * r
		var e := Vector2.from_angle(_slot_angle((k + 0.5) if k < n - 1 else -0.5)) * r - p
		var den := dir.cross(e)
		if absf(den) < 0.0001:
			continue
		var t := p.cross(e) / den
		var s := p.cross(dir) / den
		if t > 0.0 and s >= -0.001 and s <= 1.001:
			return t
	return r


## The plate's outline at a share of its size: an ellipse, or the faceted polygon.
func _plate_ring(scale_by: float) -> PackedVector2Array:
	if not look_facets:
		return _ellipse(CENTER, R_RIM * scale_by)
	var pts := _facet_pts(CENTER, 0.0, scale_by)
	pts.append(pts[0])
	return pts


func _piece_colour(piece: Dictionary) -> Color:
	return PIECE_COLS[int(piece["colour"]) % PIECE_COLS.size()]


func _queue_pos(i: float) -> Vector2:
	var places := maxi(state.queue_capacity() - 1, 1)
	var spacing := minf(QUEUE_SPACING, (EMITTER.x - 130.0 - QUEUE_LEAD.x) / places)
	return QUEUE_LEAD + Vector2(spacing * i, 0)


func _outline(center: Vector2, shape: int, yaw: float, size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for pt in PrismScript.footprint(shape):
		var q := pt.rotated(yaw) * size
		pts.append(center + Vector2(q.x, q.y * K))
	pts.append(pts[0])
	return pts


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var offset := Vector2.ZERO
	if shake > 0.0:
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 40.0
	draw_set_transform(offset)
	_draw_hud()
	_draw_queue()

	# Back to front. Stacks hang below the plate, so they go down before it.
	var order: Array = []
	for i in state.slots.size():
		order.append({"y": _slot_pos(i).y, "slot": i})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["y"] < b["y"])
	_draw_base()
	for item: Dictionary in order:
		_draw_column(item["slot"])
	_draw_platter()
	var vac_pos := _vacuum_pos()
	order.append({"y": vac_pos.y, "slot": -1})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["y"] < b["y"])
	for item: Dictionary in order:
		if item["slot"] == -1:
			_draw_vacuum(vac_pos)
		else:
			_draw_top_piece(item["slot"])

	for p: Dictionary in particles:
		var a := clampf(1.0 - p["life"] / 0.9, 0.0, 1.0)
		var col := COL_DEAD if p["dead"] else _piece_colour(p["piece"])
		if p.get("bin", false):
			col = COL_BINNED
		draw_set_transform(p["pos"] + offset, p["rot"])
		PrismScript.draw(self, Vector2.ZERO, p["piece"]["shape"], p["yaw"], PIECE_SIZE, PIECE_H, col, a)
	for f: Dictionary in flights:
		var t := ease(clampf(f["t"], 0.0, 1.0), 1.6)
		var target := _slot_pos(f["slot"])
		if look_wells and not state.is_bin(f["slot"]):
			target.y -= PIECE_H * (vis[f["slot"]]["pieces"].size() + WELL_DROP)
		elif not vis[f["slot"]]["pieces"].is_empty() and not state.is_bin(f["slot"]):
			target.y -= PIECE_H
		var pos := QUEUE_LEAD.lerp(target, t) + Vector2(0, -sin(PI * t) * 90.0)
		draw_set_transform(pos + offset, (1.0 - t) * -1.1)
		PrismScript.draw(self, Vector2.ZERO, f["piece"]["shape"], _slot_yaw(f["slot"]) * t, PIECE_SIZE, PIECE_H, _piece_colour(f["piece"]))
	draw_set_transform(offset)

	for u: Dictionary in popups:
		var a := clampf(1.2 - u["life"], 0.0, 1.0)
		var c: Color = u["col"]
		_text(u["pos"], u["text"], int(44 * u["scale"]), Color(c.r, c.g, c.b, a), true)

	_draw_effects()
	if screen != "menu":
		_draw_hint()
	if state.over:
		_draw_game_over()
	if screen == "menu":
		_draw_menu()
	if settings_open:
		_draw_settings()


func _ellipse(center: Vector2, rx: float, from: float = 0.0, to: float = TAU, steps: int = 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var a := lerpf(from, to, float(i) / steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * rx * K))
	return pts


## How far a stack still has to sink after a landing: 1 just landed, 0 settled.
func _sink(slot: int) -> float:
	var push: float = vis[slot]["push"]
	return push * push


## Everything under the plate: pedestal, base ring, struts and the vacuum's dock.
func _draw_base() -> void:
	var grey := Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.75)
	var rim_y := R_RIM * K
	# Pedestal: a dark column that fades out below the plate.
	var top_col := COL_PEDESTAL
	var fade := Color(top_col.r, top_col.g, top_col.b, 0.0)
	draw_polygon(PackedVector2Array([CENTER + Vector2(-78, rim_y), CENTER + Vector2(78, rim_y), CENTER + Vector2(78, rim_y + 520), CENTER + Vector2(-78, rim_y + 520)]),
		PackedColorArray([top_col, top_col, fade, fade]))
	# Outer base ring with its side tab, struts and the vacuum's dock.
	var base_c := CENTER + Vector2(0, RIM_THICKNESS + 34)
	if look_facets:
		var ring := _facet_pts(base_c, 62.0)
		ring.append(ring[0])
		draw_polyline(ring, grey, 4.0, true)
	else:
		draw_polyline(_ellipse(base_c, R_RIM + 62), grey, 4.0, true)
		draw_polyline(_ellipse(base_c + Vector2(0, 10), R_RIM + 62, 0.12, PI - 0.12), Color(grey.r, grey.g, grey.b, 0.3), 3.0, true)
	for side: float in [-1.0, 1.0]:
		var a := CENTER + Vector2(side * 150, rim_y + RIM_THICKNESS - 6)
		var b := CENTER + Vector2(side * 96, rim_y + RIM_THICKNESS + 64)
		draw_line(a, b, grey, 3.0, true)
		draw_line(b, b + Vector2(-side * 30, -44), Color(grey.r, grey.g, grey.b, 0.5), 3.0, true)
	draw_line(CENTER + Vector2(-96, rim_y + RIM_THICKNESS + 64), CENTER + Vector2(96, rim_y + RIM_THICKNESS + 64), grey, 3.0, true)
	if not look_facets:
		var tab := base_c + Vector2(-(R_RIM + 62), 0)
		draw_colored_polygon(PackedVector2Array([tab + Vector2(-8, -30), tab + Vector2(12, -36), tab + Vector2(14, 18), tab + Vector2(-6, 26)]), Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.8))
	var dock_r := _rim_radius(VACUUM_PARK) + (60.0 if look_facets else 34.0)
	var dock := CENTER + Vector2(cos(VACUUM_PARK) * dock_r, sin(VACUUM_PARK) * dock_r * K + RIM_THICKNESS + 30)
	var dock_pts := PackedVector2Array([dock + Vector2(-70, 6), dock + Vector2(-6, -30), dock + Vector2(74, 2), dock + Vector2(8, 42), dock + Vector2(-70, 6)])
	draw_colored_polygon(dock_pts, Color(COL_VACUUM.r, COL_VACUUM.g, COL_VACUUM.b, 0.07))
	draw_polyline(dock_pts, Color(COL_VACUUM.r, COL_VACUUM.g, COL_VACUUM.b, 0.8), 3.5, true)


## What a drop into the front slot would do, as a colour.
func _marker_col() -> Color:
	if config.show_preview and not state.over:
		match state.preview():
			"start", "grow":
				return COL_OK
			"kill", "refused":
				return COL_DEAD
			"dump":
				return COL_VACUUM
			"bin":
				return COL_BIN
	return COL_PLATTER


## The faceted plate: a polygon with one side per slot. Only the sides that face
## the camera are drawn, each shaded by how far it is turned; the front slot's
## side shows what a drop would do.
func _draw_facets() -> void:
	var top := _facet_pts(CENTER)
	var n := top.size()
	var drop := Vector2(0, RIM_THICKNESS)
	var marker := _marker_col()
	var line := Color(COL_PLATTER, 0.55)
	for k in n:
		var a := top[k]
		var b := top[(k + 1) % n]
		if b.x >= a.x - 1.0:
			continue
		var e := b - a
		var turn := e.y / Vector2(e.x, e.y / K).length()   # -1 faces right, 1 faces left
		var face := PackedVector2Array([a, b, b + drop, a + drop])
		if k == state.front and marker != COL_PLATTER:
			draw_colored_polygon(face, Color(COL_WALL.lerp(marker, 0.45), 0.9))
			draw_polyline(PackedVector2Array([a + drop, a, b, b + drop, a + drop]), Color(marker, 0.22), 16.0, true)
			draw_polyline(PackedVector2Array([a + drop, a, b, b + drop, a + drop]), marker, 4.0, true)
		else:
			draw_colored_polygon(face, Color(COL_WALL.lerp(COL_PLATTER, 0.14 + 0.09 * turn), 0.8))
			draw_line(a + drop, b + drop, line, 3.5, true)
			draw_line(a, a + drop, line, 3.5, true)
			draw_line(b, b + drop, line, 3.5, true)
	draw_colored_polygon(top, Color(COL_TOP, 0.58))
	var hub := CENTER + Vector2(0, -10)
	for pt in top:
		draw_line(hub.lerp(pt, 0.16), pt, Color(COL_PLATTER, 0.10), 2.0, true)
	var closed := top.duplicate()
	closed.append(top[0])
	var rim := COL_PLATTER.lerp(rim_col, rim_flash)
	draw_polyline(closed, Color(rim, 0.10 + 0.25 * rim_flash), 20.0 + 26.0 * rim_flash, true)
	draw_polyline(closed, Color(rim, 0.18 + 0.3 * rim_flash), 11.0, true)
	draw_polyline(closed, rim, 5.0 + 4.0 * rim_flash, true)
	draw_polyline(_plate_ring(1.0 - 16.0 / _facet_radius()), Color(COL_PLATTER, 0.16), 2.0, true)
	if marker != COL_PLATTER and state.front < n:
		# The lit side's top edge, over the rim line.
		var a := top[state.front]
		var b := top[(state.front + 1) % n]
		if b.x < a.x - 1.0:
			draw_line(a, b, marker, 5.0, true)


func _draw_platter() -> void:
	var rim_y := R_RIM * K
	if look_facets:
		_draw_facets()
	else:
		# The plate: a thick disc. Wall and top are see-through so stacks below show.
		var lower := _ellipse(CENTER + Vector2(0, RIM_THICKNESS), R_RIM, 0.0, PI)
		var wall := _ellipse(CENTER, R_RIM, 0.0, PI)
		var rev := lower.duplicate()
		rev.reverse()
		draw_colored_polygon(wall + rev, Color(COL_WALL, 0.72))
		draw_polyline(lower, Color(COL_PLATTER.r, COL_PLATTER.g, COL_PLATTER.b, 0.55), 3.5, true)
		draw_line(CENTER + Vector2(-R_RIM, 0), CENTER + Vector2(-R_RIM, RIM_THICKNESS), Color(COL_PLATTER.r, COL_PLATTER.g, COL_PLATTER.b, 0.55), 3.5, true)
		draw_line(CENTER + Vector2(R_RIM, 0), CENTER + Vector2(R_RIM, RIM_THICKNESS), Color(COL_PLATTER.r, COL_PLATTER.g, COL_PLATTER.b, 0.55), 3.5, true)
		var top := _ellipse(CENTER, R_RIM)
		draw_colored_polygon(top, Color(COL_TOP, 0.58))
		var rim := COL_PLATTER.lerp(rim_col, rim_flash)
		draw_polyline(top, Color(rim.r, rim.g, rim.b, 0.10 + 0.25 * rim_flash), 20.0 + 26.0 * rim_flash, true)
		draw_polyline(top, Color(rim.r, rim.g, rim.b, 0.18 + 0.3 * rim_flash), 11.0, true)
		draw_polyline(top, rim, 5.0 + 4.0 * rim_flash, true)
		draw_polyline(_ellipse(CENTER, R_RIM - 16.0), Color(COL_PLATTER.r, COL_PLATTER.g, COL_PLATTER.b, 0.16), 2.0, true)
	# Hub: a short raised cylinder in the middle.
	var hub := CENTER + Vector2(0, -10)
	draw_colored_polygon(_ellipse(hub, 66.0), Color(COL_WALL, 0.9))
	draw_polyline(_ellipse(CENTER, 66.0, 0.0, PI), Color(COL_PLATTER.r, COL_PLATTER.g, COL_PLATTER.b, 0.5), 3.0, true)
	draw_polyline(_ellipse(hub, 66.0), COL_PLATTER, 4.0, true)
	draw_polyline(_ellipse(CENTER + Vector2(0, 6), 110.0, -0.2, 1.3), Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.45), 2.0, true)

	# Sockets: each slot shows the one shape it takes. The lead piece's home pulses.
	var lead_shape := -1
	var lead_col := COL_OK
	if not state.queue.is_empty() and not state.over and config.show_preview:
		lead_shape = state.queue[0]["shape"]
		lead_col = _piece_colour(state.queue[0])
	for i in state.slots.size():
		var slot: Dictionary = state.slots[i]
		var pos := _slot_pos(i)
		if state.is_bin(i):
			_draw_bin(i, pos, lead_shape != -1 and state.home_of(lead_shape) == -1)
			continue
		var pts := _outline(pos, slot["shape"], _slot_yaw(i), PIECE_SIZE * 1.2)
		if slot["dead"]:
			draw_polyline(pts, Color(COL_DEAD.r, COL_DEAD.g, COL_DEAD.b, 0.8), 3.0, true)
		elif slot["shape"] == lead_shape:
			var pulse := 0.5 + 0.5 * sin(clock * 7.0)
			draw_polyline(pts, Color(lead_col.r, lead_col.g, lead_col.b, 0.2 + 0.25 * pulse), 16.0, true)
			draw_polyline(pts, lead_col, 5.0, true)
		else:
			draw_polyline(pts, Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.95), 2.5, true)
		# Slot number on the rim, as on the reference plate.
		var a := _slot_angle(i)
		if sin(a) > (0.15 if look_facets else -0.2):
			var rim_r := _rim_radius(a) - 2.0
			var at := CENTER + Vector2(cos(a) * rim_r, sin(a) * rim_r * K + RIM_THICKNESS * 0.5 + 12.0)
			_text(at, str(int(slot["shape"]) + 1), 26, Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, 0.35 + 0.5 * maxf(sin(a), 0.0)), true)

	# Front marker, coloured by what a drop would do. On the faceted plate the
	# front side carries the colour instead.
	if look_facets:
		return
	var front_pos := CENTER + Vector2(0, R_SLOT * K)
	var marker := _marker_col()
	draw_polyline(_ellipse(front_pos, PIECE_SIZE * 1.8), Color(marker.r, marker.g, marker.b, 0.2), 14.0, true)
	draw_polyline(_ellipse(front_pos, PIECE_SIZE * 1.8), marker, 3.5, true)


## The cage under a slot and the older pieces of its stack hanging inside it.
func _draw_column(slot: int) -> void:
	var v: Dictionary = vis[slot]
	var pieces: Array = v["pieces"]
	var count := pieces.size()
	var pos := _slot_pos(slot)
	var yaw := _slot_yaw(slot)
	var bin := state.is_bin(slot)
	if look_wells and not bin:
		return   # stacks stand in wells above the plate: see _draw_well
	# Rails: the outermost edges of the socket, dropped to the depth of a full stack.
	var depth_px := PIECE_H * (config.bin_cap if bin else config.stack_cap - 1)
	var foot := _outline(pos, PrismScript.CIRCLE if bin else int(state.slots[slot]["shape"]), yaw, PIECE_SIZE * (1.3 if bin else 1.04))
	var left := foot[0]
	var right := foot[0]
	for pt in foot:
		if pt.x < left.x:
			left = pt
		if pt.x > right.x:
			right = pt
	var rail := Color(COL_BIN.r, COL_BIN.g, COL_BIN.b, 0.3) if bin else Color(COL_UNDER.r, COL_UNDER.g, COL_UNDER.b, 0.22)
	draw_line(left, left + Vector2(0, depth_px), rail, 2.0, true)
	draw_line(right, right + Vector2(0, depth_px), rail, 2.0, true)
	var bottom := PackedVector2Array()
	for pt in foot:
		bottom.append(pt + Vector2(0, depth_px))
	draw_polyline(bottom, rail, 2.0, true)
	if bin:
		# Everything in the bin is below the plate: a new piece drops straight through.
		var fall := ease(float(v.get("grind", 0.0)), 0.6)
		for i in count:
			var binned: Dictionary = pieces[i]
			PrismScript.draw(self, pos + Vector2(0, PIECE_H * (count - i - fall)), binned["shape"], yaw, PIECE_SIZE, PIECE_H, COL_BINNED, 0.85)
		return
	if count < 2:
		return
	var sink := _sink(slot)
	# While a new piece is pressing the stack down, the old top is drawn with it above the plate.
	var below := count - 1 if sink <= 0.0 else count - 2
	for i in below:
		var depth := count - 1 - i
		var piece: Dictionary = pieces[i]
		var col := COL_DEAD if v["dead"] else _piece_colour(piece)
		var base := pos + Vector2(0, PIECE_H * (depth - sink))
		PrismScript.draw(self, base, piece["shape"], yaw, PIECE_SIZE, PIECE_H, col, 0.92)
		if not v["dead"]:
			_text(base + Vector2(0, -PIECE_H * 0.5 + 12), str(count), 28, Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, 0.8), true)


## The newest piece lands on top of the stack, then presses it down through the plate.
func _draw_top_piece(slot: int) -> void:
	var v: Dictionary = vis[slot]
	var pieces: Array = v["pieces"]
	if state.is_bin(slot):
		var at := _slot_pos(slot)
		var full: bool = pieces.size() >= config.bin_cap
		var grind: float = v.get("grind", 0.0)
		if grind > 0.0:
			# The piece sits in the mouth, shudders, and is chewed down into the hole,
			# losing its colour as it goes. Its remains come out grey underneath.
			var piece: Dictionary = v["grind_piece"]
			var left := ease(grind, 0.6)
			var jitter := Vector2(sin(clock * 90.0) * 7.0 * grind, 0.0)
			var chew_col := _piece_colour(piece).lerp(COL_BINNED, 1.0 - grind).lerp(Color.WHITE, 0.35 * grind)
			var squash := 1.0 + 0.12 * sin(clock * 60.0) * grind
			PrismScript.draw(self, at + jitter, piece["shape"], _slot_yaw(slot) + sin(clock * 45.0) * 0.12 * grind,
				PIECE_SIZE * squash, maxf(PIECE_H * left, 3.0), chew_col)
		# The label steps aside while a piece is in the mouth.
		var label_a := 1.0 - clampf(grind * 3.0, 0.0, 1.0)
		var label_col := COL_DEAD if full else COL_BIN
		label_col.a = label_a
		_text(at + Vector2(0, -44), "BIN", 34, label_col, true)
		_text(at + Vector2(0, -8), "%d/%d" % [pieces.size(), config.bin_cap], 24, label_col, true)
		return
	if look_wells:
		_draw_well(slot)
	if pieces.is_empty():
		return
	var count := pieces.size()
	var pos := _slot_pos(slot)
	var yaw := _slot_yaw(slot)
	var sink := _sink(slot) if count > 1 or look_wells else 0.0
	if sink > 0.0 and not look_wells:
		var under: Dictionary = pieces[count - 2]
		var under_col := COL_DEAD if v["dead"] else _piece_colour(under)
		PrismScript.draw(self, pos + Vector2(0, PIECE_H * (1.0 - sink)), under["shape"], yaw, PIECE_SIZE, PIECE_H, under_col, lerpf(0.92, 1.0, sink))
	var piece: Dictionary = pieces[count - 1]
	var base := pos + Vector2(0, -PIECE_H * sink)
	if look_wells:
		# In a well nothing is pushed down: the new piece falls the last bit onto the stack.
		base = pos + Vector2(0, -PIECE_H * (count - 1 + WELL_DROP * sink))
	var col := COL_DEAD if v["dead"] else _piece_colour(piece)
	col = col.lerp(Color.WHITE, float(v["flash"]) * 0.6)
	PrismScript.draw(self, base, piece["shape"], yaw, PIECE_SIZE, PIECE_H, col)
	if v["dead"] and state.bin_index() != -1:
		# Blocked, not full: it takes nothing until the vacuum clears it.
		_text(base + Vector2(0, -PIECE_H * 0.5 + 10), "BLOCKED", 22, COL_TEXT, true)
	elif v["dead"]:
		_text(base + Vector2(0, -PIECE_H * 0.5 + 12), "%d/%d" % [count, config.stack_cap], 28, COL_TEXT, true)
	else:
		_text(base + Vector2(0, -PIECE_H * 0.5 + 12), str(count), 32, COL_TEXT, true)
		var tally := base + Vector2(0, -PIECE_H - 34)
		if look_wells:
			tally = pos + Vector2(0, -PIECE_H * config.stack_cap - PIECE_SIZE * K - 18)
		_text(tally, "%d/%d" % [count, config.stack_cap], 24, col, true)
		if state.colours_active():
			# Colour pips, so colour never rests on hue alone.
			var pips := int(piece["colour"]) + 1
			for d in pips:
				draw_circle(base + Vector2((d - (pips - 1) / 2.0) * 18.0, -PIECE_H - 12), 5.0, col)


## A glass well: a tube the shape of the socket, a full stack tall, with a mark at
## each piece height, and every piece of the stack but the newest standing in it.
func _draw_well(slot: int) -> void:
	var v: Dictionary = vis[slot]
	var pieces: Array = v["pieces"]
	var count := pieces.size()
	var pos := _slot_pos(slot)
	var yaw := _slot_yaw(slot)
	var cap: int = config.stack_cap
	var tall := Vector2(0, -PIECE_H * cap)
	var foot := _outline(pos, int(state.slots[slot]["shape"]), yaw, PIECE_SIZE * 1.1)
	var left := foot[0]
	var right := foot[0]
	for pt in foot:
		if pt.x < left.x:
			left = pt
		if pt.x > right.x:
			right = pt
	var glass := COL_DEAD if v["dead"] else COL_UNDER
	draw_colored_polygon(PackedVector2Array([left, right, right + tall, left + tall]), Color(glass, 0.05))
	var mouth := PackedVector2Array()
	for pt in foot:
		mouth.append(pt + tall)
	draw_polyline(mouth, Color(glass, 0.5), 2.0, true)
	draw_line(left, left + tall, Color(glass, 0.38), 2.0, true)
	draw_line(right, right + tall, Color(glass, 0.38), 2.0, true)
	for mark in range(1, cap):
		var up := Vector2(0, -PIECE_H * mark)
		var lit := Color(glass, 0.85 if mark <= count else 0.3)
		draw_line(left + up, left + up + Vector2(14, 0), lit, 2.0, true)
		draw_line(right + up, right + up + Vector2(-14, 0), lit, 2.0, true)
	for i in count - 1:
		var piece: Dictionary = pieces[i]
		var col := COL_DEAD if v["dead"] else _piece_colour(piece)
		PrismScript.draw(self, pos + Vector2(0, -PIECE_H * i), piece["shape"], yaw, PIECE_SIZE, PIECE_H, col, 0.92)


## The bin: a round white hole with a broken ring and a cross. No socket looks like it.
func _draw_bin(slot: int, pos: Vector2, wanted: bool) -> void:
	var yaw := _slot_yaw(slot)
	var r := PIECE_SIZE * 1.3
	var full: bool = state.slots[slot]["pieces"].size() >= config.bin_cap
	var col := COL_DEAD if full else COL_BIN
	var spin: float = vis[slot].get("spin", 0.0)
	var chewing: float = vis[slot].get("grind", 0.0)
	draw_colored_polygon(_ellipse(pos, r), Color(COL_HOLE, 0.75))
	if chewing > 0.0:
		# The ring glows and spins while the bin chews.
		draw_polyline(_ellipse(pos, r), Color(col.r, col.g, col.b, 0.35 * chewing), 30.0, true)
	if wanted and not full:
		# The lead piece has no socket: the bin is where it goes.
		var pulse := 0.5 + 0.5 * sin(clock * 7.0)
		draw_polyline(_ellipse(pos, r), Color(col.r, col.g, col.b, 0.2 + 0.3 * pulse), 22.0, true)
	draw_polyline(_ellipse(pos, r), Color(col.r, col.g, col.b, 0.35), 2.0, true)
	var segments := 12
	for k in segments:
		if k % 2 == 0:
			var from := yaw + spin + TAU * k / segments
			draw_polyline(_ellipse(pos, r, from, from + TAU / segments, 8), col, 8.0, true)
	draw_polyline(_ellipse(pos, r * 0.72), Color(col.r, col.g, col.b, 0.45), 2.5, true)
	for arm: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		var q := (arm * r * 0.36).rotated(yaw)
		var offset := Vector2(q.x, q.y * K)
		draw_line(pos - offset + Vector2(0, 18), pos + offset + Vector2(0, 18), Color(col.r, col.g, col.b, 0.7), 5.0, true)


func _draw_vacuum(pos: Vector2) -> void:
	var angle := _vacuum_angle()
	var active := sweep_u >= 0.0
	var col := COL_VACUUM if active else Color(COL_VACUUM.r, COL_VACUUM.g, COL_VACUUM.b, 0.55)
	var yaw := angle - PI / 2.0
	if look_facets:
		# Lie along the side it is passing; the turn is spread over a corner.
		var before := Vector2.from_angle(angle - 0.09) * _rim_radius(angle - 0.09)
		var after := Vector2.from_angle(angle + 0.09) * _rim_radius(angle + 0.09)
		yaw = (after - before).angle()
	PrismScript.draw(self, pos, PrismScript.RECTANGLE, yaw, 50.0, 36.0, COL_VACUUM, 1.0 if active else 0.55)
	var out := Vector2(cos(angle), sin(angle) * K) * 80.0
	_text(pos + out + Vector2(0, 8), "VACUUM", 22, col, true)


func _draw_queue() -> void:
	var count := state.queue.size()
	var capacity := state.queue_capacity()
	var danger := count >= capacity - 1
	_text(Vector2(60, 400), "QUEUE %d/%d" % [count, capacity], 22, COL_DEAD if danger else COL_DIM)
	for i in capacity:
		var cell := _queue_pos(i)
		var c := COL_DEAD if danger else COL_DIM
		draw_polyline(_ellipse(cell + Vector2(0, 6), 62.0 if i == 0 else 46.0), Color(c.r, c.g, c.b, 0.4), 2.0, true)
	_text(QUEUE_LEAD + Vector2(0, 62), "NEXT", 20, COL_DIM, true)
	# Launch pad: the piece that arrives next waits here while a ring counts down,
	# then flies to its place in the queue.
	var pad := EMITTER + Vector2(0, 6)
	if not state.over and not state.incoming.is_empty():
		var progress := clampf(state.arrival_timer / state.arrival_interval(), 0.0, 1.0)
		var ring := COL_DEAD if danger else COL_PLATTER
		# The piece rises into view from the pad upward and only gains its colour at
		# the end, so what it is stays a guess until the ring is nearly complete.
		var waiting: Dictionary = state.incoming
		var reveal := clampf(progress / 0.9, 0.0, 1.0)
		var size := PIECE_SIZE * 0.62
		var height := PIECE_H * 0.62
		var base := EMITTER + Vector2(0, 10)
		var tint := COL_DIM.lerp(_piece_colour(waiting), pow(reveal, 4.0))
		PrismScript.draw(self, base, waiting["shape"], 0.0, size, height, tint, 0.55 + 0.45 * reveal)
		var bottom := base.y + size * K * 1.15
		var top := base.y - height - size * K * 1.15
		var line_y := lerpf(bottom, top, reveal)
		if reveal < 1.0:
			draw_rect(Rect2(base.x - 84.0, top - 14.0, 168.0, line_y - (top - 14.0)), COL_BG)
			draw_line(Vector2(base.x - 70.0, line_y), Vector2(base.x + 70.0, line_y), Color(ring.r, ring.g, ring.b, 0.3), 9.0, true)
			draw_line(Vector2(base.x - 70.0, line_y), Vector2(base.x + 70.0, line_y), ring, 2.5, true)
		draw_polyline(_ellipse(pad, 76.0), Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.55), 3.0, true)
		var arc := _ellipse(pad, 76.0, -PI / 2.0, -PI / 2.0 + TAU * progress)
		if arc.size() >= 2 and progress > 0.01:
			draw_polyline(arc, Color(ring.r, ring.g, ring.b, 0.25), 14.0, true)
			draw_polyline(arc, ring, 5.0, true)
	else:
		draw_polyline(_ellipse(pad, 76.0), Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.55), 3.0, true)
	_text(EMITTER + Vector2(0, 62), "INCOMING", 20, COL_DIM, true)
	for i in count:
		var piece: Dictionary = state.queue[i]
		var pos := _queue_pos(i + queue_slide)
		var a := 1.0
		if i == count - 1 and arrive_anim > 0.0:
			pos = pos.lerp(EMITTER, arrive_anim)
			a = 1.0 - arrive_anim * 0.6
		var lead_amount := clampf(1.0 - (i + queue_slide), 0.0, 1.0)
		var s := lerpf(0.62, 0.9, lead_amount)
		PrismScript.draw(self, pos, piece["shape"], 0.0, PIECE_SIZE * s, PIECE_H * s, _piece_colour(piece), a)


func _draw_hud() -> void:
	# Label blocks in the reference style: a coloured rule, a caption, a big value.
	draw_line(Vector2(60, 86), Vector2(200, 86), COL_PLATTER, 3.0)
	_text(Vector2(60, 132), "STACKTABLE", 30, COL_TEXT)
	_text(Vector2(60, 168), "stack 5 to call the vacuum", 22, COL_DIM)
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	_text(Vector2(1020, 1890), ("v%s  " % version if version != "" else "") + BUILD, 20, Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.6), false, true)
	draw_rect(SETTINGS_BTN, Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.7), false, 2.0)
	_text(SETTINGS_BTN.get_center() + Vector2(0, 8), "SETTINGS", 22, COL_DIM, true)
	draw_line(Vector2(60, 214), Vector2(260, 214), COL_OK, 3.0)
	_text(Vector2(60, 256), "SCORE", 24, COL_DIM)
	_text(Vector2(60, 330), _commas(int(round(shown_score))), 70 + int(22.0 * score_punch), COL_OK.lerp(Color.WHITE, score_punch * 0.6))
	if best_score > 0:
		_text(Vector2(1020, 300), "best: level %d  %s" % [best_level, _short(best_score)], 22, COL_DIM, false, true)
	var level_col := COL_PLATTER.lerp(COL_VACUUM, level_flash)
	_text(Vector2(1020, 132), "LEVEL", 30, COL_TEXT, false, true)
	_text(Vector2(1020, 204), "x%d" % state.level, 62 + int(12 * level_flash), level_col, false, true)
	_text(Vector2(1020, 248), "every %.2fs" % state.arrival_interval(), 22, COL_DIM, false, true)


## One line that says what to do right now.
func _draw_hint() -> void:
	if not config.show_hints or state.over or not milestone.is_empty():
		return
	var line := ""
	var col := COL_TEXT
	var homeless := not state.queue.is_empty() and state.home_of(state.queue[0]["shape"]) == -1
	var has_bin := state.bin_index() != -1
	var socket_blocked := homeless and int(state.queue[0]["shape"]) < state.socket_count()
	if socket_blocked and has_bin and state.bin_has_room():
		line = "ITS SOCKET IS BLOCKED.  BIN IT, OR FINISH A STACK"
		col = COL_DEAD
	elif homeless and has_bin and state.bin_has_room():
		line = "NO SOCKET FOR THIS ONE.  DROP IT IN THE BIN"
		col = COL_BIN
	elif homeless and has_bin:
		line = "BIN IS FULL.  THIS ONE WILL BLOCK A SOCKET"
		col = COL_DEAD
	elif homeless and state.has_dump_room():
		line = "NO SOCKET FOR THIS ONE.  DROP IT ON THE PINK PILE"
		col = COL_VACUUM
	elif homeless:
		line = "NO SOCKET FOR THIS ONE.  WASTE A SLOT"
		col = COL_DEAD
	elif state.level <= 2 and state.stats["drops"] < 3:
		line = "TURN THE MATCHING SOCKET TO THE FRONT, THEN DROP"
	elif state.level <= 2:
		line = "STACK 5 OF A SHAPE TO CALL THE VACUUM"
	elif state.level == config.colours_from_level:
		line = "5 OF ONE COLOUR IS A FLUSH: TRIPLE POINTS"
	if line != "":
		_text(Vector2(540, 1680), line, 30, col, true)
	if not has_dropped:
		_text(Vector2(540, 1750), "LEFT / RIGHT OR DRAG TO TURN.  SPACE OR RELEASE TO DROP", 24, COL_DIM, true)


## Shockwaves, sparks, the bonus banner and a brief screen flash.
func _draw_effects() -> void:
	for ring: Dictionary in rings:
		if ring["life"] < 0.0:
			continue
		var u: float = ring["life"] / 0.75
		var c: Color = ring["col"]
		var pts := _plate_ring(0.25 + 1.25 * ease(u, 0.4))
		draw_polyline(pts, Color(c.r, c.g, c.b, 0.25 * (1.0 - u)), 26.0, true)
		draw_polyline(pts, Color(c.r, c.g, c.b, 1.0 - u), 6.0, true)
	for sp: Dictionary in sparks:
		var a := 1.0 - float(sp["life"]) / 0.7
		var c: Color = sp["col"]
		draw_line(sp["pos"], sp["pos"] - sp["vel"] * 0.035, Color(c.r, c.g, c.b, a), 4.0, true)
	if not banners.is_empty():
		var banner: Dictionary = banners[banners.size() - 1]
		_draw_banner(banner, 690.0 - 40.0 * banner["lines"].size())
	if not milestone.is_empty():
		_draw_banner(milestone, 1400.0)
	if screen_flash > 0.0:
		draw_rect(FULL, Color(rim_col.r, rim_col.g, rim_col.b, 0.16 * screen_flash))


func _draw_game_over() -> void:
	draw_rect(FULL, Color(COL_BG.r, COL_BG.g, COL_BG.b, 0.92))
	_text(Vector2(540, 820), "QUEUE OVERFLOW", 64, COL_DEAD, true)
	# The level is the headline; the score sits under it in a form short enough to say.
	_text(Vector2(540, 960), "LEVEL %d" % state.level, 130, COL_TEXT, true)
	_text(Vector2(540, 1040), "%s points" % _short(state.score), 44, COL_OK, true)
	if new_best:
		_text(Vector2(540, 700), "NEW BEST", 54, COL_FLUSH, true)
	elif best_score > 0:
		_text(Vector2(540, 1150), "best: level %d   %s points" % [best_level, _short(best_score)], 28, COL_DIM, true)
	var s := state.stats
	_text(Vector2(540, 1100), "%d stacks   chain x%d   %d clean   %d rescues" % [s["hands"], s["best_chain"], s["clean_sweeps"], s["rescues"]], 26, COL_DIM, true)
	_text(Vector2(540, 620), MODE_NAMES[0 if config.bin_slot else 1], 30, COL_DIM, true)
	if over_time > 0.8:
		_text(Vector2(540, 1230), "TAP OR PRESS DROP TO PLAY AGAIN", 30, COL_TEXT, true)
		draw_rect(OVER_MENU_BTN, COL_DIM, false, 2.0)
		_text(OVER_MENU_BTN.get_center() + Vector2(0, 10), "MENU", 28, COL_DIM, true)


## Lines punch in one after another; a points total counts up underneath.
func _draw_banner(banner: Dictionary, top: float) -> void:
	var life: float = banner["life"]
	var fade := clampf((2.1 - life) / 0.4, 0.0, 1.0)
	var lines: Array = banner["lines"]
	var y := top
	for i in lines.size():
		var line: Dictionary = lines[i]
		var t := life - 0.13 * i
		var small: bool = line.get("small", false)
		y += 46.0 if small else 82.0
		if t < 0.0:
			continue
		var punch := 1.0 + 1.3 * pow(maxf(0.0, 1.0 - t / 0.2), 2.0)
		var c: Color = line["col"]
		var size := int((30.0 if small else 62.0) * punch)
		if not small:
			_text(Vector2(540, y) + Vector2(0, 4), line["text"], size, Color(c.r, c.g, c.b, 0.25 * fade), true)
		_text(Vector2(540, y), line["text"], size, Color(c.r, c.g, c.b, fade), true)
	var total_t := life - 0.13 * lines.size() - 0.1
	if banner["points"] > 0 and total_t >= 0.0:
		var grow := 1.0 + 0.9 * pow(maxf(0.0, 1.0 - total_t / 0.25), 2.0)
		var shown := int(float(banner["points"]) * clampf(total_t / 0.45, 0.0, 1.0))
		_text(Vector2(540, y + 110.0), "+%s" % _commas(shown), int(96.0 * grow), Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, fade), true)


## Main screen, drawn over the idle turntable.
func _draw_menu() -> void:
	draw_rect(FULL, Color(COL_BG.r, COL_BG.g, COL_BG.b, 0.88 - 0.6 * ease(look_peek, 0.5)))
	draw_line(Vector2(340, 420), Vector2(740, 420), COL_PLATTER, 4.0)
	_text(Vector2(540, 540), "STACKTABLE", 110, COL_TEXT, true)
	_text(Vector2(540, 610), "stack 5 of a shape to call the vacuum", 28, COL_DIM, true)
	for i in MODE_BTNS.size():
		var rect := MODE_BTNS[i]
		var on := i == menu_sel
		var col := COL_OK if i == 0 else COL_DEAD
		draw_rect(rect, Color(col.r, col.g, col.b, 0.14 if on else 0.05))
		draw_rect(rect, Color(col.r, col.g, col.b, 1.0 if on else 0.55), false, 5.0 if on else 2.5)
		_text(Vector2(540, rect.position.y + 105), MODE_NAMES[i], 76, col, true)
		_text(Vector2(540, rect.position.y + 160), MODE_LINES[i], 26, COL_TEXT, true)
		var best: Array = bests["easy" if i == 0 else "hard"]
		if best[0] > 0:
			_text(Vector2(540, rect.position.y + 210), "best: level %d   %s points" % [best[1], _short(best[0])], 24, COL_DIM, true)
	# Look: tap to step through; the board behind shows through for a moment.
	var def: Dictionary = LOOKS[look]
	draw_rect(LOOK_BTN, Color(COL_PLATTER, 0.07))
	draw_rect(LOOK_BTN, Color(COL_PLATTER, 0.8), false, 2.5)
	_text(Vector2(540, LOOK_BTN.position.y + 44), "LOOK  %d / %d" % [look + 1, LOOKS.size()], 22, COL_DIM, true)
	_text(Vector2(540, LOOK_BTN.position.y + 100), def["name"], 48, COL_TEXT, true)
	_text(Vector2(540, LOOK_BTN.position.y + 140), def["line"], 24, COL_DIM, true)
	_text(Vector2(LOOK_BTN.position.x + 60, LOOK_BTN.position.y + 104), "<", 56, COL_PLATTER, true)
	_text(Vector2(LOOK_BTN.end.x - 60, LOOK_BTN.position.y + 104), ">", 56, COL_PLATTER, true)
	var chips: Array[Color] = [COL_PLATTER, COL_OK, COL_DEAD, COL_VACUUM]
	chips.append_array(PIECE_COLS)
	for i in chips.size():
		draw_rect(Rect2(540 + (i - chips.size() / 2.0) * 34.0 + 4.0, LOOK_BTN.end.y + 22, 26, 10), chips[i])
	_text(Vector2(540, 1670), "TAP A MODE,  OR CHOOSE WITH LEFT / RIGHT AND PRESS DROP", 22, COL_DIM, true)
	_text(Vector2(540, 1706), "TAP LOOK,  OR UP / DOWN,  TO CHANGE HOW THE BOARD LOOKS", 22, COL_DIM, true)


func _draw_settings() -> void:
	draw_rect(FULL, Color(COL_BG.r, COL_BG.g, COL_BG.b, 0.8))
	draw_rect(PANEL, COL_PANEL)
	draw_rect(PANEL, COL_PLATTER, false, 3.0)
	_text(Vector2(540, PANEL.position.y + 80), "TEST SETTINGS", 40, COL_TEXT, true)
	_text(Vector2(540, PANEL.position.y + 160), "board gains a socket at levels", 26, COL_DIM, true)
	for i in GROW_BTNS.size():
		var on := i == grow_preset
		var col := COL_OK if on else COL_DIM
		draw_rect(GROW_BTNS[i], Color(col.r, col.g, col.b, 0.16 if on else 0.05))
		draw_rect(GROW_BTNS[i], col, false, 4.0 if on else 2.0)
		var levels: Array = GROW_PRESETS[i]
		_text(GROW_BTNS[i].get_center() + Vector2(0, 14), "%d and %d" % [levels[0], levels[1]], 40, COL_TEXT if on else COL_DIM, true)
	_text(Vector2(540, 890), "changing this restarts the run", 22, COL_DIM, true)
	var sound_col := COL_OK if sfx.enabled else COL_DIM
	draw_rect(SOUND_BTN, Color(sound_col.r, sound_col.g, sound_col.b, 0.14 if sfx.enabled else 0.05))
	draw_rect(SOUND_BTN, sound_col, false, 3.0)
	_text(SOUND_BTN.get_center() + Vector2(0, 12), "SOUND ON" if sfx.enabled else "SOUND OFF", 34, COL_TEXT if sfx.enabled else COL_DIM, true)
	draw_rect(MENU_BTN, COL_PLATTER, false, 3.0)
	_text(MENU_BTN.get_center() + Vector2(0, 12), "MAIN MENU", 34, COL_TEXT, true)
	draw_rect(CLOSE_BTN, COL_PLATTER, false, 3.0)
	_text(CLOSE_BTN.get_center() + Vector2(0, 12), "CLOSE", 34, COL_TEXT, true)


func _text(pos: Vector2, text: String, size: int, col: Color, centered: bool = false, right: bool = false) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos
	if centered:
		at.x -= width / 2.0
	elif right:
		at.x -= width
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(COL_INK, col.a * 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
