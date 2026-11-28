extends SceneTree
## Headless rules tests. Run from the project folder:
##   godot --headless -s tests/test_rules.gd

const Config := preload("res://scripts/game_config.gd")
const State := preload("res://scripts/game_state.gd")

var failures := 0
var checks := 0


func _init() -> void:
	test_sockets()
	test_waste_and_dump()
	test_refuse_variant()
	test_full_stack_calls_vacuum()
	test_colour_hands()
	test_levels()
	test_bonuses()
	test_queue_flush()
	test_bin()
	test_board_expands()
	test_overflow()
	test_rotate_wraps()
	print("%d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: " + what)


func make(overrides: Dictionary = {}) -> GameState:
	var cfg: GameConfig = Config.new()
	cfg.run_seed = 7
	# The older tests describe the board without a bin; test_bin turns it on.
	cfg.bin_slot = false
	for key: String in overrides:
		cfg.set(key, overrides[key])
	var s: GameState = State.new(cfg)
	s.queue.clear()
	return s


func p(shape: int, colour: int = 0) -> Dictionary:
	return {"shape": shape, "colour": colour}


func fill(s: GameState, slot: int, colours: Array) -> void:
	s.front = slot
	for c: int in colours:
		s.queue.push_front(p(slot, c))
		s.drop()


func test_sockets() -> void:
	var s := make()
	check(s.slots[2]["shape"] == 2, "slot 2 is the socket for shape 2")
	s.queue = [p(0), p(0), p(1)]
	check(s.preview() == "start", "matching shape on an empty socket previews start")
	s.drop()
	check(s.preview() == "grow", "matching shape previews grow")
	s.drop()
	check(s.slots[0]["pieces"].size() == 2, "stack grew to 2")
	check(s.preview() == "kill", "wrong shape previews kill")
	s.rotate(1)
	check(s.preview() == "start", "shape 1 fits socket 1")
	check(s.home_of(1) == 1 and s.home_of(4) == -1, "shape 4 has no socket")


func test_waste_and_dump() -> void:
	var s := make()
	s.queue = [p(0), p(4), p(4), p(0), p(4), p(4)]
	s.drop()
	s.drop()
	check(s.slots[0]["dead"], "a wrong shape wastes the slot")
	check(s.slots[0]["pieces"].size() == 2, "the wrong piece joins the pile")
	check(s.home_of(0) == -1, "a wasted socket is no longer a home")
	check(s.preview() == "dump" and s.has_dump_room(), "a wasted slot takes more pieces")
	s.drop()
	s.drop()
	s.drop()
	check(s.slots[0]["pieces"].size() == 5, "the pile fills to the cap")
	check(s.preview() == "refused" and not s.has_dump_room(), "a full pile refuses")
	s.drop()
	check(s.queue.size() == 1, "a refused piece stays in the queue")
	check(s.score == 0, "wasted pieces score nothing")


func test_refuse_variant() -> void:
	var s := make({"dead_slots_take_pieces": false})
	s.queue = [p(1), p(2)]
	s.drop()
	check(s.slots[0]["dead"], "wrong shape on an empty socket wastes it")
	check(s.preview() == "refused", "variant: a wasted slot refuses at once")


func test_full_stack_calls_vacuum() -> void:
	var s := make()
	s.queue = [p(3)]
	s.drop()
	check(s.slots[0]["dead"], "slot 0 wasted")
	fill(s, 1, [0, 0, 0])
	fill(s, 2, [0, 0, 0, 0, 0])
	check(s.score == 25, "a full stack banks 25, got %d" % s.score)
	check(s.slots[2]["pieces"].is_empty(), "the full stack is collected")
	check(not s.slots[0]["dead"] and s.slots[0]["pieces"].is_empty(), "the vacuum clears the wasted slot")
	check(s.slots[1]["pieces"].size() == 3, "a partial stack is left alone")
	check(s.level == 2, "each full stack raises the level")


func test_colour_hands() -> void:
	var s := make()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 25, "no colour bonus before colours start")
	var plain := {"level_multiplier": false, "clean_mult": 1.0}
	s = make(plain)
	s.level = 5
	fill(s, 0, [1, 1, 1, 1, 1])
	check(s.score == 75, "flush banks 75, got %d" % s.score)
	s = make(plain)
	s.level = 5
	fill(s, 0, [0, 1, 0, 1, 0])
	check(s.score == 50, "full house banks 50, got %d" % s.score)
	s = make(plain)
	s.level = 5
	fill(s, 0, [0, 1, 2, 1, 0])
	check(s.score == 25, "mixed stack banks 25, got %d" % s.score)


func test_levels() -> void:
	var s := make()
	var odd := false
	var coloured := false
	for i in 200:
		var piece := s._random_piece()
		odd = odd or piece["shape"] >= 4
		coloured = coloured or piece["colour"] != 0
	check(not odd and not coloured, "level 1 deals only socket shapes in one colour")
	check(is_equal_approx(s.arrival_interval(), 3.0), "level 1 arrives every 3.0 s")
	s.level = 3
	odd = false
	for i in 200:
		odd = odd or s._random_piece()["shape"] >= 4
	check(odd, "level 3 deals the shape with no socket")
	check(is_equal_approx(s.arrival_interval(), 2.8), "level 3 arrives every 2.8 s")
	s.level = 5
	coloured = false
	for i in 200:
		coloured = coloured or s._random_piece()["colour"] != 0
	check(coloured, "level 5 deals colours")
	s.level = 99
	check(is_equal_approx(s.arrival_interval(), 0.9), "interval floors at 0.9 s")


func test_board_expands() -> void:
	var s := make()
	s.level = 9
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.level == 10 and s.slots.size() == 5, "the board gains a socket at level 10")
	check(s.slots[4]["shape"] == 4 and s.home_of(4) == 4, "the shape with no socket gets the new one")
	var top := 0
	for i in 300:
		top = maxi(top, s._random_piece()["shape"])
	check(top == 5, "a new shape with no socket starts arriving, got %d" % top)
	s.front = 4
	s.rotate(1)
	check(s.front == 0, "rotation wraps round five slots")
	s = make({"start_level": 20})
	check(s.slots.size() == 6 and s.level == 20, "start_level 20 opens with six sockets")
	top = 0
	for i in 300:
		top = maxi(top, s._random_piece()["shape"])
	check(top == 6, "six sockets deal seven shapes, got %d" % top)


func test_bonuses() -> void:
	# Level multiplier.
	var s := make({"clean_mult": 1.0})
	s.level = 4
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 100, "level 4 stack banks 25 x 4, got %d" % s.score)
	# Clean sweep: no wasted slot, and only once odd shapes are arriving.
	s = make()
	s.level = 2
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 50, "no clean sweep before odd shapes arrive, got %d" % s.score)
	s = make()
	s.level = 3
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 150 and s.stats["clean_sweeps"] == 1, "clean sweep doubles 25 x 3, got %d" % s.score)
	s = make()
	s.level = 3
	s.front = 1
	s.queue = [p(4)]
	s.drop()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 75, "a wasted slot on the board means no clean sweep, got %d" % s.score)
	# Back to back: at most one other piece between two completed stacks.
	s = make({"level_multiplier": false, "clean_mult": 1.0})
	fill(s, 0, [0, 0, 0, 0])
	fill(s, 1, [0, 0, 0, 0])
	fill(s, 2, [0, 0, 0, 0])
	fill(s, 0, [0])
	check(s.score == 25 and s.chain == 1, "first stack starts a chain of 1")
	fill(s, 3, [0])
	fill(s, 1, [0])
	check(s.chain == 2 and s.score == 25 + 50, "one piece between still chains: x2, got %d" % s.score)
	fill(s, 2, [0])
	check(s.chain == 3 and s.score == 75 + 75, "next drop chains again: x3, got %d" % s.score)
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.chain == 1, "four pieces between breaks the chain")
	# Rescue: the vacuum clears two or more wasted slots at once.
	s = make({"level_multiplier": false})
	s.front = 1
	s.queue = [p(4)]
	s.drop()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 25 and s.stats["rescues"] == 0, "one wasted slot pays nothing extra, got %d" % s.score)
	s = make({"level_multiplier": false})
	for slot: int in [1, 2, 3]:
		s.front = slot
		s.queue = [p(4)]
		s.drop()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 125, "three wasted slots cleared pays x5, got %d" % s.score)
	check(s.stats["rescues"] == 1 and s.stats["best_rescue"] == 3, "the rescue is counted")
	for slot: int in [1, 2, 3]:
		check(not s.slots[slot]["dead"], "slot %d is cleared" % slot)
	s = make({"level_multiplier": false})
	for slot: int in [1, 2]:
		s.front = slot
		s.queue = [p(4)]
		s.drop()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 75, "two wasted slots cleared pays x3, got %d" % s.score)
	# Queue grows with the board.
	s = make({"start_level": 20})
	check(s.queue_capacity() == 7, "six sockets give a queue of 7")
	s = make({"start_level": 20, "queue_grows_with_board": false})
	check(s.queue_capacity() == 5, "queue growth can be switched off")


func test_queue_flush() -> void:
	var plain := {"level_multiplier": false, "clean_mult": 1.0, "expand_levels": [] as Array[int]}
	var s := make(plain)
	s.level = 9
	fill(s, 0, [0, 0, 0, 0])
	s.queue = [p(0), p(1), p(2), p(3)]
	s.arrival_timer = 2.0
	s.drop()
	check(s.level == 10 and s.queue.is_empty(), "reaching level 10 empties the queue")
	check(is_zero_approx(s.arrival_timer), "the next piece waits a full interval")
	check(s.score == 75 + 5 * 10 * 3, "a one-colour stack (75) plus three cleared pieces at 5 x level, got %d" % s.score)
	s = make(plain)
	s.level = 7
	fill(s, 0, [0, 0, 0, 0])
	s.queue = [p(0), p(1)]
	s.drop()
	check(s.queue.size() == 1, "an ordinary level leaves the queue alone")
	s = make({"expand_levels": [5] as Array[int]})
	s.level = 4
	fill(s, 0, [0, 0, 0, 0])
	s.queue = [p(0), p(1), p(2)]
	s.drop()
	check(s.slots.size() == 5 and s.queue.is_empty(), "a new socket empties the queue too")
	s = make({"expand_levels": [5] as Array[int], "queue_flush_on_expand": false})
	s.level = 4
	fill(s, 0, [0, 0, 0, 0])
	s.queue = [p(0), p(1), p(2)]
	s.drop()
	check(s.queue.size() == 2, "that can be switched off")
	# Both modes clear the queue every fifth level past 20.
	for case: Array in [[true, 24, true], [true, 14, false], [false, 24, true], [false, 14, false], [true, 29, true]]:
		s = make({"bin_slot": case[0], "expand_levels": [] as Array[int]})
		s.level = case[1]
		fill(s, 0, [0, 0, 0, 0])
		s.queue = [p(0), p(1), p(2)]
		s.drop()
		check(s.queue.is_empty() == case[2], "bin=%s reaching level %d clears the queue: %s" % [case[0], case[1] + 1, case[2]])
	# Both modes hold each pace for five levels from level 20, and step up one
	# level before each queue clear.
	for case: Array in [[19, 1.5], [20, 1.7], [23, 1.7], [24, 1.55], [25, 1.55], [28, 1.55], [29, 1.4], [30, 1.4], [33, 1.4],
			[34, 1.3], [38, 1.3], [39, 1.2], [43, 1.2], [44, 1.1], [49, 1.0], [54, 0.9], [80, 0.9]]:
		s = make({"bin_slot": true, "start_level": case[0]})
		check(is_equal_approx(s.arrival_interval(), case[1]), "easy level %d arrives every %.2f s, got %.2f" % [case[0], case[1], s.arrival_interval()])
	s = make({"bin_slot": true, "start_level": 25, "late_pace_lead": 0})
	check(is_equal_approx(s.arrival_interval(), 1.55) and is_equal_approx(make({"bin_slot": true, "start_level": 24, "late_pace_lead": 0}).arrival_interval(), 1.7), "with no lead the pace changes on the clear")
	for case: Array in [[20, 1.7], [28, 1.55], [29, 1.4], [41, 1.2]]:
		s = make({"bin_slot": false, "start_level": case[0]})
		check(is_equal_approx(s.arrival_interval(), case[1]), "hard level %d arrives every %.2f s, got %.2f" % [case[0], case[1], s.arrival_interval()])
	# A bigger board hands back some time.
	s = make({"start_level": 10})
	check(is_equal_approx(s.arrival_interval(), 3.0 - 0.9 + 0.3), "level 10 on five sockets arrives every 2.4 s, got %.2f" % s.arrival_interval())
	s = make({"start_level": 20})
	check(is_equal_approx(s.arrival_interval(), 3.0 - 1.9 + 0.6), "level 20 on six sockets arrives every 1.7 s, got %.2f" % s.arrival_interval())
	s = make({"start_level": 15, "expand_relief": 0.0})
	check(is_equal_approx(s.arrival_interval(), 1.6), "relief can be switched off: level 15 at 1.6 s, got %.2f" % s.arrival_interval())


func test_bin() -> void:
	var on := {"bin_slot": true, "bin_cap": 3, "level_multiplier": false}
	var s := make(on)
	check(s.slots.size() == 5 and s.bin_index() == 4 and s.socket_count() == 4, "four sockets and a bin")
	s.front = 4
	s.queue = [p(4), p(0), p(4), p(1)]
	check(s.preview() == "bin", "the bin takes a piece with no socket")
	s.drop()
	s.drop()
	check(s.slots[4]["pieces"].size() == 2 and not s.slots[4]["dead"], "the bin takes any piece")
	s.drop()
	check(s.preview() == "refused" and not s.bin_has_room(), "a full bin refuses")
	s.drop()
	check(s.queue.size() == 1, "the refused piece stays in the queue")
	check(s.home_of(1) == 1 and s.home_of(4) == -1, "sockets are untouched by the bin")
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.slots[4]["pieces"].is_empty(), "a completed stack empties the bin")
	check(s.score == 25 and s.stats["rescues"] == 0, "emptying the bin is not a rescue")
	# A wrong drop still blocks a socket, and a blocked socket takes nothing more.
	s = make(on)
	s.queue = [p(1), p(2)]
	s.drop()
	check(s.slots[0]["dead"], "wrong shape blocks the socket")
	check(s.preview() == "refused", "a blocked socket refuses in bin mode")
	# Clean sweep needs an empty bin.
	s = make({"bin_slot": true})
	s.level = 3
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 150, "empty bin and no blocked socket: clean sweep, got %d" % s.score)
	s = make({"bin_slot": true})
	s.level = 3
	s.front = 4
	s.queue = [p(4)]
	s.drop()
	fill(s, 0, [0, 0, 0, 0, 0])
	check(s.score == 75, "a piece in the bin means no clean sweep, got %d" % s.score)
	# The board still grows round the bin.
	s = make({"bin_slot": true, "start_level": 20})
	check(s.socket_count() == 6 and s.slots.size() == 7 and s.queue_capacity() == 7, "six sockets plus the bin")
	check(s.home_of(4) == 5 and s.home_of(5) == 6, "new sockets sit after the bin and take shapes 4 and 5")
	var top := 0
	for i in 300:
		top = maxi(top, s._random_piece()["shape"])
	check(top == 6, "six sockets deal seven shapes, got %d" % top)


func test_overflow() -> void:
	var s := make()
	var shown: Dictionary = s.incoming
	check(not shown.is_empty(), "the next piece to arrive is known ahead of time")
	s.tick(3.0)
	check(s.queue.size() == 1 and s.queue[0] == shown, "the piece that arrives is the one that was shown")
	check(not s.incoming.is_empty() and not is_same(s.incoming, shown), "a new incoming piece replaces it")
	s.queue.clear()
	for i in 5:
		s.tick(3.0)
	check(s.queue.size() == 5 and not s.over, "queue holds 5")
	s.tick(3.0)
	check(s.over, "a sixth arrival ends the run")


func test_rotate_wraps() -> void:
	var s := make()
	s.rotate(-1)
	check(s.front == 3, "rotating left from 0 wraps to 3")
	s.rotate(1)
	s.rotate(1)
	check(s.front == 1, "rotating right twice lands on 1")
