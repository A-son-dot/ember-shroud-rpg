extends Node
## Lightweight procedural audio synthesizer (zero external audio files needed).
## Pre-synthesizes 16-bit mono 22050 Hz WAV clips on startup and plays via a pooled AudioStreamPlayer array.
## Autoload singleton — intentionally omits class_name.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 8

var clips: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	for i in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		pool.append(p)
	_synthesize_all()


func play(sound_name: String, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if not clips.has(sound_name) or pool.is_empty():
		return
	var p: AudioStreamPlayer = pool[next_player_idx]
	next_player_idx = (next_player_idx + 1) % pool.size()
	p.stream = clips[sound_name] as AudioStreamWAV
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.5, 1.0 + rng.randf_range(-pitch_jitter, pitch_jitter))
	p.play()


func _synthesize_all() -> void:
	clips["swing_light"] = _make_noise_sweep(0.14, 0.25, 0.05, 0.45)
	clips["swing_heavy"] = _make_noise_sweep(0.24, 0.4, 0.03, 0.6)
	clips["hit_impact"] = _make_tone_burst(0.15, 165.0, 52.0, 0.65, 0.35)
	clips["parry_clang"] = _make_bell_clang(0.38, [880.0, 1340.0, 2120.0], 0.55)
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


func _finalize_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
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
