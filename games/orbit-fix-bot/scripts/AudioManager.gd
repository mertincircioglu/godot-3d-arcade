extends Node
## Central audio singleton managing Ambience, SFX, and UI players without stacking.

const AUDIO_DIR := "res://assets/audio/"
const AUDIO_FILES := {
	"hover_hum": "sfx_hover_hum.wav",
	"cryo_charge_loop": "sfx_cryo_charge_loop.wav",
	"cryo_complete": "sfx_cryo_complete.wav",
	"extinguish_spray": "sfx_extinguish_spray.wav",
	"arc_weld": "sfx_arc_weld.wav",
	"invalid_warning": "sfx_invalid_warning.wav",
	"ui_click": "sfx_ui_click.wav",
	"win_jingle": "sfx_win_jingle.wav",
	"loss_jingle": "sfx_loss_jingle.wav",
	"powerup_pickup": "sfx_powerup_pickup.wav",
	"combo_up": "sfx_combo_up.wav",
	"meteor_warn": "sfx_meteor_warn.wav",
	"meteor_impact": "sfx_meteor_impact.wav",
	"fire_spread": "sfx_fire_spread.wav",
	"star_earn": "sfx_star_earn.wav",
	"urgent_tick": "sfx_urgent_tick.wav",
}

const INVALID_COOLDOWN_MS := 150

var _streams: Dictionary = {}
var _hover_player: AudioStreamPlayer
var _cryo_loop_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _sfx_secondary_player: AudioStreamPlayer
var _sfx_hazard_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer
var _jingle_player: AudioStreamPlayer

var _volume_percent: float = 80.0
var _is_muted: bool = false
var _last_invalid_ms: int = -1000
var _hover_target_active: bool = false
var _hover_fade: float = 0.0
var _hover_move_t: float = 0.0
var _urgency_active: bool = false
var _cryo_playing: bool = false


func _ready() -> void:
	_setup_players()
	reload_streams()
	apply_audio_settings()


func _setup_players() -> void:
	_hover_player = _create_player("HoverHumPlayer", &"Ambience")
	_cryo_loop_player = _create_player("CryoChargePlayer", &"SFX")
	_sfx_player = _create_player("SfxPrimaryPlayer", &"SFX")
	_sfx_secondary_player = _create_player("SfxSecondaryPlayer", &"SFX")
	_sfx_hazard_player = _create_player("SfxHazardPlayer", &"SFX")
	_ui_player = _create_player("UiClickPlayer", &"UI")
	_jingle_player = _create_player("JinglePlayer", &"SFX")


func _create_player(node_name: String, bus_name: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = _resolve_bus_name(bus_name)
	add_child(player)
	return player


func _resolve_bus_name(bus_name: StringName) -> StringName:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return bus_name
	return &"Master"


func reload_streams() -> void:
	_streams.clear()
	for key: String in AUDIO_FILES.keys():
		var file_path: String = AUDIO_DIR + AUDIO_FILES[key]
		var loaded: AudioStream = null
		if ResourceLoader.exists(file_path):
			loaded = load(file_path) as AudioStream
		elif FileAccess.file_exists(file_path):
			loaded = AudioStreamWAV.load_from_file(file_path)
		if loaded is AudioStreamWAV and key == "hover_hum":
			var wav := loaded as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var sample_count := int(round(wav.get_length() * float(wav.mix_rate)))
			if sample_count > 0:
				wav.loop_end = sample_count
		if loaded != null:
			_streams[key] = loaded


func has_all_streams() -> bool:
	for key: String in AUDIO_FILES.keys():
		if not _streams.has(key):
			return false
	return true


func get_loaded_stream_keys() -> Array[String]:
	var keys: Array[String] = []
	for key: String in _streams.keys():
		keys.append(key)
	return keys


func set_volume_percent(percent: float) -> void:
	_volume_percent = clampf(percent, 0.0, 100.0)
	apply_audio_settings()


func get_volume_percent() -> float:
	return _volume_percent


func set_muted(muted: bool) -> void:
	_is_muted = muted
	apply_audio_settings()


func is_muted() -> bool:
	return _is_muted


func apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx < 0:
		return
	var db := -80.0 if _volume_percent <= 0.0 else linear_to_db(_volume_percent / 100.0)
	AudioServer.set_bus_volume_db(master_idx, db)
	AudioServer.set_bus_mute(master_idx, _is_muted)


func _process(_delta: float) -> void:
	# Continuous hover movement drone intentionally disabled to prevent background hum fatigue.
	if _hover_player != null and _hover_player.playing:
		_hover_player.stop()


func set_hover_hum_active(_active: bool) -> void:
	_hover_target_active = false
	if _hover_player != null and _hover_player.playing:
		_hover_player.stop()


func set_urgency_mode(urgent: bool) -> void:
	_urgency_active = urgent


func update_hover_movement(_is_moving: bool, _delta: float) -> void:
	_hover_move_t = 0.0


func is_hover_hum_playing() -> bool:
	return _hover_player != null and _hover_player.playing


func start_cryo_charge() -> void:
	if _cryo_playing:
		return
	_cryo_playing = true
	if _streams.has("cryo_charge_loop"):
		_cryo_loop_player.stream = _streams["cryo_charge_loop"]
		_cryo_loop_player.play()


func stop_cryo_charge() -> void:
	_cryo_playing = false
	if _cryo_loop_player.playing:
		_cryo_loop_player.stop()


func is_cryo_charge_playing() -> bool:
	return _cryo_playing


func play_cryo_complete() -> void:
	stop_cryo_charge()
	_play_sfx_on(_sfx_secondary_player, "cryo_complete", 1.0)


func play_extinguish() -> void:
	_play_sfx_on(_sfx_player, "extinguish_spray", 1.0)


func play_weld() -> void:
	_play_sfx_on(_sfx_player, "arc_weld", 1.0)


func play_powerup() -> void:
	_play_sfx_on(_sfx_secondary_player, "powerup_pickup", 1.0)


func play_combo(combo_mult: int) -> void:
	var pitch := clampf(0.95 + float(combo_mult - 1) * 0.1, 1.0, 1.35)
	_play_sfx_on(_sfx_secondary_player, "combo_up", pitch)


func play_meteor_warn() -> void:
	_play_sfx_on(_sfx_hazard_player, "meteor_warn", 1.0)


func play_meteor_impact() -> void:
	_play_sfx_on(_sfx_hazard_player, "meteor_impact", 1.0)


func play_fire_spread() -> void:
	_play_sfx_on(_sfx_hazard_player, "fire_spread", 1.0)


func play_star_earn(star_index: int = 1) -> void:
	var pitch := 1.0 + float(maxi(0, star_index - 1)) * 0.12
	_play_sfx_on(_sfx_secondary_player, "star_earn", pitch)


func play_urgent_tick() -> void:
	_play_sfx_on(_sfx_hazard_player, "urgent_tick", 1.0)


func play_invalid_warning() -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_invalid_ms < INVALID_COOLDOWN_MS:
		return
	_last_invalid_ms = now_ms
	_play_sfx_on(_sfx_secondary_player, "invalid_warning", 1.0)


func play_ui_click() -> void:
	if _streams.has("ui_click"):
		_ui_player.stream = _streams["ui_click"]
		_ui_player.play()


func play_win() -> void:
	stop_gameplay_loops()
	if _streams.has("win_jingle"):
		_jingle_player.stream = _streams["win_jingle"]
		_jingle_player.play()


func play_loss() -> void:
	stop_gameplay_loops()
	if _streams.has("loss_jingle"):
		_jingle_player.stream = _streams["loss_jingle"]
		_jingle_player.play()


func stop_gameplay_loops() -> void:
	_hover_target_active = false
	_hover_fade = 0.0
	_hover_move_t = 0.0
	_urgency_active = false
	_cryo_playing = false
	if _hover_player.playing:
		_hover_player.stop()
	if _cryo_loop_player.playing:
		_cryo_loop_player.stop()


func reset_for_restart() -> void:
	stop_gameplay_loops()
	for player in [_sfx_player, _sfx_secondary_player, _sfx_hazard_player, _jingle_player]:
		if player.playing:
			player.stop()
	_hover_player.pitch_scale = 1.0
	_hover_player.volume_db = 0.0


func is_any_gameplay_loop_playing() -> bool:
	return _hover_player.playing or _cryo_loop_player.playing


func _play_sfx_on(player: AudioStreamPlayer, key: String, pitch: float) -> void:
	if _streams.has(key):
		player.stream = _streams[key]
		player.pitch_scale = pitch
		player.play()
