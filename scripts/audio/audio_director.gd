class_name AudioDirector
extends Node
## All music and effects are synthesized into PCM buffers at startup. No
## external samples, fonts, or audio licences are required.

const RATE: int = 22050
const MUSIC_RATE: int = 11025

var audio_enabled: bool = true
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _engine_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _last_played: Dictionary = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or "--no-audio" in OS.get_cmdline_user_args():
		audio_enabled = false
		return
	_build_streams()
	for i: int in 16:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%02d" % i
		add_child(player)
		_pool.append(player)
	_engine_player = AudioStreamPlayer.new()
	_engine_player.name = "EngineLoop"
	add_child(_engine_player)
	_engine_player.stream = _streams["engine"]
	_engine_player.volume_db = -30.0
	_engine_player.play()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "AmbientMusic"
	add_child(_music_player)
	_music_player.stream = _streams["music"]
	_music_player.volume_db = -19.0
	_music_player.play()


func _build_streams() -> void:
	_streams["laser"] = _synth_laser(0.16, 1080.0, 310.0, false)
	_streams["enemy_laser"] = _synth_laser(0.2, 470.0, 145.0, true)
	_streams["missile_launch"] = _synth_laser(0.48, 180.0, 640.0, true)
	_streams["hit"] = _synth_hit(0.11, 880.0, 28.0)
	_streams["shield_hit"] = _synth_hit(0.16, 1320.0, 16.0)
	_streams["explosion"] = _synth_explosion(0.95, 1.0)
	_streams["explosion_big"] = _synth_explosion(1.45, 0.72)
	_streams["hurt"] = _synth_explosion(0.24, 1.7)
	_streams["pickup"] = _synth_pickup()
	_streams["dock"] = _synth_chord()
	_streams["ui"] = _synth_ui()
	_streams["engine"] = _synth_engine_loop()
	_streams["music"] = _synth_music()


func _wav(samples: PackedFloat32Array, rate: int = RATE, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		var value: float = clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(round(value * 32767.0)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


func _synth_laser(duration: float, start_hz: float, end_hz: float, harsh: bool) -> AudioStreamWAV:
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(start_hz) + 17
	for i: int in count:
		var t: float = float(i) / float(RATE)
		var u: float = t / duration
		var frequency: float = lerpf(start_hz, end_hz, pow(u, 0.55))
		phase += frequency / float(RATE)
		var env: float = minf(t * 220.0, 1.0) * exp(-t * (12.0 if not harsh else 9.0))
		var value: float = sin(TAU * phase)
		if harsh:
			value = value * 0.58 + sin(TAU * phase * 0.5) * 0.25 + signf(sin(TAU * phase * 1.5)) * 0.16
		else:
			value = value * 0.68 + sin(TAU * phase * 2.0) * 0.24 + sin(TAU * phase * 0.5) * 0.08
		value += rng.randf_range(-1.0, 1.0) * 0.08 * (1.0 - u)
		samples[i] = value * env * 0.42
	return _wav(samples)


func _synth_hit(duration: float, ping_hz: float, decay: float) -> AudioStreamWAV:
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ping_hz)
	for i: int in count:
		var t: float = float(i) / float(RATE)
		var env: float = exp(-t * decay) * minf(t * 500.0, 1.0)
		var ping: float = sin(TAU * ping_hz * t * (1.0 + 0.08 * exp(-t * 30.0)))
		var tick: float = rng.randf_range(-1.0, 1.0) * exp(-t * 90.0)
		samples[i] = (ping * 0.55 + tick * 0.45) * env * 0.44
	return _wav(samples)


func _synth_explosion(duration: float, pitch: float) -> AudioStreamWAV:
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(duration * 1000.0) + 431
	var low_noise: float = 0.0
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / float(RATE)
		var u: float = t / duration
		var frequency: float = lerpf(82.0, 23.0, u) * pitch
		phase += frequency / float(RATE)
		var noise: float = rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, noise, 0.1 + 0.12 * (1.0 - u))
		var env: float = minf(t * 160.0, 1.0) * exp(-t * (4.6 / duration + 1.3))
		var value: float = low_noise * 0.72 + sin(TAU * phase) * 0.55 + sin(TAU * phase * 0.5) * 0.23
		samples[i] = value * env * 0.68
	return _wav(samples)


func _synth_pickup() -> AudioStreamWAV:
	var duration: float = 0.36
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t: float = float(i) / float(RATE)
		var gate: float = 0.0 if t < 0.12 else 1.0
		var frequency: float = 660.0 if t < 0.12 else 990.0
		var local_t: float = t if t < 0.12 else t - 0.12
		var env: float = minf(t * 250.0, 1.0) * exp(-local_t * 12.0) * gate
		samples[i] = (sin(TAU * frequency * t) + 0.3 * sin(TAU * frequency * 2.0 * t)) * env * 0.33
	return _wav(samples)


func _synth_chord() -> AudioStreamWAV:
	var duration: float = 1.15
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [146.83, 220.0, 293.66, 369.99, 440.0]
	for i: int in count:
		var t: float = float(i) / float(RATE)
		var env: float = minf(t * 28.0, 1.0) * exp(-t * 2.6)
		var value: float = 0.0
		for j: int in notes.size():
			value += sin(TAU * notes[j] * t + float(j) * 0.3) / float(j + 1)
		samples[i] = value * env * 0.22
	return _wav(samples)


func _synth_ui() -> AudioStreamWAV:
	var duration: float = 0.07
	var count: int = int(duration * RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t: float = float(i) / float(RATE)
		samples[i] = sin(TAU * 840.0 * t) * exp(-t * 70.0) * 0.22
	return _wav(samples)


func _synth_engine_loop() -> AudioStreamWAV:
	var count: int = RATE / 2
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t: float = float(i) / float(RATE)
		# 54 Hz, 108 Hz, and 162 Hz complete whole cycles in half a second.
		var value: float = sin(TAU * 54.0 * t) * 0.5 + sin(TAU * 108.0 * t) * 0.28 + sin(TAU * 162.0 * t + 0.7) * 0.16
		value += sin(TAU * 54.0 * t * 3.0 + 0.4) * 0.07
		samples[i] = value * 0.24
	return _wav(samples, RATE, true)


func _synth_music() -> AudioStreamWAV:
	var duration: float = 8.0
	var count: int = int(duration * MUSIC_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var pad_notes: Array[float] = [73.416, 110.0, 174.614, 220.0, 329.628]
	var arp_notes: Array[float] = [293.665, 440.0, 349.228, 523.251, 392.0, 440.0, 587.33, 440.0]
	for i: int in count:
		var t: float = float(i) / float(MUSIC_RATE)
		var swell: float = 0.68 + 0.32 * sin(TAU * t / duration)
		var pad: float = 0.0
		for j: int in pad_notes.size():
			pad += sin(TAU * pad_notes[j] * t + float(j) * 0.65 + sin(TAU * 0.08 * t) * 0.4) * (0.17 / float(j + 1))
		var step: float = 0.25
		var step_index: int = int(t / step) % arp_notes.size()
		var local_time: float = fmod(t, step)
		var arp_env: float = minf(local_time * 180.0, 1.0) * exp(-local_time * 7.5)
		var arp_frequency: float = arp_notes[step_index]
		var arp: float = (sin(TAU * arp_frequency * t) + 0.25 * sin(TAU * arp_frequency * 2.0 * t)) * arp_env * 0.105
		var low_bass: float = sin(TAU * 36.708 * t) * 0.09
		# Gentle fades make the loop boundary silent rather than clicky.
		var edge: float = smoothstep(0.0, 0.08, t) * smoothstep(0.0, 0.08, duration - t)
		samples[i] = (pad * swell + arp + low_bass) * edge
	return _wav(samples, MUSIC_RATE, true)


func play(sfx_name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not audio_enabled or not _streams.has(sfx_name) or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_next_player]
	_next_player = (_next_player + 1) % _pool.size()
	player.stream = _streams[sfx_name]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func set_engine(throttle: float, boost: bool) -> void:
	if not audio_enabled or _engine_player == null:
		return
	_engine_player.volume_db = lerpf(-28.0, -10.0, clampf(throttle, 0.0, 1.0)) + (4.0 if boost else 0.0)
	_engine_player.pitch_scale = 0.8 + clampf(throttle, 0.0, 1.0) * 0.34 + (0.16 if boost else 0.0)


func set_music_ducking(ducked: bool) -> void:
	if not audio_enabled or _music_player == null:
		return
	_music_player.volume_db = -27.0 if ducked else -19.0
