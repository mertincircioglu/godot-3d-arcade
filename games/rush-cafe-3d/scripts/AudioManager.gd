extends Node

const AUDIO_DIR := "res://assets/audio/"

const SOUND_SPECS := {
	"barista_move_loop": {"file": "sfx_barista_move_loop.wav", "bus": "Ambience", "loop": true},
	"item_pickup": {"file": "sfx_item_pickup.wav", "bus": "SFX", "loop": false},
	"brew_loop": {"file": "sfx_brew_loop.wav", "bus": "SFX", "loop": false},
	"brew_ready": {"file": "sfx_brew_ready.wav", "bus": "SFX", "loop": false},
	"serve_chime": {"file": "sfx_serve_chime.wav", "bus": "SFX", "loop": false},
	"serve_combo_chime": {"file": "sfx_serve_combo_chime.wav", "bus": "SFX", "loop": false},
	"invalid_warning": {"file": "sfx_invalid_warning.wav", "bus": "SFX", "loop": false},
	"ui_click": {"file": "sfx_ui_click.wav", "bus": "UI", "loop": false},
	"win_jingle": {"file": "sfx_win_jingle.wav", "bus": "SFX", "loop": false},
	"loss_jingle": {"file": "sfx_loss_jingle.wav", "bus": "SFX", "loop": false},
	"powerup_collect": {"file": "sfx_powerup_collect.wav", "bus": "SFX", "loop": false},
	"star_pop": {"file": "sfx_star_pop.wav", "bus": "SFX", "loop": false},
	"patience_lost": {"file": "sfx_patience_lost.wav", "bus": "SFX", "loop": false},
	"urgent_tick": {"file": "sfx_urgent_tick.wav", "bus": "SFX", "loop": false},
}

var _players: Dictionary = {}
var _streams: Dictionary = {}
var _volume_percent: float = 80.0
var _muted: bool = false
var _move_gain: float = 0.0
var _last_invalid_ms: int = -1000
var played_history: Array[String] = []


func _ready() -> void:
	_ensure_buses_ready()
	_create_players()
	reload_streams()
	set_master_volume_percent(_volume_percent)
	set_muted(false)


func _ensure_buses_ready() -> void:
	if AudioServer.get_bus_index("Master") < 0:
		return
	var master_idx := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master_idx) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -1.0
		limiter.threshold_db = -3.0
		AudioServer.add_bus_effect(master_idx, limiter)


func _create_players() -> void:
	for key in SOUND_SPECS.keys():
		var spec: Dictionary = SOUND_SPECS[key]
		var player := AudioStreamPlayer.new()
		player.name = "Player_" + key
		var bus_name: String = spec["bus"]
		if AudioServer.get_bus_index(bus_name) >= 0:
			player.bus = bus_name
		else:
			player.bus = "Master"
		add_child(player)
		_players[key] = player


func reload_streams() -> void:
	_streams.clear()
	for key in SOUND_SPECS.keys():
		var spec: Dictionary = SOUND_SPECS[key]
		var path: String = AUDIO_DIR + spec["file"]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStreamWAV and bool(spec["loop"]):
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				if wav.data.size() >= 2:
					wav.loop_end = wav.data.size() / 2
			_streams[key] = stream
			var player: AudioStreamPlayer = _players[key]
			player.stream = stream


func has_all_streams() -> bool:
	for key in SOUND_SPECS.keys():
		if not _streams.has(key) or _streams[key] == null:
			return false
	return true


func get_missing_streams() -> Array[String]:
	var missing: Array[String] = []
	for key in SOUND_SPECS.keys():
		if not _streams.has(key) or _streams[key] == null:
			missing.append(SOUND_SPECS[key]["file"])
	return missing


func set_master_volume_percent(percent: float) -> void:
	_volume_percent = clamp(percent, 0.0, 100.0)
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		if _volume_percent <= 0.01:
			AudioServer.set_bus_volume_db(master_idx, -80.0)
		else:
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(_volume_percent / 100.0))


func get_volume_percent() -> float:
	return _volume_percent


func set_muted(muted: bool) -> void:
	_muted = muted
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, _muted)


func is_muted() -> bool:
	return _muted


func _play_one_shot(key: String, pitch_scale: float = 1.0) -> void:
	played_history.append(key)
	var player: AudioStreamPlayer = _players.get(key, null)
	if player == null or player.stream == null:
		return
	player.stop()
	player.pitch_scale = pitch_scale
	player.volume_db = 0.0
	player.play()


func set_barista_moving(_moving: bool, _delta: float) -> void:
	# Continuous movement drone disabled for cleaner WebGL & desktop audio UX.
	_move_gain = 0.0
	var player: AudioStreamPlayer = _players.get("barista_move_loop", null)
	if player != null and player.playing:
		player.stop()


func is_move_loop_playing() -> bool:
	var player: AudioStreamPlayer = _players.get("barista_move_loop", null)
	return player != null and player.playing


func play_pickup(pitch_scale: float = 1.0) -> void:
	_play_one_shot("item_pickup", pitch_scale)


func start_brew_loop() -> void:
	played_history.append("brew_loop")
	var player: AudioStreamPlayer = _players.get("brew_loop", null)
	if player == null or player.stream == null:
		return
	player.stop()
	player.pitch_scale = 1.0
	player.volume_db = 0.0
	player.play()


func stop_brew_loop() -> void:
	var player: AudioStreamPlayer = _players.get("brew_loop", null)
	if player != null and player.playing:
		player.stop()


func play_brew_ready() -> void:
	stop_brew_loop()
	_play_one_shot("brew_ready", 1.0)


func play_serve(is_combo: bool) -> void:
	if is_combo:
		_play_one_shot("serve_combo_chime", 1.0)
	else:
		_play_one_shot("serve_chime", 1.0)


func play_invalid_warning() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_invalid_ms < 150:
		return
	_last_invalid_ms = now_ms
	_play_one_shot("invalid_warning", 1.0)


func play_ui_click() -> void:
	_play_one_shot("ui_click", 1.0)


func play_win() -> void:
	stop_all_gameplay_audio()
	_play_one_shot("win_jingle", 1.0)


func play_loss() -> void:
	stop_all_gameplay_audio()
	_play_one_shot("loss_jingle", 1.0)


func play_powerup_collect() -> void:
	_play_one_shot("powerup_collect", 1.0)


func play_star_pop(pitch_scale: float = 1.0) -> void:
	_play_one_shot("star_pop", pitch_scale)


func play_patience_lost() -> void:
	_play_one_shot("patience_lost", 1.0)


func play_urgent_tick(pitch_scale: float = 1.0) -> void:
	_play_one_shot("urgent_tick", pitch_scale)


func stop_all_gameplay_audio() -> void:
	_move_gain = 0.0
	for key in _players.keys():
		if key == "ui_click":
			continue
		var player: AudioStreamPlayer = _players[key]
		if player != null and player.playing:
			player.stop()


func get_active_player_count() -> int:
	var count := 0
	for key in _players.keys():
		var player: AudioStreamPlayer = _players[key]
		if player != null and player.playing:
			count += 1
	return count


func get_player_count() -> int:
	return _players.size()


func clear_history() -> void:
	played_history.clear()
