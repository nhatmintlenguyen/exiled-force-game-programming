extends Node
## NetworkManager (F-14, F-15, F-16): Điều phối Co-op 2 người qua ENet (UDP 7777).
## Mô hình Host có thẩm quyền (P1 olive là Host, P2 cobalt là Client):
## - Client gửi input 60 Hz & dự đoán di chuyển cục bộ.
## - Host phát transform 30 Hz + RPC sự kiện chiến đấu, HP, loại người chơi & thắng/thua.

signal lobby_updated
signal stage_victory_synced(elapsed: float)
signal stage_failed_synced

enum Role { SOLO, HOST, CLIENT }

const PLAYER_TANK_SCENE: PackedScene = preload("res://scenes/entities/PlayerTank.tscn")
const BOMB_SCENE: PackedScene = preload("res://scenes/projectiles/Bomb.tscn")

var role: int = Role.SOLO
var local_peer_id: int = 1
var client_peer_id: int = 0
var local_player_index: int = 1
var selected_stage_id: int = 2
var disconnect_error: String = ""

var eliminated_players: Dictionary = { 1: false }

var _active_stage: Node = null
var _p1: PlayerTank = null
var _p2: PlayerTank = null
var _enemies_by_id: Dictionary = {}
var _enemy_ids: Dictionary = {}
var _next_enemy_id: int = 1
var _sync_accum: float = 0.0
var _wave_tick_accum: float = 0.0

var _remote_input: Dictionary = {
	"dir": Vector2.ZERO,
	"aim": 0.0,
	"fire": false,
}
var _last_dash_seq: int = 0
var _last_bomb_seq: int = 0
var _local_dash_seq: int = 0
var _local_bomb_seq: int = 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_coop() -> bool:
	return role != Role.SOLO


func is_host() -> bool:
	return role == Role.HOST


func is_client() -> bool:
	return role == Role.CLIENT


func has_authority() -> bool:
	return role != Role.CLIENT


func is_peer_ready_to_deploy() -> bool:
	return role == Role.HOST and client_peer_id > 0


func alive_player_count() -> int:
	if not is_coop():
		return 0 if bool(eliminated_players.get(1, false)) else 1
	var count := 0
	for idx in [1, 2]:
		if not bool(eliminated_players.get(idx, false)):
			count += 1
	return count


func host_game(port: int = Constants.NET_PORT) -> int:
	disconnect_session()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 1)
	if err != OK:
		disconnect_error = "FAILED TO BIND PORT %d (ERR %d)" % [port, err]
		lobby_updated.emit()
		return err
	multiplayer.multiplayer_peer = peer
	role = Role.HOST
	local_peer_id = 1
	client_peer_id = 0
	local_player_index = 1
	disconnect_error = ""
	lobby_updated.emit()
	EventBus.coop_session_changed.emit()
	return OK


func join_game(address: String = "127.0.0.1", port: int = Constants.NET_PORT) -> int:
	disconnect_session()
	var clean_addr := address.strip_edges()
	if clean_addr.is_empty():
		clean_addr = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_addr, port)
	if err != OK:
		disconnect_error = "CANNOT CONNECT TO %s:%d (ERR %d)" % [clean_addr, port, err]
		lobby_updated.emit()
		return err
	multiplayer.multiplayer_peer = peer
	role = Role.CLIENT
	local_peer_id = 0
	client_peer_id = 0
	local_player_index = 2
	disconnect_error = ""
	lobby_updated.emit()
	EventBus.coop_session_changed.emit()
	return OK


func disconnect_session(notice: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	role = Role.SOLO
	local_peer_id = 1
	client_peer_id = 0
	local_player_index = 1
	disconnect_error = notice
	eliminated_players = { 1: false }
	_reset_runtime_refs()
	lobby_updated.emit()
	EventBus.coop_session_changed.emit()


func set_lobby_stage(stage_id: int) -> void:
	if role != Role.HOST and role != Role.SOLO:
		return
	selected_stage_id = clampi(stage_id, GameManager.FIRST_COOP_STAGE_ID, GameManager.STAGES.size())
	if role == Role.HOST and client_peer_id > 0:
		sync_lobby_stage.rpc_id(client_peer_id, selected_stage_id)
	lobby_updated.emit()


func start_coop_stage(stage_id: int) -> void:
	if role != Role.HOST or client_peer_id <= 0:
		return
	selected_stage_id = stage_id
	sync_enter_stage.rpc(stage_id, client_peer_id)


func return_to_lobby() -> void:
	if role == Role.HOST and client_peer_id > 0:
		sync_return_to_lobby.rpc()
	elif role == Role.SOLO:
		GameManager.go_to_coop_lobby()


func bind_stage(stage: Node) -> void:
	_reset_runtime_refs()
	_active_stage = stage
	if stage == null:
		return
	_p1 = stage.get_node_or_null("PlayerTank") as PlayerTank
	if _p1 == null:
		var inner_stage := stage.get_node_or_null("Stage")
		if inner_stage != null:
			_p1 = inner_stage.get_node_or_null("PlayerTank") as PlayerTank

	if not is_coop():
		eliminated_players = { 1: false }
		if _p1 != null:
			_p1.set_player_identity(1, 1)
		return

	eliminated_players = { 1: false, 2: false }
	var peer_p2 := client_peer_id if client_peer_id > 0 else local_peer_id
	if _p1 != null:
		_p1.set_player_identity(1, 1)
		if is_client():
			_p1.set_network_proxy(true)
	_spawn_p2_tank(stage, peer_p2)
	_rebind_client_huds(stage)
	_bind_enemy_container(stage)


func _spawn_p2_tank(stage: Node, peer_p2: int) -> void:
	if _p1 == null:
		return
	_p2 = PLAYER_TANK_SCENE.instantiate() as PlayerTank
	if _p2 == null:
		return
	_p2.name = "PlayerTank2"
	var spawn_pos := _find_p2_spawn_position(stage, _p1.global_position)
	_p2.global_position = spawn_pos
	stage.add_child(_p2)
	_p2.set_player_identity(2, peer_p2)
	if is_host():
		_p2.set_remote_controlled(true)


func _find_p2_spawn_position(stage: Node, p1_pos: Vector2) -> Vector2:
	var candidates: Array[Vector2] = [
		Vector2(0.0, 38.0),
		Vector2(0.0, -38.0),
		Vector2(-36.0, 0.0),
		Vector2(36.0, 0.0),
	]
	var world_2d := stage.get_viewport().world_2d if stage.is_inside_tree() else null
	var space_state := world_2d.direct_space_state if world_2d != null else null
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22.0, 22.0)
	for offset: Vector2 in candidates:
		var pos := p1_pos + offset
		if pos.x < 34.0 or pos.x > Constants.VIEWPORT_SIZE.x - 34.0:
			continue
		if pos.y < 34.0 or pos.y > Constants.VIEWPORT_SIZE.y - 34.0:
			continue
		if space_state == null:
			return pos
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0.0, pos)
		query.collision_mask = Constants.LAYER_SOLID_WALL | Constants.LAYER_BREAK_WALL
		if space_state.intersect_shape(query, 1).is_empty():
			return pos
	return p1_pos + Vector2(0.0, 36.0)


func _rebind_client_huds(stage: Node) -> void:
	if not is_client() or not is_instance_valid(_p2):
		return
	var hud_layer := stage.get_node_or_null("HUDLayer")
	if hud_layer == null:
		return
	for node_name in ["HealthHUD", "AmmoHUD", "BombHUD", "DashStaminaHUD"]:
		var hud := hud_layer.get_node_or_null(node_name)
		if hud != null and hud.has_method("bind_player"):
			hud.call("bind_player", _p2)


func _bind_enemy_container(stage: Node) -> void:
	var enemies_node := stage.get_node_or_null("Enemies")
	if enemies_node == null:
		return
	if is_host():
		enemies_node.child_entered_tree.connect(_on_host_enemy_entered)


func _on_host_enemy_entered(node: Node) -> void:
	if not is_host() or not is_instance_valid(node):
		return
	var enemy := node as EnemyBase
	if enemy == null or _enemy_ids.has(enemy):
		return
	var eid := _next_enemy_id
	_next_enemy_id += 1
	_enemy_ids[enemy] = eid
	_enemies_by_id[eid] = enemy
	enemy.died.connect(func(_e): _on_host_enemy_died(eid))
	if client_peer_id > 0:
		var scene_path := enemy.scene_file_path
		if not scene_path.is_empty():
			sync_spawn_enemy.rpc_id(client_peer_id, eid, scene_path, enemy.global_position)


func _on_host_enemy_died(enemy_id: int) -> void:
	if _enemies_by_id.has(enemy_id):
		var e: EnemyBase = _enemies_by_id[enemy_id]
		_enemy_ids.erase(e)
		_enemies_by_id.erase(enemy_id)
	if is_host() and client_peer_id > 0:
		sync_enemy_destroyed.rpc_id(client_peer_id, enemy_id)


func _physics_process(delta: float) -> void:
	if not is_coop() or not is_instance_valid(_active_stage):
		return
	if is_client() and client_peer_id == 0 and local_peer_id > 1:
		client_peer_id = local_peer_id

	if is_client():
		_send_client_input()
		return

	if is_host() and client_peer_id > 0:
		_sync_accum += delta
		if _sync_accum >= Constants.NET_SYNC_INTERVAL:
			_sync_accum = 0.0
			_broadcast_world_state()
		_wave_tick_accum += delta
		if _wave_tick_accum >= 0.25:
			_wave_tick_accum = 0.0
			_broadcast_wave_clock()


func _send_client_input() -> void:
	if not is_instance_valid(_p2) or _p2.is_eliminated or _p2.input_locked:
		submit_client_input.rpc_id(1, Vector2.ZERO, 0.0, false, _local_dash_seq, _local_bomb_seq)
		return
	var dir := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	var aim := (_p2.get_global_mouse_position() - _p2.global_position).angle()
	var firing := Input.is_action_pressed("fire")
	if Input.is_action_just_pressed("dash"):
		_local_dash_seq += 1
	if Input.is_action_just_pressed("bomb"):
		_local_bomb_seq += 1
	submit_client_input.rpc_id(1, dir, aim, firing, _local_dash_seq, _local_bomb_seq)


func _broadcast_world_state() -> void:
	for p_info in [[1, _p1], [2, _p2]]:
		var idx: int = p_info[0]
		var tank: PlayerTank = p_info[1]
		if is_instance_valid(tank) and not tank.is_eliminated:
			var t_rot := tank.turret.global_rotation if tank.turret != null else 0.0
			sync_player_state.rpc_id(client_peer_id, idx, tank.global_position, t_rot, tank.velocity)

	var batch: Array = []
	for eid in _enemies_by_id.keys():
		var enemy: EnemyBase = _enemies_by_id[eid]
		if not is_instance_valid(enemy):
			continue
		var aim := 0.0
		if "_aim_angle" in enemy:
			aim = float(enemy.get("_aim_angle"))
		var frame := enemy.sprite.frame if enemy.sprite != null else 0
		var hp := enemy.health.current_health if enemy.health != null else 0.0
		var max_hp := enemy.health.max_health if enemy.health != null else enemy.max_health
		var st := enemy.fsm.state if enemy.fsm != null else EnemyFSM.State.CHASE
		var venting := bool(enemy.get("is_venting")) if "is_venting" in enemy else false
		var phase := int(enemy.get("phase")) if "phase" in enemy else 1
		batch.append([eid, enemy.global_position, aim, frame, hp, max_hp, st, venting, phase])
	if not batch.is_empty():
		sync_enemies_state.rpc_id(client_peer_id, batch)


func _broadcast_wave_clock() -> void:
	if _active_stage == null:
		return
	var wd := _active_stage.get_node_or_null("WaveDirector") as WaveDirector
	if wd == null:
		return
	sync_wave_state.rpc_id(
		client_peer_id, wd.current_wave_index, wd.waves.size(), wd.elapsed_time, "tick"
	)


func broadcast_fire_projectile(
	pos: Vector2, dir: Vector2, speed: float, from_player: bool, damage: float, piercing: bool
) -> void:
	if is_host() and client_peer_id > 0:
		sync_fire_projectile.rpc_id(client_peer_id, pos, dir, speed, from_player, damage, piercing)


func broadcast_deploy_bomb(pos: Vector2) -> void:
	if is_host() and client_peer_id > 0:
		sync_deploy_bomb.rpc_id(client_peer_id, pos)


func broadcast_bomb_detonated(pos: Vector2) -> void:
	if is_host() and client_peer_id > 0:
		sync_bomb_detonated.rpc_id(client_peer_id, pos)


func broadcast_break_wall_destroyed(pos: Vector2) -> void:
	if is_host() and client_peer_id > 0:
		sync_break_wall_destroyed.rpc_id(client_peer_id, pos)


func broadcast_health_update(player_index: int, current_hp: float, max_hp: float) -> void:
	if is_host() and client_peer_id > 0:
		sync_health_update.rpc_id(client_peer_id, player_index, current_hp, max_hp)


func notify_player_health_zero(player_index: int) -> void:
	if not is_coop():
		eliminated_players[1] = true
		EventBus.player_eliminated.emit(1)
		EventBus.player_died.emit()
		return
	if not is_host():
		return
	if bool(eliminated_players.get(player_index, false)):
		return
	sync_tank_destroyed.rpc(player_index)
	if alive_player_count() <= 0:
		sync_stage_failed.rpc()


func notify_stage_victory(elapsed: float) -> void:
	if is_host() and client_peer_id > 0:
		sync_stage_victory.rpc(elapsed)


# === RPCs ===

@rpc("authority", "call_remote", "reliable")
func sync_lobby_stage(stage_id: int) -> void:
	selected_stage_id = stage_id
	lobby_updated.emit()


@rpc("authority", "call_local", "reliable")
func sync_enter_stage(stage_id: int, p2_peer_id: int) -> void:
	client_peer_id = p2_peer_id
	selected_stage_id = stage_id
	GameManager.go_to_stage(stage_id)


@rpc("authority", "call_local", "reliable")
func sync_return_to_lobby() -> void:
	GameManager.go_to_coop_lobby()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func submit_client_input(input_dir: Vector2, aim_angle: float, firing: bool, dash_seq: int, bomb_seq: int) -> void:
	if not is_host():
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	var dash_triggered := dash_seq > _last_dash_seq
	var bomb_triggered := bomb_seq > _last_bomb_seq
	_last_dash_seq = dash_seq
	_last_bomb_seq = bomb_seq
	_remote_input["dir"] = input_dir
	_remote_input["aim"] = aim_angle
	_remote_input["fire"] = firing
	if is_instance_valid(_p2) and not _p2.is_eliminated:
		_p2.apply_remote_input(input_dir, aim_angle, firing, dash_triggered, bomb_triggered)


@rpc("authority", "call_remote", "unreliable_ordered")
func sync_player_state(player_index: int, pos: Vector2, turret_rot: float, vel: Vector2) -> void:
	if not is_client():
		return
	var tank := _p1 if player_index == 1 else _p2
	if not is_instance_valid(tank) or tank.is_eliminated:
		return
	if player_index == local_player_index:
		if tank.global_position.distance_to(pos) > Constants.NET_CORRECTION_THRESHOLD:
			tank.global_position = tank.global_position.lerp(pos, 0.55)
		return
	tank.apply_network_snapshot(pos, turret_rot, vel)


@rpc("authority", "call_remote", "unreliable_ordered")
func sync_enemies_state(batch: Array) -> void:
	if not is_client():
		return
	for item in batch:
		var eid: int = item[0]
		var enemy: EnemyBase = _enemies_by_id.get(eid, null)
		if not is_instance_valid(enemy):
			continue
		enemy.apply_network_snapshot(item[1], float(item[2]), int(item[3]), float(item[4]), float(item[5]), int(item[6]), bool(item[7]), int(item[8]))


@rpc("authority", "call_remote", "reliable")
func sync_spawn_enemy(enemy_id: int, scene_path: String, pos: Vector2) -> void:
	if not is_client() or not is_instance_valid(_active_stage):
		return
	var scene := load(scene_path) as PackedScene
	if scene == null:
		return
	var enemy := scene.instantiate() as EnemyBase
	if enemy == null:
		return
	enemy.global_position = pos
	enemy.set_network_proxy(true)
	var container := _active_stage.get_node_or_null("Enemies")
	if container != null:
		container.add_child(enemy)
		_enemies_by_id[enemy_id] = enemy
		var wd := _active_stage.get_node_or_null("WaveDirector") as WaveDirector
		if wd != null:
			wd.alive_enemies.append(enemy)
			wd.enemy_spawned.emit(enemy)


@rpc("authority", "call_remote", "reliable")
func sync_enemy_destroyed(enemy_id: int) -> void:
	if not is_client():
		return
	var enemy: EnemyBase = _enemies_by_id.get(enemy_id, null)
	_enemies_by_id.erase(enemy_id)
	if is_instance_valid(enemy):
		if is_instance_valid(_active_stage):
			var wd := _active_stage.get_node_or_null("WaveDirector") as WaveDirector
			if wd != null:
				wd.alive_enemies.erase(enemy)
		enemy.force_remote_destroyed()


@rpc("authority", "call_remote", "reliable")
func sync_fire_projectile(
	pos: Vector2, dir: Vector2, speed: float, from_player: bool, damage: float, piercing: bool
) -> void:
	if not is_client():
		return
	var shell := ObjectPoolManager.spawn_projectile(pos, dir, speed, from_player, damage, piercing)
	if shell != null:
		shell.is_visual_only = true


@rpc("authority", "call_remote", "reliable")
func sync_deploy_bomb(pos: Vector2) -> void:
	if not is_client() or not is_instance_valid(_active_stage):
		return
	var bomb := BOMB_SCENE.instantiate() as Bomb
	if bomb == null:
		return
	bomb.is_visual_only = true
	bomb.global_position = pos
	var bomb_layer := get_tree().get_first_node_in_group("bomb_layer") as Node2D
	var parent: Node = bomb_layer if bomb_layer != null else _active_stage
	parent.add_child(bomb)


@rpc("authority", "call_remote", "reliable")
func sync_bomb_detonated(pos: Vector2) -> void:
	if not is_client():
		return
	for node in get_tree().get_nodes_in_group("active_bombs"):
		var b := node as Bomb
		if is_instance_valid(b) and b.global_position.distance_squared_to(pos) <= 16.0:
			b.detonate_visual_only()
			return


@rpc("authority", "call_remote", "reliable")
func sync_break_wall_destroyed(pos: Vector2) -> void:
	if not is_client():
		return
	for node in get_tree().get_nodes_in_group("break_walls"):
		var wall := node as BreakWall
		if is_instance_valid(wall) and wall.global_position.distance_squared_to(pos) <= 9.0:
			wall.destroy_by_bomb()
			return


@rpc("authority", "call_remote", "reliable")
func sync_health_update(player_index: int, current_hp: float, max_hp: float) -> void:
	if not is_client():
		return
	var tank := _p1 if player_index == 1 else _p2
	if is_instance_valid(tank):
		tank.apply_network_health(current_hp, max_hp)


@rpc("authority", "call_local", "reliable")
func sync_tank_destroyed(player_index: int) -> void:
	eliminated_players[player_index] = true
	var tank := _p1 if player_index == 1 else _p2
	if is_instance_valid(tank):
		tank.eliminate()
	EventBus.player_eliminated.emit(player_index)
	if player_index == local_player_index:
		EventBus.player_died.emit()


@rpc("authority", "call_remote", "reliable")
func sync_wave_state(wave_index: int, total_waves: int, elapsed: float, status: String) -> void:
	if not is_client() or not is_instance_valid(_active_stage):
		return
	var wd := _active_stage.get_node_or_null("WaveDirector") as WaveDirector
	if wd == null:
		return
	wd.apply_remote_wave_state(wave_index, total_waves, elapsed, status)


@rpc("authority", "call_local", "reliable")
func sync_stage_victory(elapsed: float) -> void:
	stage_victory_synced.emit(elapsed)


@rpc("authority", "call_local", "reliable")
func sync_stage_failed() -> void:
	stage_failed_synced.emit()


# === Peer callbacks ===

func _on_peer_connected(id: int) -> void:
	if role == Role.HOST:
		if client_peer_id == 0:
			client_peer_id = id
			sync_lobby_stage.rpc_id(id, selected_stage_id)
			lobby_updated.emit()
			EventBus.coop_session_changed.emit()


func _on_peer_disconnected(id: int) -> void:
	if role == Role.HOST and id == client_peer_id:
		_fallback_client_dropped()
	elif role == Role.CLIENT and id == 1:
		_handle_host_lost()


func _on_connected_to_server() -> void:
	local_peer_id = multiplayer.get_unique_id()
	client_peer_id = local_peer_id
	local_player_index = 2
	lobby_updated.emit()
	EventBus.coop_session_changed.emit()


func _on_connection_failed() -> void:
	disconnect_session("COULD NOT CONNECT TO HOST")


func _on_server_disconnected() -> void:
	_handle_host_lost()


func _fallback_client_dropped() -> void:
	if is_instance_valid(_p2):
		var parent := _p2.get_parent()
		if parent != null:
			parent.remove_child(_p2)
		_p2.queue_free()
		_p2 = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	role = Role.SOLO
	local_peer_id = 1
	client_peer_id = 0
	local_player_index = 1
	eliminated_players.erase(2)
	disconnect_error = "PLAYER 2 DISCONNECTED — CONTINUING SOLO"
	lobby_updated.emit()
	EventBus.coop_session_changed.emit()
	if bool(eliminated_players.get(1, false)):
		stage_failed_synced.emit()


func _handle_host_lost() -> void:
	var was_in_stage := is_instance_valid(_active_stage)
	disconnect_session("HOST DISCONNECTED — CONNECTION LOST")
	if was_in_stage and GameManager != null:
		GameManager.go_to_main_menu()


func _reset_runtime_refs() -> void:
	_active_stage = null
	_p1 = null
	_p2 = null
	_enemies_by_id.clear()
	_enemy_ids.clear()
	_next_enemy_id = 1
	_sync_accum = 0.0
	_wave_tick_accum = 0.0
	_last_dash_seq = 0
	_last_bomb_seq = 0
	_local_dash_seq = 0
	_local_bomb_seq = 0
	_remote_input = { "dir": Vector2.ZERO, "aim": 0.0, "fire": false }
