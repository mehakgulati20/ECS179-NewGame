## Tiny procedural sound bank.
extends Node

const MIX_RATE := 22050
const VOICES := 8

var muted := false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _no_audio_device := AudioServer.get_driver_name() == "Dummy"


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_streams[&"pulse"] = _tone(0.22, 220.0, 90.0, 0.55, 0.15)
	_streams[&"hit"] = _tone(0.18, 110.0, 50.0, 0.7, 0.6)
	_streams[&"kill"] = _tone(0.14, 660.0, 990.0, 0.35, 0.05)
	_streams[&"ember"] = _tone(0.08, 880.0, 1320.0, 0.25, 0.0)
	_streams[&"denied"] = _tone(0.12, 140.0, 120.0, 0.35, 0.4)
	_streams[&"buy"] = _tone(0.18, 520.0, 780.0, 0.35, 0.0)


func play(sound: StringName, pitch_jitter := 0.06) -> void:
	if muted or _no_audio_device or not _streams.has(sound):
		return
	var player := _players[_next_voice]
	_next_voice = (_next_voice + 1) % _players.size()
	player.stream = _streams[sound]
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


## Sine sweep from `start_hz` to `end_hz` with a fast attack, exponential decay and an optional share of noise (0..1) for rougher, impact-like sounds.
func _tone(seconds: float, start_hz: float, end_hz: float, volume: float, noise: float) -> AudioStreamWAV:
	var count := int(seconds * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var hz := lerpf(start_hz, end_hz, t)
		phase += TAU * hz / MIX_RATE
		var envelope := minf(t * 40.0, 1.0) * exp(-4.0 * t)
		var sample := (sin(phase) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise) * envelope * volume
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


## Stop playbacks before shutdown; otherwise in-flight AudioStreamPlaybackWAV objects are reported as leaked when the game quits mid-sound (found by the smoke test).
func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	_streams.clear()
