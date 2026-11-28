class_name GameState
extends RefCounted
## The rules, with no nodes and no drawing. The view listens to the signals.
## A piece is {"shape": int, "colour": int}.
## A slot is {"shape": int, "pieces": Array, "dead": bool}; "shape" is its socket.
## The bin, when there is one, is a slot with "bin": true and shape -1.

signal piece_arrived(piece: Dictionary)
signal rotated(dir: int)
## result is one of: "start", "grow", "kill", "dump", "bin", "refused"
signal dropped(slot: int, piece: Dictionary, result: String)
## A full stack was collected. info holds: points, base, level_mult, hand,
## hand_mult, clean (bool), clean_mult, chain (1 = no chain), chain_mult,
## rescued (wasted slots cleared by this call), rescue_mult.
signal stack_banked(slot: int, info: Dictionary)
## The vacuum cleared a wasted slot, or emptied the bin.
signal dead_cleared(slot: int)
signal level_changed(level: int)
## The board gained a socket at this slot index.
signal board_expanded(slot: int)
## The queue was emptied as a reward. pieces are the ones removed.
signal queue_flushed(pieces: Array, points: int)
signal game_over()

var cfg: GameConfig
var rng := RandomNumberGenerator.new()
var slots: Array = []
var queue: Array = []
## The piece that will join the queue at the next arrival, shown ahead of time.
var incoming: Dictionary = {}
var front: int = 0
var arrival_timer: float = 0.0
var elapsed: float = 0.0
var score: int = 0
var level: int = 1
var over: bool = false
var chain: int = 0
var drops_since_collect: int = 9999
var stats := {"drops": 0, "kills": 0, "dumps": 0, "refused": 0, "hands": 0, "flushes": 0, "full_houses": 0,
	"clean_sweeps": 0, "best_chain": 1, "rescues": 0, "best_rescue": 0, "binned": 0}


func _init(config: GameConfig) -> void:
	cfg = config
	if cfg.run_seed != 0:
		rng.seed = cfg.run_seed
	else:
		rng.randomize()
	for i in cfg.slots:
		slots.append({"shape": i, "pieces": [], "dead": false})
	if cfg.bin_slot:
		slots.append({"shape": -1, "pieces": [], "dead": false, "bin": true})
	level = maxi(1, cfg.start_level)
	for threshold in cfg.expand_levels:
		if threshold <= level:
			slots.append({"shape": socket_count(), "pieces": [], "dead": false})
	queue.append(_random_piece())
	incoming = _random_piece()


## Each piece in a stack is worth the stack's height, so five pieces make 25.
static func stack_value(height: int) -> int:
	return height * height


func colours_active() -> bool:
	return level >= cfg.colours_from_level and cfg.colours > 1


## Returns [name, multiplier] for a full stack's colours.
func hand_of(pieces: Array) -> Array:
	if not colours_active():
		return ["", 1.0]
	var counts: Array = []
	counts.resize(cfg.colours)
	counts.fill(0)
	for p: Dictionary in pieces:
		counts[p["colour"]] += 1
	counts.sort()
	counts.reverse()
	if counts[0] == pieces.size():
		return ["flush", cfg.flush_mult]
	if pieces.size() == 5 and counts[0] == 3 and counts[1] == 2:
		return ["full_house", cfg.full_house_mult]
	return ["", 1.0]


## Places in the queue. Grows with the board when queue_grows_with_board is on.
func queue_capacity() -> int:
	var extra := socket_count() - cfg.slots if cfg.queue_grows_with_board else 0
	return cfg.queue_size + maxi(extra, 0)


func arrival_interval() -> float:
	var relief := cfg.expand_relief * maxi(socket_count() - cfg.slots, 0)
	if level >= cfg.late_pace_from and not cfg.late_pace_speeds.is_empty():
		var band := floori(float(level - cfg.late_pace_from + cfg.late_pace_lead) / cfg.late_pace_band)
		var last := cfg.late_pace_speeds.size() - 1
		var pace := cfg.late_pace_speeds[mini(band, last)] - cfg.arrival_step * maxi(band - last, 0)
		return maxf(cfg.arrival_floor, pace)
	return maxf(cfg.arrival_floor, cfg.arrival_start - cfg.arrival_step * (level - 1) + relief)


func is_bin(index: int) -> bool:
	return slots[index].get("bin", false)


## Index of the bin slot, or -1 when the board has none.
func bin_index() -> int:
	for i in slots.size():
		if is_bin(i):
			return i
	return -1


## Slots that are shape sockets (everything but the bin).
func socket_count() -> int:
	return slots.size() - (1 if bin_index() != -1 else 0)


func bin_has_room() -> bool:
	var index := bin_index()
	return index != -1 and slots[index]["pieces"].size() < cfg.bin_cap


## Index of the live slot whose socket takes this shape, or -1.
func home_of(shape: int) -> int:
	for i in slots.size():
		var slot: Dictionary = slots[i]
		if slot["shape"] == shape and not slot["dead"] and not is_bin(i):
			return i
	return -1


## True when some wasted slot still has room for a piece.
func has_dump_room() -> bool:
	if not cfg.dead_slots_take_pieces or bin_index() != -1:
		return false
	for slot: Dictionary in slots:
		if slot["dead"] and slot["pieces"].size() < cfg.stack_cap:
			return true
	return false


## What dropping the lead piece into the front slot would do, without doing it.
func preview() -> String:
	if queue.is_empty():
		return "none"
	var slot: Dictionary = slots[front]
	var pieces: Array = slot["pieces"]
	if is_bin(front):
		return "bin" if pieces.size() < cfg.bin_cap else "refused"
	if slot["dead"]:
		if cfg.dead_slots_take_pieces and bin_index() == -1 and pieces.size() < cfg.stack_cap:
			return "dump"
		return "refused"
	var lead: Dictionary = queue[0]
	if lead["shape"] != slot["shape"]:
		return "kill"
	return "start" if pieces.is_empty() else "grow"


func rotate(dir: int) -> void:
	if over or dir == 0:
		return
	front = posmod(front + dir, slots.size())
	rotated.emit(dir)


func drop() -> void:
	if over or queue.is_empty():
		return
	var result := preview()
	var slot_index := front
	var slot: Dictionary = slots[slot_index]
	var pieces: Array = slot["pieces"]
	if result == "refused":
		stats["refused"] += 1
		dropped.emit(slot_index, queue[0], result)
		return
	var piece: Dictionary = queue.pop_front()
	stats["drops"] += 1
	drops_since_collect += 1
	pieces.append(piece)
	if result == "kill":
		slot["dead"] = true
		stats["kills"] += 1
	elif result == "dump":
		stats["dumps"] += 1
	elif result == "bin":
		stats["binned"] += 1
	dropped.emit(slot_index, piece, result)
	if result != "bin" and not slot["dead"] and pieces.size() >= cfg.stack_cap:
		_collect(slot_index)


## A full stack calls the vacuum: it banks the stack and clears wasted slots.
func _collect(slot_index: int) -> void:
	var pieces: Array = slots[slot_index]["pieces"]
	var hand: Array = hand_of(pieces)
	var base := stack_value(pieces.size())
	var level_mult := level if cfg.level_multiplier else 1
	var rescued := 0
	if cfg.vacuum_clears_dead:
		for other: Dictionary in slots:
			if other["dead"]:
				rescued += 1
	var rescue_mult := 1.0
	if not cfg.rescue_mults.is_empty():
		rescue_mult = cfg.rescue_mults[mini(rescued, cfg.rescue_mults.size() - 1)]
	var clean := cfg.clean_mult > 1.0 and level >= cfg.odd_from_level
	for other: Dictionary in slots:
		# A clean sweep needs no blocked socket and nothing in the bin.
		if other["dead"] or (other.get("bin", false) and not other["pieces"].is_empty()):
			clean = false
	var clean_mult := cfg.clean_mult if clean else 1.0
	chain = chain + 1 if drops_since_collect <= cfg.chain_window + 1 else 1
	drops_since_collect = 0
	var chain_mult := mini(chain, cfg.chain_cap)
	var points := int(base * level_mult * float(hand[1]) * clean_mult * chain_mult * rescue_mult)
	if rescue_mult > 1.0:
		stats["rescues"] += 1
	stats["best_rescue"] = maxi(stats["best_rescue"], rescued)
	score += points
	stats["hands"] += 1
	stats["best_chain"] = maxi(stats["best_chain"], chain)
	if clean:
		stats["clean_sweeps"] += 1
	if hand[0] == "flush":
		stats["flushes"] += 1
	elif hand[0] == "full_house":
		stats["full_houses"] += 1
	pieces.clear()
	stack_banked.emit(slot_index, {"points": points, "base": base, "level_mult": level_mult, "hand": hand[0],
		"hand_mult": float(hand[1]), "clean": clean, "clean_mult": clean_mult, "chain": chain, "chain_mult": chain_mult,
		"rescued": rescued, "rescue_mult": rescue_mult})
	if cfg.vacuum_clears_dead:
		for i in slots.size():
			var other: Dictionary = slots[i]
			if other["dead"] or (is_bin(i) and not other["pieces"].is_empty()):
				other["pieces"].clear()
				other["dead"] = false
				dead_cleared.emit(i)
	level += 1
	level_changed.emit(level)
	var expanded := level in cfg.expand_levels
	if expanded:
		slots.append({"shape": socket_count(), "pieces": [], "dead": false})
		board_expanded.emit(slots.size() - 1)
	var milestone := cfg.queue_flush_every > 0 and level % cfg.queue_flush_every == 0
	if cfg.late_flush_every > 0 and level > cfg.late_flush_from and level % cfg.late_flush_every == 0:
		milestone = true
	if milestone or (expanded and cfg.queue_flush_on_expand):
		var removed := queue.duplicate()
		var flush_score := cfg.flush_points * level * removed.size()
		queue.clear()
		arrival_timer = 0.0
		score += flush_score
		queue_flushed.emit(removed, flush_score)


func tick(delta: float) -> void:
	if over:
		return
	elapsed += delta
	arrival_timer += delta
	if arrival_timer >= arrival_interval():
		arrival_timer = 0.0
		if queue.size() >= queue_capacity():
			over = true
			game_over.emit()
			return
		var piece: Dictionary = incoming
		incoming = _random_piece()
		queue.append(piece)
		piece_arrived.emit(piece)


func _random_piece() -> Dictionary:
	var homes := socket_count()
	var odd := cfg.odd_shapes if level >= cfg.odd_from_level else 0
	var roll := rng.randf() * (homes + odd * cfg.odd_weight)
	var shape := mini(int(roll), homes - 1)
	if roll >= homes:
		shape = homes + mini(int((roll - homes) / cfg.odd_weight), odd - 1)
	var colour := rng.randi_range(0, cfg.colours - 1) if colours_active() else 0
	return {"shape": shape, "colour": colour}
