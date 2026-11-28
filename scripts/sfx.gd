class_name Sfx
extends Node
## Sound effects, generated in code at start-up so the project ships no audio
## files. Each effect is a short mono buffer; play() picks the next free voice.

const RATE := 22050
const VOICES := 10

var enabled: bool = true
var streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261127
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_build()


## pitch is a playback-rate multiplier: 2.0 is an octave up.
func play(effect: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not enabled or not streams.has(effect):
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = streams[effect]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


## Semitone steps as a pitch multiplier, for effects that climb a scale.
static func semitones(steps: float) -> float:
	return pow(2.0, steps / 12.0)


func _build() -> void:
	# Turning the plate: a small click.
	streams["tick"] = _wav(_mix([_tone(1500.0, 950.0, 0.035, "sine", 0.001, 3.0, 0.32), _noise(0.012, 0.14, 2.0, 0.5)]))
	# A piece landing on its stack: a soft thunk, pitched up as the stack grows.
	streams["land"] = _wav(_mix([_tone(190.0, 85.0, 0.15, "sine", 0.002, 2.2, 0.8), _noise(0.03, 0.22, 3.0, 0.25)]))
	# Wrong socket: two low square tones a semitone apart, falling.
	streams["wrong"] = _wav(_mix([_tone(150.0, 72.0, 0.3, "square", 0.004, 1.3, 0.3), _tone(159.0, 76.0, 0.3, "square", 0.004, 1.3, 0.24)]))
	# A refused drop: two short dull blips.
	streams["deny"] = _wav(_mix([_tone(190.0, 165.0, 0.06, "square", 0.002, 1.5, 0.28), _tone(150.0, 130.0, 0.07, "square", 0.002, 1.5, 0.28)], [0.0, 0.09]))
	# The bin chewing a piece: chopped noise over a low growl.
	streams["grind"] = _wav(_grind(0.5))
	# The vacuum collecting a stack: a rising sweep with a bell on the end.
	streams["bank"] = _wav(_mix([_tone(240.0, 980.0, 0.3, "sine", 0.01, 0.8, 0.3), _noise(0.3, 0.16, 0.8, 0.12), _note(1318.5, 0.4, 0.42)], [0.0, 0.0, 0.2]))
	# Bonus: a rising major arpeggio.
	streams["bonus"] = _wav(_arp([523.25, 659.25, 783.99, 1046.5], 0.085, 0.42, 0.4))
	# Rescue: a low boom under a longer run of notes.
	streams["rescue"] = _wav(_mix([_tone(95.0, 38.0, 0.6, "sine", 0.004, 1.4, 0.9), _noise(0.18, 0.3, 2.0, 0.08),
		_arp([392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5], 0.075, 0.5, 0.36)], [0.0, 0.0, 0.08]))
	# A blocked pile or the bin being cleared.
	streams["clear"] = _wav(_mix([_tone(520.0, 170.0, 0.13, "sine", 0.002, 2.0, 0.4), _noise(0.08, 0.2, 2.0, 0.3)]))
	# The queue being cleared: a quick sparkle upward.
	streams["sparkle"] = _wav(_arp([1046.5, 1318.5, 1568.0, 2093.0, 2637.0, 3136.0], 0.05, 0.3, 0.3))
	# The board gaining a socket: a three-note fanfare.
	streams["expand"] = _wav(_arp([392.0, 587.33, 783.99], 0.13, 0.55, 0.42))
	# A piece joining the queue: a soft pop.
	streams["arrive"] = _wav(_tone(720.0, 480.0, 0.05, "sine", 0.003, 2.0, 0.22))
	# Starting a run.
	streams["start"] = _wav(_arp([523.25, 783.99], 0.09, 0.3, 0.4))
	# Game over: four falling notes.
	streams["over"] = _wav(_arp([392.0, 311.13, 233.08, 155.56], 0.17, 0.5, 0.42, "triangle"))


## A tone that glides from one frequency to another with a quick attack and a
## curved decay. shape is "sine", "square" or "triangle".
func _tone(from_hz: float, to_hz: float, seconds: float, shape: String, attack: float, decay: float, volume: float) -> PackedFloat32Array:
	var count := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / RATE
		var value := sin(phase)
		if shape == "square":
			value = signf(value) * 0.6
		elif shape == "triangle":
			value = asin(value) * 2.0 / PI
		var envelope := minf(1.0, (float(i) / RATE) / attack) * pow(1.0 - t, decay)
		out[i] = value * envelope * volume
	return out


## A bell-like note: the pitch plus a quieter octave above it.
func _note(hz: float, seconds: float, volume: float, shape: String = "sine") -> PackedFloat32Array:
	return _mix([_tone(hz, hz, seconds, shape, 0.003, 2.6, volume), _tone(hz * 2.0, hz * 2.0, seconds * 0.7, "sine", 0.003, 3.0, volume * 0.28)])


func _arp(notes: Array, gap: float, note_seconds: float, volume: float, shape: String = "sine") -> PackedFloat32Array:
	var parts: Array = []
	var offsets: Array = []
	for i in notes.size():
		parts.append(_note(notes[i], note_seconds, volume, shape))
		offsets.append(gap * i)
	return _mix(parts, offsets)


## White noise through a one-pole low-pass. smooth near 0 is dull, near 1 is bright.
func _noise(seconds: float, volume: float, decay: float, smooth: float) -> PackedFloat32Array:
	var count := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var last := 0.0
	for i in count:
		last = lerpf(last, _rng.randf_range(-1.0, 1.0), smooth)
		out[i] = last * pow(1.0 - float(i) / count, decay) * volume
	return out


func _grind(seconds: float) -> PackedFloat32Array:
	var count := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(count)
	var last := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		var secs := float(i) / RATE
		last = lerpf(last, _rng.randf_range(-1.0, 1.0), 0.35)
		# The chop speeds up and the growl sinks as the piece goes down.
		var chop := 0.35 + 0.65 * float(sin(TAU * lerpf(26.0, 44.0, t) * secs) > 0.0)
		phase += TAU * lerpf(95.0, 55.0, t) / RATE
		var growl := signf(sin(phase)) * 0.25
		var envelope := minf(1.0, secs / 0.01) * pow(1.0 - t, 0.7)
		out[i] = (last * 0.55 * chop + growl) * envelope * 0.7
	return out


## Sums buffers, each starting at its own offset in seconds.
func _mix(parts: Array, offsets: Array = []) -> PackedFloat32Array:
	var length := 0
	for i in parts.size():
		var start := int((offsets[i] if i < offsets.size() else 0.0) * RATE)
		length = maxi(length, start + parts[i].size())
	var out := PackedFloat32Array()
	out.resize(length)
	for i in parts.size():
		var part: PackedFloat32Array = parts[i]
		var start := int((offsets[i] if i < offsets.size() else 0.0) * RATE)
		for k in part.size():
			out[start + k] += part[k]
	return out


## 16-bit mono stream, scaled down if the mix would clip.
func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream
