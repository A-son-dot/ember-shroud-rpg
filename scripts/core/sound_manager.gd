extends Node
## Real-audio SoundManager combining bundled CC0 Kenney .ogg foley/combat SFX,
## adaptive 3-state crossfading fantasy music (Sanctuary / Shroud / Boss),
## surface-matched footsteps, and lightweight procedural synth chimes for runes.
## Autoload singleton — intentionally omits class_name.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 10
const MUSIC_BASE_DB: float = -10.5
const MUSIC_SILENT_DB: float = -48.0
const MUSIC_FADE_SPEED: float = 0.65

const SFX_PATHS: Dictionary = {
	"swing_light": ["res://assets/audio/sfx/knifeSlice.ogg", "res://assets/audio/sfx/knifeSlice2.ogg"],
	"swing_heavy": ["res://assets/audio/sfx/drawKnife1.ogg", "res://assets/audio/sfx/chop.ogg"],
	"hit_impact": ["res://assets/audio/sfx/impactPunch_heavy_000.ogg", "res://assets/audio/sfx/chop.ogg"],
	"parry_clang": ["res://assets/audio/sfx/impactBell_heavy_000.ogg", "res://assets/audio/sfx/impactMetal_light_000.ogg"],
	"riposte_crit": ["res://assets/audio/sfx/impactMetal_heavy_000.ogg", "res://assets/audio/sfx/impactBell_heavy_000.ogg"],
	"dodge_whoosh": ["res://assets/audio/sfx/cloth2.ogg"],
	"gather_hit": ["res://assets/audio/sfx/impactWood_heavy_000.ogg", "res://assets/audio/sfx/impactMining_000.ogg"],
	"build_place": ["res://assets/audio/sfx/impactWood_heavy_000.ogg"],
	"loot_coins": ["res://assets/audio/sfx/handleCoins.ogg"],
	"codex_open": ["res://assets/audio/sfx/bookOpen.ogg"],
	"ui_click": ["res://assets/audio/sfx/metalClick.ogg"],
	"player_hurt": ["res://assets/audio/sfx/impactPunch_heavy_000.ogg"],
	"footstep_grass": ["res://assets/audio/sfx/footstep_grass_000.ogg", "res://assets/audio/sfx/footstep_grass_001.ogg"],
	"footstep_stone": ["res://assets/audio/sfx/footstep_concrete_000.ogg", "res://assets/audio/sfx/footstep_concrete_001.ogg"]
}

const MUSIC_PATHS: Dictionary = {
	"sanctuary": "res://assets/audio/music/sanctuary_theme.mp3",
	"shroud": "res://assets/audio/music/shroud_theme.mp3",
	"boss": "res://assets/audio/music/boss_theme.ogg"
}

var clips: Dictionary = {}
var sfx_variants: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _music_tracks: Dictionary = {}
var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _active_player: AudioStreamPlayer = null
var _fade_player: AudioStreamPlayer = null
var _music_state: String = ""
var _fade_progress: float = 1.0
var _master_linear: float = 0.85


func _ready() -> void:
	rng.randomize()
	for i in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		pool.append(p)
	_synthesize_fallbacks()
	_load_sfx_variants()
	_setup_music()


func set_master_volume_linear(linear: float) -> void:
	_master_linear = clampf(linear, 0.0, 1.0)
	if _master_linear <= 0.01:
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, false)
		AudioServer.set_bus_volume_db(0, linear_to_db(_master_linear))


func set_shroud_ambience(in_shroud: bool) -> void:
	# Keep boss battle music playing until boss dies or disengages
	if _music_state == "boss":
		return
	set_music_state("shroud" if in_shroud else "sanctuary")


func set_music_state(target_state: String) -> void:
	if target_state == _music_state:
		return
	if not _music_tracks.has(target_state):
		return
	var next_stream: AudioStream = _music_tracks[target_state] as AudioStream
	if next_stream == null:
		return
	_music_state = target_state
	var incoming: AudioStreamPlayer = _music_b if _active_player == _music_a else _music_a
	var outgoing: AudioStreamPlayer = _active_player
	incoming.stream = next_stream
	incoming.volume_db = MUSIC_SILENT_DB
	incoming.play()
	_active_player = incoming
	_fade_player = outgoing
	_fade_progress = 0.0


func _process(delta: float) -> void:
	if _fade_progress >= 1.0:
		return
	_fade_progress = minf(1.0, _fade_progress + delta * MUSIC_FADE_SPEED)
	if _active_player != null:
		_active_player.volume_db = lerpf(MUSIC_SILENT_DB, MUSIC_BASE_DB, _fade_progress)
	if _fade_player != null and _fade_player.playing:
		_fade_player.volume_db = lerpf(MUSIC_BASE_DB, MUSIC_SILENT_DB, _fade_progress)
		if _fade_progress >= 1.0:
			_fade_player.stop()


func play(sound_name: String, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if pool.is_empty():
		return
	var stream: AudioStream = null
	if sfx_variants.has(sound_name):
		var arr: Array = sfx_variants[sound_name] as Array
		if not arr.is_empty():
			stream = arr[rng.randi_range(0, arr.size() - 1)] as AudioStream
	if stream == null and clips.has(sound_name):
		stream = clips[sound_name] as AudioStream
	if stream == null:
		return
	var p: AudioStreamPlayer = pool[next_player_idx]
	next_player_idx = (next_player_idx + 1) % pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.5, 1.0 + rng.randf_range(-pitch_jitter, pitch_jitter))
	p.play()


func play_footstep(surface: String = "grass") -> void:
	var key: String = "footstep_stone" if surface == "stone" else "footstep_grass"
	play(key, 0.14, -14.0)


func _load_sfx_variants() -> void:
	for key in SFX_PATHS.keys():
		var paths: Array = SFX_PATHS[key] as Array
		var loaded: Array[AudioStream] = []
		for rp in paths:
			var path_str: String = str(rp)
			if ResourceLoader.exists(path_str):
				var res: Resource = load(path_str)
				if res is AudioStream:
					loaded.append(res as AudioStream)
		if not loaded.is_empty():
			sfx_variants[key] = loaded


func _setup_music() -> void:
	for key in MUSIC_PATHS.keys():
		var path_str: String = str(MUSIC_PATHS[key])
		if ResourceLoader.exists(path_str):
			var res: Resource = load(path_str)
			if res is AudioStreamMP3:
				(res as AudioStreamMP3).loop = true
			elif res is AudioStreamOggVorbis:
				(res as AudioStreamOggVorbis).loop = true
			if res is AudioStream:
				_music_tracks[key] = res

	_music_a = AudioStreamPlayer.new()
	_music_a.bus = "Master"
	_music_a.volume_db = MUSIC_SILENT_DB
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.bus = "Master"
	_music_b.volume_db = MUSIC_SILENT_DB
	add_child(_music_b)

	_active_player = _music_a
	if _music_tracks.has("sanctuary"):
		_music_state = "sanctuary"
		_active_player.stream = _music_tracks["sanctuary"] as AudioStream
		_active_player.volume_db = MUSIC_BASE_DB
		_active_player.play()


func _synthesize_fallbacks() -> void:
	clips["swing_light"] = _make_noise_sweep(0.14, 0.25, 0.05, 0.45)
	clips["swing_heavy"] = _make_noise_sweep(0.24, 0.4, 0.03, 0.6)
	clips["hit_impact"] = _make_tone_burst(0.15, 165.0, 52.0, 0.65, 0.35)
	clips["parry_clang"] = _make_bell_clang(0.38, [880.0, 1340.0, 2120.0], 0.55)
	clips["riposte_crit"] = _make_bell_clang(0.55, [440.0, 880.0, 1320.0], 0.72)
	clips["dodge_whoosh"] = _make_noise_sweep(0.18, 0.35, 0.08, 0.32)
	clips["rune_fire"] = _make_tone_burst(0.32, 320.0, 95.0, 0.42, 0.45)
	clips["rune_frost"] = _make_bell_clang(0.36, [1046.0, 1568.0, 2637.0], 0.32)
	clips["rune_wind"] = _make_noise_sweep(0.28, 0.2, 0.04, 0.42)
	clips["synergy_boom"] = _make_tone_burst(0.45, 240.0, 42.0, 0.72, 0.5)
	clips["discovery_chime"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.11, 0.38)
	clips["gather_hit"] = _make_tone_burst(0.12, 260.0, 110.0, 0.45, 0.22)
	clips["build_place"] = _make_tone_burst(0.16, 190.0, 80.0, 0.5, 0.18)
	clips["heal_chime"] = _make_arpeggio([440.0, 554.37, 659.25], 0.09, 0.32)
	clips["oil_coat"] = _make_noise_sweep(0.22, 0.15, 0.05, 0.3)
	clips["player_hurt"] = _make_tone_burst(0.2, 140.0, 48.0, 0.6, 0.4)
	clips["ui_click"] = _make_tone_burst(0.05, 720.0, 520.0, 0.22, 0.0)


func _finalize_wav(samples: PackedByteArray, looping: bool = false) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(samples.size() / 2.0)
	return wav


func _write_sample(buf: PackedByteArray, idx: int, val: float) -> void:
	var clamped: float = clampf(val, -1.0, 1.0)
	var s: int = int(clamped * 32767.0)
	buf.encode_s16(idx * 2, s)


func _make_tone_burst(duration: float, freq_start: float, freq_end: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(count * 2)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / maxf(float(count), 1.0)
		var env: float = pow(1.0 - t, 1.8)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone: float = sin(phase)
		var noise: float = rng.randf_range(-1.0, 1.0)
		_write_sample(buf, i, (tone * (1.0 - noise_mix) + noise * noise_mix) * env * amp)
	return _finalize_wav(buf)


func _make_noise_sweep(duration: float, alpha_start: float, alpha_end: float, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(count * 2)
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / maxf(float(count), 1.0)
		var env: float = sin(t * PI)
		var alpha: float = lerpf(alpha_start, alpha_end, t)
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp += alpha * (raw - lp)
		_write_sample(buf, i, lp * env * amp * 2.2)
	return _finalize_wav(buf)


func _make_bell_clang(duration: float, freqs: Array, amp: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(count * 2)
	var inv: float = 1.0 / maxf(float(freqs.size()), 1.0)
	for i in range(count):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var t: float = float(i) / maxf(float(count), 1.0)
		var env: float = pow(1.0 - t, 2.2)
		var sum: float = 0.0
		for f in freqs:
			sum += sin(TAU * float(f) * sec)
		_write_sample(buf, i, sum * inv * env * amp)
	return _finalize_wav(buf)


func _make_arpeggio(freqs: Array, note_len: float, amp: float) -> AudioStreamWAV:
	var note_samples: int = int(note_len * float(SAMPLE_RATE))
	var total: int = note_samples * freqs.size()
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(total * 2)
	for n in range(freqs.size()):
		var freq: float = float(freqs[n])
		for i in range(note_samples):
			var idx: int = n * note_samples + i
			var t: float = float(i) / maxf(float(note_samples), 1.0)
			var env: float = minf(1.0, t * 14.0) * pow(1.0 - t, 1.3)
			var sec: float = float(i) / float(SAMPLE_RATE)
			var s: float = (sin(TAU * freq * sec) + 0.25 * sin(TAU * freq * 2.0 * sec)) * 0.8
			_write_sample(buf, idx, s * env * amp)
	return _finalize_wav(buf)
