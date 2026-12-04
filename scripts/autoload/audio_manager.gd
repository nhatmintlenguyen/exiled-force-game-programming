extends Node
## AudioManager (F-19): Quản lý phát SFX polyphonic, vòng lặp bánh xích, nhạc nền BGM
## theo bối cảnh (menu / combat / boss), chống spam âm trùng frame và chỉnh âm lượng.

const POOL_SIZE := 16

const SFX_STREAMS := {
	"player_fire": preload("res://assets/audio/sfx/player_fire.ogg"),
	"enemy_fire": preload("res://assets/audio/sfx/enemy_fire.ogg"),
	"ricochet_01": preload("res://assets/audio/sfx/ricochet_01.ogg"),
	"ricochet_02": preload("res://assets/audio/sfx/ricochet_02.ogg"),
	"shell_impact": preload("res://assets/audio/sfx/shell_impact.ogg"),
	"wall_break": preload("res://assets/audio/sfx/wall_break.ogg"),
	"bomb_place": preload("res://assets/audio/sfx/bomb_place.ogg"),
	"bomb_explode": preload("res://assets/audio/sfx/bomb_explode.ogg"),
	"dash": preload("res://assets/audio/sfx/dash.ogg"),
	"dash_ready": preload("res://assets/audio/sfx/dash_ready.ogg"),
	"reload_start": preload("res://assets/audio/sfx/reload_start.ogg"),
	"reload_complete": preload("res://assets/audio/sfx/reload_complete.ogg"),
	"player_hit": preload("res://assets/audio/sfx/player_hit.ogg"),
	"player_destroyed": preload("res://assets/audio/sfx/player_destroyed.ogg"),
	"enemy_explode": preload("res://assets/audio/sfx/enemy_explode.ogg"),
	"siren_alert": preload("res://assets/audio/sfx/siren_alert.ogg"),
	"sniper_charge": preload("res://assets/audio/sfx/sniper_charge.ogg"),
	"sniper_fire": preload("res://assets/audio/sfx/sniper_fire.ogg"),
	"ui_click": preload("res://assets/audio/sfx/ui_click.ogg"),
	"ui_upgrade": preload("res://assets/audio/sfx/ui_upgrade.ogg"),
	"stage_clear": preload("res://assets/audio/sfx/stage_clear.ogg"),
	"stage_fail": preload("res://assets/audio/sfx/stage_fail.ogg"),
}

const TRACKS_STREAM := preload("res://assets/audio/sfx/tank_tracks_loop.ogg")

const BGM_STREAMS := {
	"menu": preload("res://assets/audio/music/bgm_menu.ogg"),
	"combat": preload("res://assets/audio/music/bgm_combat.ogg"),
	"boss": preload("res://assets/audio/music/bgm_boss.ogg"),
}

const COOLDOWNS_MSEC := {
	"wall_break": 70,
	"ricochet_01": 45,
	"ricochet_02": 45,
	"shell_impact": 45,
	"enemy_fire": 55,
	"enemy_explode": 60,
	"siren_alert": 180,
	"sniper_charge": 140,
	"sniper_fire": 80,
	"bomb_explode": 80,
}

const PITCH_RANDOM_KEYS := [
	"player_fire",
	"enemy_fire",
	"ricochet_01",
	"ricochet_02",
	"shell_impact",
	"wall_break",
	"enemy_explode",
]

var bgm_volume: float = 0.72
var sfx_volume: float = 0.85
var muted: bool = false

var current_music: String = ""
var tracks_playing: bool = false
var last_sfx_played: String = ""
var sfx_play_count: int = 0

var _bgm_player: AudioStreamPlayer
var _tracks_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _last_played_msec: Dictionary = {}
var _prev_stamina: float = 1.0


func _ready() -> void:
	_setup_audio_buses()
	_configure_stream_loops()
	_build_players()
	_connect_event_bus()
	_apply_bus_volumes()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_M or key_event.physical_keycode == KEY_M
		):
			toggle_mute()
			get_viewport().set_input_as_handled()


func _setup_audio_buses() -> void:
	for bus_name in ["BGM", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _configure_stream_loops() -> void:
	var tracks_ogg := TRACKS_STREAM as AudioStreamOggVorbis
	if tracks_ogg != null:
		tracks_ogg.loop = true
	for key in BGM_STREAMS:
		var stream := BGM_STREAMS[key] as AudioStreamOggVorbis
		if stream != null:
			stream.loop = true


func _build_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = "BGM"
	add_child(_bgm_player)

	_tracks_player = AudioStreamPlayer.new()
	_tracks_player.name = "TracksLoopPlayer"
	_tracks_player.bus = "SFX"
	_tracks_player.stream = TRACKS_STREAM
	_tracks_player.volume_db = -9.0
	add_child(_tracks_player)

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer%02d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)


func _connect_event_bus() -> void:
	EventBus.player_dash_started.connect(func(): play_sfx("dash", -2.0, 0.03))
	EventBus.player_stamina_changed.connect(_on_player_stamina_changed)
	EventBus.player_reload_started.connect(func(_dur: float): play_sfx("reload_start", -3.0, 0.03))
	EventBus.player_reload_completed.connect(func(): play_sfx("reload_complete", -3.0))
	EventBus.player_bomb_deployed.connect(func(_b: Bomb): play_sfx("bomb_place", -2.0, 0.04))
	EventBus.player_died.connect(_on_player_died)


func _on_player_stamina_changed(ratio: float) -> void:
	if _prev_stamina < 1.0 and ratio >= 1.0:
		play_sfx("dash_ready", -4.0)
	_prev_stamina = ratio


func _on_player_died() -> void:
	set_tracks_moving(false)
	play_sfx("player_destroyed", 0.0)


func play_sfx(sfx_name: String, volume_db_offset: float = 0.0, pitch_variance: float = -1.0) -> AudioStreamPlayer:
	if not SFX_STREAMS.has(sfx_name):
		return null
	var now := Time.get_ticks_msec()
	var cooldown := int(COOLDOWNS_MSEC.get(sfx_name, 0))
	if cooldown > 0 and now - int(_last_played_msec.get(sfx_name, -9999)) < cooldown:
		return null
	_last_played_msec[sfx_name] = now

	var player := _acquire_sfx_player()
	if player == null:
		return null
	player.stream = SFX_STREAMS[sfx_name]
	player.volume_db = volume_db_offset
	var variance := pitch_variance
	if variance < 0.0:
		variance = 0.05 if sfx_name in PITCH_RANDOM_KEYS else 0.0
	player.pitch_scale = randf_range(1.0 - variance, 1.0 + variance) if variance > 0.0 else 1.0
	player.play()
	last_sfx_played = sfx_name
	sfx_play_count += 1
	return player


func play_ricochet() -> AudioStreamPlayer:
	var key := "ricochet_01" if randi() % 2 == 0 else "ricochet_02"
	return play_sfx(key, -2.5, 0.06)


func set_tracks_moving(moving: bool) -> void:
	if _tracks_player == null:
		return
	tracks_playing = moving
	if moving:
		if not _tracks_player.playing:
			_tracks_player.play()
	else:
		if _tracks_player.playing:
			_tracks_player.stop()


func play_music(track_name: String) -> void:
	if _bgm_player == null:
		return
	if track_name.is_empty():
		current_music = ""
		_bgm_player.stop()
		return
	if not BGM_STREAMS.has(track_name):
		return
	if current_music == track_name and _bgm_player.playing:
		return
	current_music = track_name
	_bgm_player.stream = BGM_STREAMS[track_name]
	_bgm_player.volume_db = -6.0 if track_name == "menu" else -3.0
	_bgm_player.play()


func set_bgm_volume(linear: float) -> void:
	bgm_volume = clampf(linear, 0.0, 1.0)
	_apply_bus_volumes()


func set_sfx_volume(linear: float) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)
	_apply_bus_volumes()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_apply_bus_volumes()


func toggle_mute() -> void:
	set_muted(not muted)


func _apply_bus_volumes() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
	var bgm_idx := AudioServer.get_bus_index("BGM")
	if bgm_idx >= 0:
		AudioServer.set_bus_volume_db(bgm_idx, linear_to_db(maxf(0.0001, bgm_volume)))
		AudioServer.set_bus_mute(bgm_idx, bgm_volume <= 0.001)
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(0.0001, sfx_volume)))
		AudioServer.set_bus_mute(sfx_idx, sfx_volume <= 0.001)


func _acquire_sfx_player() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	for i in _sfx_pool.size():
		var idx := (_pool_cursor + i) % _sfx_pool.size()
		var candidate := _sfx_pool[idx]
		if not candidate.playing:
			_pool_cursor = (idx + 1) % _sfx_pool.size()
			return candidate
	var fallback := _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	return fallback


func reset_tracking_for_test() -> void:
	last_sfx_played = ""
	sfx_play_count = 0
	_last_played_msec.clear()
	_prev_stamina = 1.0
	set_tracks_moving(false)


func _exit_tree() -> void:
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	if _tracks_player != null:
		_tracks_player.stop()
		_tracks_player.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
