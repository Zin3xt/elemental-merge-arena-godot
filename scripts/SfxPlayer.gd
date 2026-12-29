extends Node

const SAMPLE_RATE: float = 22050.0
const PENTA: Array[float] = [523.0, 587.0, 659.0, 784.0, 880.0, 1047.0, 1175.0, 1319.0]

var muted: bool = false
var _active_tones: Array[Dictionary] = []
var _pending_tones: Array[Dictionary] = []
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.08
	_player.stream = gen
	_player.bus = &"Master"
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	if _playback == null:
		return

	# Process delayed tones
	for i in range(_pending_tones.size() - 1, -1, -1):
		_pending_tones[i]["delay"] -= delta
		if _pending_tones[i]["delay"] <= 0.0:
			var t: Dictionary = _pending_tones[i]
			_pending_tones.remove_at(i)
			_spawn_tone(t["freq"], t["dur"], t["type"], t["vol"], t["slide"])

	var frames := _playback.get_frames_available()
	if frames <= 0:
		return

	if muted or _active_tones.is_empty():
		for _i in range(frames):
			_playback.push_frame(Vector2.ZERO)
		return

	var dt := 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var mix := 0.0
		for j in range(_active_tones.size() - 1, -1, -1):
			var tone: Dictionary = _active_tones[j]
			var elapsed: float = tone["elapsed"]
			var dur: float = tone["dur"]
			if elapsed >= dur:
				_active_tones.remove_at(j)
				continue

			var progress := elapsed / dur
			var start_f: float = tone["freq"]
			var slide: float = tone["slide"]
			var f := start_f
			if slide != 0.0:
				var end_f := maxf(30.0, start_f + slide)
				f = start_f * pow(end_f / maxf(1.0, start_f), progress)

			tone["phase"] = fmod(float(tone["phase"]) + f * dt, 1.0)
			var ph: float = tone["phase"]
			var wave := 0.0
			match tone["type"]:
				"sine":
					wave = sin(ph * TAU)
				"triangle":
					wave = 4.0 * absf(ph - 0.5) - 1.0
				"square":
					wave = 1.0 if ph < 0.5 else -1.0
				"sawtooth":
					wave = 2.0 * ph - 1.0

			var env: float = float(tone["vol"]) * pow(0.001 / maxf(0.001, float(tone["vol"])), progress)
			mix += wave * env
			tone["elapsed"] = elapsed + dt

		mix = clampf(mix, -0.9, 0.9)
		_playback.push_frame(Vector2(mix, mix))

func _spawn_tone(freq: float, dur: float, type: String = "sine", vol: float = 0.15, slide: float = 0.0) -> void:
	if muted:
		return
	_active_tones.append({
		"freq": freq,
		"dur": dur,
		"type": type,
		"vol": vol,
		"slide": slide,
		"elapsed": 0.0,
		"phase": 0.0,
	})

func _schedule_tone(delay: float, freq: float, dur: float, type: String = "sine", vol: float = 0.15, slide: float = 0.0) -> void:
	if muted:
		return
	if delay <= 0.0:
		_spawn_tone(freq, dur, type, vol, slide)
	else:
		_pending_tones.append({
			"delay": delay,
			"freq": freq,
			"dur": dur,
			"type": type,
			"vol": vol,
			"slide": slide,
		})

func sfx_pop() -> void:
	_spawn_tone(300.0 + randf() * 80.0, 0.12, "triangle", 0.18, -150.0)

func sfx_chime(n: int) -> void:
	var idx := mini(maxi(0, n), PENTA.size() - 1)
	_spawn_tone(PENTA[idx], 0.25, "sine", 0.2, 0.0)
	_spawn_tone(PENTA[idx] * 2.0, 0.3, "sine", 0.08, 0.0)

func sfx_hit() -> void:
	_spawn_tone(160.0, 0.1, "square", 0.12, -60.0)
	_spawn_tone(90.0, 0.15, "sawtooth", 0.1, -40.0)

func sfx_zap() -> void:
	_spawn_tone(1200.0, 0.15, "sawtooth", 0.08, -900.0)

func sfx_mythic() -> void:
	var notes := [523.0, 659.0, 784.0, 1047.0, 1319.0]
	for i in range(notes.size()):
		_schedule_tone(i * 0.09, notes[i], 0.4, "triangle", 0.2)

func sfx_win() -> void:
	var notes := [523.0, 659.0, 784.0, 1047.0]
	for i in range(notes.size()):
		_schedule_tone(i * 0.12, notes[i], 0.35, "triangle", 0.22)

func sfx_lose() -> void:
	var notes := [400.0, 350.0, 300.0, 200.0]
	for i in range(notes.size()):
		_schedule_tone(i * 0.15, notes[i], 0.4, "sawtooth", 0.12)
