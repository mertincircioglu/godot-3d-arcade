extends Node

const AUDIO_DIR := "res://assets/audio/"
const SOUND_SPECS := {
	"skiff_wind_loop": {"file": "sfx_skiff_wind_loop.wav", "bus": "Ambience", "loop": true},
	"recharge_loop": {"file": "sfx_recharge_loop.wav", "bus": "SFX", "loop": false},
	"recharge_complete": {"file": "sfx_recharge_complete.wav", "bus": "SFX", "loop": false},
	"parcel_pickup": {"file": "sfx_parcel_pickup.wav", "bus": "SFX", "loop": false},
	"delivery_chime": {"file": "sfx_delivery_chime.wav", "bus": "SFX", "loop": false},
	"invalid_warning": {"file": "sfx_invalid_warning.wav", "bus": "SFX", "loop": false},
	"ui_click": {"file": "sfx_ui_click.wav", "bus": "UI", "loop": false},
	"win_jingle": {"file": "sfx_win_jingle.wav", "bus": "SFX", "loop": false},
	"loss_jingle": {"file": "sfx_loss_jingle.wav", "bus": "SFX", "loop": false},
	"powerup_collect": {"file": "sfx_powerup_collect.wav", "bus": "SFX", "loop": false},
	"combo_chime": {"file": "sfx_combo_chime.wav", "bus": "SFX", "loop": false},
	"lightning_warning": {"file": "sfx_lightning_warning.wav", "bus": "SFX", "loop": false},
	"lightning_hit": {"file": "sfx_lightning_hit.wav", "bus": "SFX", "loop": false},
	"star_pop": {"file": "sfx_star_pop.wav", "bus": "SFX", "loop": false},
}

var _players: Dictionary = {}
var _streams: Dictionary = {}
var _volume_percent: float = 80.0
var _is_muted: bool = false
var _last_warning_msec: int = -1000
var _wind_moving: bool = false
var _wind_urgent: bool = false
var _wind_target_pitch: float = 1.0
var _wind_target_db: float = 0.0


func _ready() -> void:
	_setup_players()
	set_master_volume_percent(_volume_percent)
	set_muted(_is_muted)


func _setup_players() -> void:
	for sound_id: String in SOUND_SPECS.keys():
		var spec: Dictionary = SOUND_SPECS[sound_id]
		var player := AudioStreamPlayer.new()
		player.name = "Player_" + sound_id
		player.bus = spec["bus"]
		add_child(player)
		_players[sound_id] = player

		var path: String = AUDIO_DIR + spec["file"]
		var stream := _load_wav_stream(path, bool(spec["loop"]))
		if stream != null:
			_streams[sound_id] = stream
			player.stream = stream


func _load_wav_stream(path: String, should_loop: bool) -> AudioStream:
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	elif FileAccess.file_exists(path):
		stream = AudioStreamWAV.load_from_file(path)
	if stream is AudioStreamWAV and should_loop:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.mix_rate > 0:
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels := 2 if wav.stereo else 1
			var sample_count := int(wav.data.size() / (bytes_per_sample * channels))
			if sample_count > 0:
				wav.loop_end = sample_count
	return stream


func reload_streams() -> void:
	for sound_id: String in SOUND_SPECS.keys():
		var spec: Dictionary = SOUND_SPECS[sound_id]
		var path: String = AUDIO_DIR + spec["file"]
		var stream := _load_wav_stream(path, bool(spec["loop"]))
		if stream != null:
			_streams[sound_id] = stream
			(_players[sound_id] as AudioStreamPlayer).stream = stream


func has_all_streams() -> bool:
	for sound_id: String in SOUND_SPECS.keys():
		if not _streams.has(sound_id) or _streams[sound_id] == null:
			return false
	return true


func get_loaded_sound_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: String in _streams.keys():
		if _streams[k] != null:
			ids.append(k)
	return ids


func get_player(sound_id: String) -> AudioStreamPlayer:
	return _players.get(sound_id, null) as AudioStreamPlayer


func _process(delta: float) -> void:
	var wind_player := get_player("skiff_wind_loop")
	if wind_player != null and wind_player.playing:
		wind_player.pitch_scale = lerpf(wind_player.pitch_scale, _wind_target_pitch, minf(1.0, delta * 8.0))
		wind_player.volume_db = lerpf(wind_player.volume_db, _wind_target_db, minf(1.0, delta * 8.0))


func _recompute_wind_targets() -> void:
	var base_pitch := 1.12 if _wind_moving else 1.0
	var base_db := 2.5 if _wind_moving else 0.0
	if _wind_urgent:
		base_pitch += 0.10
		base_db += 1.0
	_wind_target_pitch = base_pitch
	_wind_target_db = base_db


func start_wind_loop() -> void:
	# Continuous movement/wind drone intentionally disabled for clean WebGL audio experience.
	stop_wind_loop()


func stop_wind_loop() -> void:
	var wind_player := get_player("skiff_wind_loop")
	if wind_player != null and wind_player.playing:
		wind_player.stop()


func pause_gameplay_loops() -> void:
	stop_wind_loop()
	stop_recharge_loop()


func resume_gameplay_loops() -> void:
	pass


func set_wind_moving(is_moving: bool) -> void:
	_wind_moving = is_moving


func set_urgent_mode(is_urgent: bool) -> void:
	_wind_urgent = is_urgent


func start_recharge_loop() -> void:
	var p := get_player("recharge_loop")
	if p != null and p.stream != null and not p.playing:
		p.play()


func stop_recharge_loop() -> void:
	var p := get_player("recharge_loop")
	if p != null and p.playing:
		p.stop()


func play_sfx(sound_id: String) -> void:
	if sound_id == "invalid_warning":
		var now := Time.get_ticks_msec()
		if now - _last_warning_msec < 150:
			return
		_last_warning_msec = now
	var p := get_player(sound_id)
	if p != null and p.stream != null:
		p.stop()
		p.play()


func stop_all_for_restart() -> void:
	for sound_id: String in _players.keys():
		var p := _players[sound_id] as AudioStreamPlayer
		if p != null and p.playing:
			p.stop()
	var wind_player := get_player("skiff_wind_loop")
	if wind_player != null:
		wind_player.pitch_scale = 1.0
		wind_player.volume_db = 0.0
	_wind_moving = false
	_wind_urgent = false
	_wind_target_pitch = 1.0
	_wind_target_db = 0.0
	_last_warning_msec = -1000


func set_master_volume_percent(percent: float) -> void:
	_volume_percent = clampf(percent, 0.0, 100.0)
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var db := -80.0 if _volume_percent <= 0.01 else linear_to_db(_volume_percent / 100.0)
		AudioServer.set_bus_volume_db(master_idx, db)


func get_master_volume_percent() -> float:
	return _volume_percent


func set_muted(muted: bool) -> void:
	_is_muted = muted
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, _is_muted)


func is_muted() -> bool:
	return _is_muted


func toggle_muted() -> bool:
	set_muted(not _is_muted)
	return _is_muted
