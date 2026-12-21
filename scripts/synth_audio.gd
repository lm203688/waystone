extends Node
# Waystone procedural audio: sparse mountain-night bells/pluck loop + stone & bridge SFX.
# Everything is synthesized offline into AudioStreamWAV at startup.

const RATE := 11025

var sound_on: bool = true
var last_played: String = ""
var _streams: Dictionary = {}
var _players: Array = []
var _next_player: int = 0
var _music_player: AudioStreamPlayer


func _ready() -> void:
	_build_streams()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	_music_player.stream = _streams.get("music")
	_music_player.volume_db = -26.0
	add_child(_music_player)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_players.append(p)
	_sync_music()


func _exit_tree() -> void:
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	for p in _players:
		if p != null:
			p.stop()
			p.stream = null
	_streams.clear()


func has_sfx(sid: String) -> bool:
	return _streams.has(sid)


func has_music() -> bool:
	return _streams.has("music") and _streams["music"] != null


func stream_size(sid: String) -> int:
	if not _streams.has(sid):
		return 0
	var w: AudioStreamWAV = _streams[sid]
	return w.data.size()


func set_enabled(on: bool) -> void:
	sound_on = on
	if not sound_on:
		for p in _players:
			if p != null and p.playing:
				p.stop()
		if _music_player != null and _music_player.playing:
			_music_player.stop()
	else:
		_sync_music()


func _sync_music() -> void:
	if _music_player == null or _music_player.stream == null:
		return
	if sound_on:
		if not _music_player.playing:
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()


func play(sid: String, pitch: float = 1.0, vol_db: float = -7.0) -> void:
	if not sound_on:
		return
	if not _streams.has(sid):
		return
	last_played = sid
	if _players.is_empty():
		return
	var player: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _players[_next_player % _players.size()]
		_next_player += 1
	player.stream = _streams[sid]
	player.pitch_scale = clampf(pitch, 0.6, 1.6)
	player.volume_db = vol_db
	player.play()


# ── Synthesis helpers ─────────────────────────────────────────────────────

func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(ceil(dur * float(RATE))))
	a.fill(0.0)
	return a


func _add_wave(buf: PackedFloat32Array, start_t: float, dur: float, freq: float, amp: float,
		wave: String = "sine", decay: float = 0.0, release: float = 0.04, attack: float = 0.004) -> void:
	var s0: int = int(round(start_t * float(RATE)))
	var n: int = int(round(dur * float(RATE)))
	var total: int = buf.size()
	for i in range(n):
		var idx: int = s0 + i
		if idx < 0 or idx >= total:
			continue
		var t: float = float(i) / float(RATE)
		var env: float = 1.0
		if attack > 0.0 and t < attack:
			env *= t / attack
		var rem: float = dur - t
		if release > 0.0 and rem < release:
			env *= maxf(0.0, rem / release)
		if decay > 0.0:
			env *= exp(-t * decay)
		var phase: float = TAU * freq * t
		var v: float = 0.0
		match wave:
			"triangle":
				v = (2.0 / PI) * asin(sin(phase))
			"marimba":
				v = sin(phase) + 0.34 * sin(phase * 4.0) * exp(-t * 16.0)
			"pluck":
				v = sin(phase) + 0.48 * sin(phase * 2.0) * exp(-t * 9.0) + 0.20 * sin(phase * 3.0) * exp(-t * 14.0)
			"bell":
				v = sin(phase) + 0.42 * sin(phase * 2.75) * exp(-t * 7.0) + 0.22 * sin(phase * 5.3) * exp(-t * 11.0)
			"chime":
				v = sin(phase) + 0.30 * sin(phase * 3.0) * exp(-t * 10.0) + 0.16 * sin(phase * 4.2) * exp(-t * 16.0)
			_:
				v = sin(phase)
		buf[idx] += v * amp * env


func _add_noise(buf: PackedFloat32Array, start_t: float, dur: float, amp: float, decay: float = 20.0, seed_v: int = 7) -> void:
	var s0: int = int(round(start_t * float(RATE)))
	var n: int = int(round(dur * float(RATE)))
	var total: int = buf.size()
	var state: int = seed_v
	for i in range(n):
		var idx: int = s0 + i
		if idx < 0 or idx >= total:
			continue
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var t: float = float(i) / float(RATE)
		var nz: float = float((state >> 16) & 0x7fff) / 16384.0 - 1.0
		buf[idx] += nz * amp * exp(-t * decay)


func _to_wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in range(buf.size()):
		var v: float = clampf(buf[i], -0.95, 0.95)
		var s: int = int(round(v * 32767.0))
		bytes.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


func _build_streams() -> void:
	# click — soft stone tap
	var b := _buf(0.09)
	_add_wave(b, 0.0, 0.07, 440.0, 0.20, "marimba", 34.0)
	_streams["click"] = _to_wav(b)
	# select — waystone hum
	b = _buf(0.18)
	_add_wave(b, 0.0, 0.14, 293.66, 0.20, "triangle", 18.0)
	_add_wave(b, 0.04, 0.12, 440.0, 0.15, "chime", 16.0)
	_streams["select"] = _to_wav(b)
	# move — wooden plank knock + low fifth
	b = _buf(0.20)
	_add_noise(b, 0.0, 0.055, 0.12, 58.0, 13)
	_add_wave(b, 0.0, 0.16, 196.0, 0.30, "triangle", 24.0)
	_add_wave(b, 0.03, 0.14, 293.66, 0.20, "pluck", 20.0)
	_streams["move"] = _to_wav(b)
	# deny — muted double thud
	b = _buf(0.26)
	_add_wave(b, 0.0, 0.12, 146.83, 0.24, "triangle", 22.0)
	_add_wave(b, 0.09, 0.14, 130.81, 0.22, "triangle", 18.0)
	_streams["deny"] = _to_wav(b)
	# tick — small chime
	b = _buf(0.14)
	_add_wave(b, 0.0, 0.11, 783.99, 0.16, "chime", 26.0)
	_streams["tick"] = _to_wav(b)
	# star
	b = _buf(0.62)
	for i in range(3):
		_add_wave(b, float(i) * 0.075, 0.42, [587.33, 698.46, 880.0][i], 0.20, "bell", 7.0)
	_streams["star"] = _to_wav(b)
	# job complete — lantern cadence
	b = _buf(1.15)
	for i in range(4):
		_add_wave(b, float(i) * 0.10, 0.58, [293.66, 349.23, 440.0, 587.33][i], 0.22, "pluck", 5.0)
	_add_wave(b, 0.42, 0.6, 880.0, 0.11, "bell", 6.0)
	_streams["job"] = _to_wav(b)
	# cairn restored — stone chime
	b = _buf(1.4)
	for i in range(5):
		_add_wave(b, float(i) * 0.085, 0.7, [329.63, 392.0, 440.0, 587.33, 698.46][i], 0.19, "chime", 5.0)
	_streams["cairn"] = _to_wav(b)
	# plate restored — low bell + rising fifth
	b = _buf(1.8)
	_add_wave(b, 0.0, 1.55, 146.83, 0.18, "triangle", 2.6)
	_add_wave(b, 0.1, 1.25, 293.66, 0.18, "bell", 4.0)
	_add_wave(b, 0.32, 1.2, 440.0, 0.17, "bell", 4.2)
	_add_wave(b, 0.56, 1.1, 587.33, 0.14, "chime", 4.8)
	_streams["plate"] = _to_wav(b)
	# medallion — bright double bell
	b = _buf(1.2)
	_add_wave(b, 0.0, 0.85, 587.33, 0.19, "bell", 5.0)
	_add_wave(b, 0.16, 0.9, 880.0, 0.16, "chime", 5.2)
	_add_wave(b, 0.34, 0.78, 698.46, 0.12, "marimba", 6.0)
	_streams["medallion"] = _to_wav(b)
	# ending — long warm summit cadence
	b = _buf(3.0)
	for i in range(6):
		_add_wave(b, float(i) * 0.17, 1.5, [220.0, 293.66, 349.23, 440.0, 587.33, 698.46][i], 0.18, "pluck", 2.4)
	for f2 in [110.0, 146.83, 220.0]:
		_add_wave(b, 0.0, 2.5, f2, 0.12, "triangle", 1.2)
	_add_wave(b, 1.0, 1.6, 880.0, 0.09, "bell", 2.2)
	_streams["ending"] = _to_wav(b)
	# music loop — 8 bars of sparse D-minor-pentatonic night mountain air
	var bar: float = 2.0
	var total: float = bar * 4.0
	b = _buf(total)
	var melody: Array = [
		[0.0, 293.66], [1.0, 349.23], [1.5, 440.0],
		[2.5, 392.0], [3.0, 349.23], [3.5, 293.66],
		[4.0, 220.0], [5.0, 293.66], [5.5, 392.0],
		[6.5, 440.0], [7.0, 349.23], [7.5, 293.66]]
	for m in melody:
		if float(m[1]) > 0.0:
			_add_wave(b, float(m[0]), 1.0, float(m[1]), 0.13, "marimba", 3.2, 0.14)
	var chords: Array = [[110.0, 146.83, 220.0], [98.0, 146.83, 196.0], [110.0, 164.81, 246.94], [98.0, 146.83, 220.0]]
	for i in range(4):
		var ch: Array = chords[i]
		for n in range(ch.size()):
			_add_wave(b, float(i) * bar, 1.9, float(ch[n]), 0.065, "triangle", 0.6, 0.35, 0.03)
	# soft wind swells
	for s in range(4):
		_add_noise(b, float(s) * 2.0, 1.6, 0.012, 1.2, 21 + s)
	_streams["music"] = _to_wav(b, true)
