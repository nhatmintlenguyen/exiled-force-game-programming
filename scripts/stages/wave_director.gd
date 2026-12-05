class_name WaveDirector
extends Node

signal wave_started(wave_index: int, total_waves: int)
signal wave_cleared(wave_index: int)
signal all_waves_completed
signal enemy_spawned(enemy: EnemyBase)
signal enemy_died(enemy: EnemyBase)

const WAVE_INTERVAL := 2.0  # 2.0 giây nghỉ giữa 2 wave

@export var enemy_container_path: NodePath
@export var wave_banner_path: NodePath

var waves: Array = []
var current_wave_index: int = -1
var alive_enemies: Array[EnemyBase] = []
var intermission_timer: float = 0.0
var is_intermission: bool = false
var is_stage_completed: bool = false
var is_stage_failed: bool = false
var elapsed_time: float = 0.0
var _timer_running: bool = false

@onready var enemy_container: Node2D = get_node_or_null(enemy_container_path) as Node2D
@onready var wave_banner: WaveBannerHUD = get_node_or_null(wave_banner_path) as WaveBannerHUD


func _ready() -> void:
	if enemy_container == null and has_node("Enemies"):
		enemy_container = get_node("Enemies") as Node2D


func _physics_process(delta: float) -> void:
	if _timer_running and not is_stage_completed and not is_stage_failed:
		elapsed_time += delta
	if NetworkManager != null and NetworkManager.is_client():
		return
	if is_stage_failed or is_stage_completed:
		return
	if is_intermission:
		intermission_timer -= delta
		if intermission_timer <= 0.0:
			is_intermission = false
			current_wave_index += 1
			spawn_wave(current_wave_index)


func start() -> void:
	if NetworkManager != null and NetworkManager.is_client():
		current_wave_index = 0
		is_intermission = false
		is_stage_completed = false
		is_stage_failed = false
		elapsed_time = 0.0
		_timer_running = true
		return
	if waves.is_empty():
		return
	current_wave_index = 0
	is_intermission = false
	is_stage_completed = false
	is_stage_failed = false
	elapsed_time = 0.0
	_timer_running = true
	spawn_wave(current_wave_index)


func apply_remote_wave_state(wave_index: int, total_waves: int, elapsed: float, status: String) -> void:
	elapsed_time = elapsed
	if status == "start" and wave_index != current_wave_index:
		current_wave_index = wave_index
		wave_started.emit(wave_index, total_waves)
		EventBus.wave_started.emit(wave_index, total_waves)
		if wave_banner != null:
			wave_banner.show_wave_start(wave_index + 1, total_waves)
	elif status == "intermission":
		is_intermission = true
		wave_cleared.emit(wave_index)
		if wave_banner != null:
			wave_banner.show_intermission(wave_index + 1, wave_index + 2, WAVE_INTERVAL)
	elif status == "clear":
		is_stage_completed = true
		_timer_running = false
		if wave_banner != null:
			wave_banner.show_stage_clear()
	elif current_wave_index != wave_index and wave_index >= 0:
		current_wave_index = wave_index
		wave_started.emit(wave_index, total_waves)
		if wave_banner != null:
			wave_banner.show_wave_start(wave_index + 1, total_waves)


func mark_stage_failed() -> void:
	is_stage_failed = true
	_timer_running = false
	is_intermission = false


func spawn_wave(index: int) -> void:
	if index < 0 or index >= waves.size():
		return
	var wave_def: Array = waves[index]
	var parent: Node = enemy_container if enemy_container != null else self

	for item in wave_def:
		var enemy: EnemyBase = null
		if item is Dictionary:
			var scene_val = item.get("scene")
			var scene: PackedScene = null
			if scene_val is PackedScene:
				scene = scene_val
			elif scene_val is String:
				scene = load(scene_val) as PackedScene
			if scene != null:
				enemy = scene.instantiate() as EnemyBase
			if enemy != null and item.has("position"):
				enemy.global_position = item["position"]
		elif item is EnemyBase:
			enemy = item

		if enemy != null:
			parent.add_child(enemy)
			alive_enemies.append(enemy)
			enemy.died.connect(_on_enemy_died)
			enemy_spawned.emit(enemy)

	wave_started.emit(index, waves.size())
	EventBus.wave_started.emit(index, waves.size())
	if NetworkManager != null and NetworkManager.is_host() and NetworkManager.client_peer_id > 0:
		NetworkManager.sync_wave_state.rpc_id(NetworkManager.client_peer_id, index, waves.size(), elapsed_time, "start")
	if wave_banner != null:
		wave_banner.show_wave_start(index + 1, waves.size())


func _on_enemy_died(enemy: EnemyBase) -> void:
	alive_enemies.erase(enemy)
	enemy_died.emit(enemy)
	if alive_enemies.is_empty():
		_on_wave_cleared()


func _on_wave_cleared() -> void:
	wave_cleared.emit(current_wave_index)
	EventBus.wave_cleared.emit(current_wave_index)
	if is_stage_failed or is_stage_completed:
		return
	if current_wave_index + 1 < waves.size():
		is_intermission = true
		intermission_timer = WAVE_INTERVAL
		if NetworkManager != null and NetworkManager.is_host() and NetworkManager.client_peer_id > 0:
			NetworkManager.sync_wave_state.rpc_id(NetworkManager.client_peer_id, current_wave_index, waves.size(), elapsed_time, "intermission")
		if wave_banner != null:
			wave_banner.show_intermission(
				current_wave_index + 1,
				current_wave_index + 2,
				WAVE_INTERVAL
			)
	else:
		is_stage_completed = true
		_timer_running = false
		if wave_banner != null:
			wave_banner.show_stage_clear()
		if NetworkManager != null and NetworkManager.is_host():
			NetworkManager.notify_stage_victory(elapsed_time)
		all_waves_completed.emit()
		EventBus.stage_cleared.emit()
