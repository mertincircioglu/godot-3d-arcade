extends Node

const AUDIO_DIR := "res://assets/audio/"

const SOUND_BUS_MAP := {
	"sfx_spirit_glide_loop": "Ambience",
	"sfx_mirror_rotate": "SFX",
	"sfx_sluice_open": "SFX",
	"sfx_sluice_close": "SFX",
	"sfx_flower_bloom": "SFX",
	"sfx_invalid_warning": "SFX",
	"sfx_ui_click": "UI",
	"sfx_win_jingle": "SFX",
	"sfx_loss_jingle": "SFX",
	"sfx_pickup_bonus": "SFX",
	"sfx_combo_chime": "SFX",
	"sfx_hint_chime": "SFX",
	"sfx_star_earn": "SFX",
	"sfx_cloud_block": "SFX",
	"sfx_prism_filter": "SFX",
}

var _players: Dictionary = {}
var _streams: Dictionary = {}
var _muted: bool = false
var _volume_percent: float = 80.0
var _last_warning_ms: int = -1000


func _ready() -> void:
	_ensure_bus_setup()
	reload_streams()
	_apply_master_audio_state()


func _ensure_bus_setup() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var has_limiter := false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var limiter := AudioEffectLimiter.new()
			limiter.ceiling_db = -1.0
			limiter.threshold_db = -3.0
			AudioServer.add_bus_effect(master_idx, limiter)


func reload_streams() -> void:
	for raw_id in SOUND_BUS_MAP.keys():
		var sound_id := String(raw_id)
		var bus_name: String = SOUND_BUS_MAP[sound_id]
		var player: AudioStreamPlayer
		if _players.has(sound_id):
			player = _players[sound_id]
		else:
			player = AudioStreamPlayer.new()
			player.name = sound_id
			add_child(player)
			_players[sound_id] = player
		player.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else "Master"

		var path: String = AUDIO_DIR + sound_id + ".wav"
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStreamWAV and sound_id == "sfx_spirit_glide_loop":
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var sample_count := wav.data.size() / 2
				if wav.stereo:
					sample_count /= 2
				wav.loop_begin = 0
				wav.loop_end = max(1, sample_count)
			_streams[sound_id] = stream
			player.stream = stream


func has_all_streams_loaded() -> bool:
	for sound_id in SOUND_BUS_MAP.keys():
		if not _streams.has(sound_id) or _streams[sound_id] == null:
			return false
	return true


func get_loaded_stream_names() -> Array[String]:
	var names: Array[String] = []
	for sound_id in _streams.keys():
		if _streams[sound_id] != null:
			names.append(sound_id)
	return names


func get_player(sound_id: String) -> AudioStreamPlayer:
	return _players.get(sound_id, null)


func _play_one_shot(sound_id: String) -> void:
	var player: AudioStreamPlayer = _players.get(sound_id, null)
	if player == null or player.stream == null:
		return
	player.stop()
	player.play()


func start_glide_loop() -> void:
	# Movement drone disabled for clean, non-fatiguing puzzle audio
	stop_glide_loop()


func stop_glide_loop() -> void:
	var player: AudioStreamPlayer = _players.get("sfx_spirit_glide_loop", null)
	if player != null and player.playing:
		player.stop()


func update_glide_movement(_is_moving: bool, _delta: float, _urgent: bool = false) -> void:
	# Movement drone disabled
	pass


func play_mirror_rotate() -> void:
	_play_one_shot("sfx_mirror_rotate")


func play_sluice_toggle(is_open: bool) -> void:
	_play_one_shot("sfx_sluice_open" if is_open else "sfx_sluice_close")


func play_flower_bloom() -> void:
	_play_one_shot("sfx_flower_bloom")


func play_pickup_bonus() -> void:
	_play_one_shot("sfx_pickup_bonus")


func play_combo_chime() -> void:
	_play_one_shot("sfx_combo_chime")


func play_hint_chime() -> void:
	_play_one_shot("sfx_hint_chime")


func play_star_earn() -> void:
	_play_one_shot("sfx_star_earn")


func play_cloud_block() -> void:
	_play_one_shot("sfx_cloud_block")


func play_prism_filter() -> void:
	_play_one_shot("sfx_prism_filter")


func play_invalid_warning() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_warning_ms < 150:
		return
	_last_warning_ms = now_ms
	_play_one_shot("sfx_invalid_warning")


func play_ui_click() -> void:
	_play_one_shot("sfx_ui_click")


func play_win() -> void:
	stop_glide_loop()
	_play_one_shot("sfx_win_jingle")


func play_loss() -> void:
	stop_glide_loop()
	_play_one_shot("sfx_loss_jingle")


func stop_all_on_restart() -> void:
	for player in _players.values():
		if player is AudioStreamPlayer:
			(player as AudioStreamPlayer).stop()
	var glide: AudioStreamPlayer = _players.get("sfx_spirit_glide_loop", null)
	if glide != null:
		glide.pitch_scale = 1.0
		glide.volume_db = 0.0


func set_muted(muted: bool) -> void:
	_muted = muted
	_apply_master_audio_state()


func is_muted() -> bool:
	return _muted


func set_volume_percent(percent: float) -> void:
	_volume_percent = clampf(percent, 0.0, 100.0)
	_apply_master_audio_state()


func get_volume_percent() -> float:
	return _volume_percent


func _apply_master_audio_state() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx < 0:
		return
	AudioServer.set_bus_mute(master_idx, _muted)
	var db := -80.0 if _volume_percent <= 0.01 else linear_to_db(_volume_percent / 100.0)
	AudioServer.set_bus_volume_db(master_idx, db)
