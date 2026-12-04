class_name TutorialDirector
extends Node

enum Step {
	MOVE_ALPHA,
	MOVE_BETA,
	DASH_GAMMA,
	FIRE,
	RICOCHET,
	RELOAD,
	BOMB,
	DUEL_STALKER,
	DUEL_GUNCARRIER,
	COMPLETE,
}

@export var player_path: NodePath
@export var hud_path: NodePath
@export var alpha_path: NodePath
@export var beta_path: NodePath
@export var gamma_path: NodePath
@export var bomb_marker_path: NodePath
@export var shock_zone_path: NodePath
@export var target_path: NodePath
@export var enemies_path: NodePath

@onready var player: PlayerTank = get_node(player_path) as PlayerTank
@onready var hud: TutorialHUD = get_node(hud_path) as TutorialHUD
@onready var alpha: Sprite2D = get_node(alpha_path) as Sprite2D
@onready var beta: Sprite2D = get_node(beta_path) as Sprite2D
@onready var gamma: Sprite2D = get_node(gamma_path) as Sprite2D
@onready var bomb_marker: Sprite2D = get_node(bomb_marker_path) as Sprite2D
@onready var shock_zone: Sprite2D = get_node(shock_zone_path) as Sprite2D
@onready var target: Sprite2D = get_node(target_path) as Sprite2D
@onready var enemies: Node2D = get_node_or_null(enemies_path) as Node2D

var current_step: int = Step.MOVE_ALPHA
var current_duel_enemy: EnemyBase = null
var _dash_seen: bool = false
var _animation_time: float = 0.0


func _ready() -> void:
	GameManager.current_stage_id = 1
	if AudioManager != null:
		AudioManager.play_music("combat")
	var hint := get_node_or_null("../Stage/Hint") as CanvasItem
	if hint != null:
		hint.visible = false
	hud.comms_opened.connect(_on_comms_opened)
	hud.comms_dismissed.connect(_on_comms_dismissed)
	player.dash.dash_started.connect(_on_dash_started)
	player.weapon.fired.connect(_on_weapon_fired)
	player.weapon.reload_started.connect(_on_reload_started)
	player.bombs.bomb_deployed.connect(_on_bomb_deployed)
	EventBus.player_died.connect(_on_player_died)
	for node in get_tree().get_nodes_in_group("break_walls"):
		var wall := node as BreakWall
		if wall != null:
			wall.destroyed.connect(_on_break_wall_destroyed)
	_enter_step(Step.MOVE_ALPHA)


func _physics_process(delta: float) -> void:
	_animation_time += delta
	var animation_frame := int(_animation_time * 8.0) % 4
	for marker in [alpha, beta, gamma, bomb_marker]:
		marker.frame = animation_frame
	shock_zone.frame = animation_frame

	match current_step:
		Step.MOVE_ALPHA:
			if player.global_position.distance_to(alpha.global_position) <= 20.0:
				_enter_step(Step.MOVE_BETA)
		Step.MOVE_BETA:
			if player.global_position.distance_to(beta.global_position) <= 20.0:
				_enter_step(Step.DASH_GAMMA)
		Step.DASH_GAMMA:
			if _dash_seen and player.global_position.distance_to(gamma.global_position) <= 24.0:
				_enter_step(Step.FIRE)


func _enter_step(next_step: int) -> void:
	current_step = next_step
	alpha.visible = next_step == Step.MOVE_ALPHA
	beta.visible = next_step == Step.MOVE_BETA
	gamma.visible = next_step == Step.DASH_GAMMA
	bomb_marker.visible = next_step == Step.BOMB
	shock_zone.visible = next_step == Step.DASH_GAMMA
	target.visible = next_step >= Step.FIRE and next_step <= Step.RELOAD

	match next_step:
		Step.MOVE_ALPHA:
			hud.set_instruction(
				"CHASSIS CALIBRATION",
				"Asset 01, bring the chassis online. Drive to CHECKPOINT ALPHA.",
				"[W] [A] [S] [D]",
				"STEP 1 / 9",
				0,
				"Drive to Checkpoint Alpha"
			)
		Step.MOVE_BETA:
			hud.set_instruction(
				"STEERING TEST",
				"Good. Continue through the arena to CHECKPOINT BETA.",
				"[W] [A] [S] [D]",
				"STEP 2 / 9",
				0,
				"Drive to Checkpoint Beta"
			)
		Step.DASH_GAMMA:
			_dash_seen = false
			hud.set_instruction(
				"QUICK-BOOST",
				"Cross the energized floor and reach GAMMA while boosting.",
				"MOVE + [SPACE]",
				"STEP 3 / 9",
				2,
				"Dash across zone to Gamma"
			)
		Step.FIRE:
			hud.set_instruction(
				"WEAPON CALIBRATION",
				"Aim the turret with the cursor and fire one kinetic shell.",
				"MOUSE + [LMB]",
				"STEP 4 / 9",
				1,
				"Aim & fire 1 kinetic shell"
			)
		Step.RICOCHET:
			hud.set_instruction(
				"RICOCHET TEST",
				"Bank a shell off any solid wall. One bounce is permitted.",
				"AIM AT WALL + [LMB]",
				"STEP 5 / 9",
				1,
				"Bounce 1 shell off a wall"
			)
		Step.RELOAD:
			hud.set_instruction(
				"ORDNANCE CYCLE",
				"Empty the four-round magazine. Reload begins automatically.",
				"FIRE UNTIL EMPTY",
				"STEP 6 / 9",
				0,
				"Fire until magazine empties"
			)
		Step.BOMB:
			hud.set_instruction(
				"DEMOLITION TEST",
				"Place a bomb beside the orange wall. Move clear, then shoot it or wait.",
				"[RMB] • BLAST RADIUS 80",
				"STEP 7 / 9",
				2,
				"Bomb the orange break wall"
			)
		Step.DUEL_STALKER:
			hud.set_instruction(
				"THREAT ENGAGEMENT: STALKER",
				"Hostile drone detected! Stalkers detonate on contact. Keep distance, evade the blast radius, and destroy it.",
				"STALKER: 2 HP • EVADE BLAST",
				"STEP 8 / 9",
				2,
				"Destroy the Stalker"
			)
			_spawn_duel_stalker()
		Step.DUEL_GUNCARRIER:
			hud.set_instruction(
				"THREAT ENGAGEMENT: GUNCARRIER",
				"Heavy support unit inbound! Guncarriers fire a 3-way spread. Dodge between the shells and neutralize the target.",
				"GUNCARRIER: 4 HP • DODGE 3-WAY",
				"STEP 9 / 9",
				1,
				"Destroy the Guncarrier"
			)
			_spawn_duel_guncarrier()
		Step.COMPLETE:
			GameManager.record_stage_clear(1, 0.0)
			hud.set_instruction(
				"TRAINING COMPLETE",
				"All combat protocols verified. Sector Zero deployment is now authorized.",
				"PRESS [ENTER] TO DEPLOY",
				"READY",
				3,
				"Deploy to Dropzone Trial"
			)


func _unhandled_input(event: InputEvent) -> void:
	if current_step == Step.COMPLETE and not hud.is_comms_open() and event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_ENTER
			or key_event.physical_keycode == KEY_ENTER
			or key_event.keycode == KEY_KP_ENTER
			or key_event.physical_keycode == KEY_KP_ENTER
		):
			GameManager.go_to_stage(2)


func _on_comms_opened() -> void:
	player.set_input_locked(true)
	if current_duel_enemy != null and is_instance_valid(current_duel_enemy):
		current_duel_enemy.set_physics_process(false)


func _on_comms_dismissed() -> void:
	player.set_input_locked(false)
	if current_duel_enemy != null and is_instance_valid(current_duel_enemy):
		current_duel_enemy.set_physics_process(true)


func _on_dash_started() -> void:
	if current_step == Step.DASH_GAMMA:
		_dash_seen = true


func _on_weapon_fired(projectile: Projectile) -> void:
	if not projectile.ricocheted.is_connected(_on_projectile_ricocheted):
		projectile.ricocheted.connect(_on_projectile_ricocheted, CONNECT_ONE_SHOT)
	if current_step == Step.FIRE:
		_enter_step(Step.RICOCHET)


func _on_projectile_ricocheted() -> void:
	if current_step == Step.RICOCHET:
		_enter_step(Step.RELOAD)


func _on_reload_started() -> void:
	if current_step == Step.RELOAD:
		_enter_step(Step.BOMB)


func _on_bomb_deployed(_bomb: Bomb) -> void:
	if current_step == Step.BOMB:
		hud.update_objective(
			"Move clear or shoot bomb",
			"FUSE 2s  •  BLAST RADIUS 80",
			"STEP 7 / 9"
		)


func _on_break_wall_destroyed() -> void:
	if current_step == Step.BOMB:
		_enter_step(Step.DUEL_STALKER)


func _spawn_duel_stalker() -> void:
	if current_duel_enemy != null and is_instance_valid(current_duel_enemy):
		current_duel_enemy.queue_free()
		current_duel_enemy = null
	var stalker_scene := load("res://scenes/entities/Stalker.tscn") as PackedScene
	if stalker_scene == null:
		return
	var stalker := stalker_scene.instantiate() as Stalker
	stalker.global_position = Vector2(500, 180)
	current_duel_enemy = stalker
	stalker.died.connect(_on_duel_enemy_died)
	_get_enemy_container().add_child(stalker)
	if hud.is_comms_open():
		stalker.set_physics_process(false)


func _spawn_duel_guncarrier() -> void:
	if current_duel_enemy != null and is_instance_valid(current_duel_enemy):
		current_duel_enemy.queue_free()
		current_duel_enemy = null
	var gc_scene := load("res://scenes/entities/Guncarrier.tscn") as PackedScene
	if gc_scene == null:
		return
	var gc := gc_scene.instantiate() as Guncarrier
	gc.global_position = Vector2(500, 180)
	current_duel_enemy = gc
	gc.died.connect(_on_duel_enemy_died)
	_get_enemy_container().add_child(gc)
	if hud.is_comms_open():
		gc.set_physics_process(false)


func _on_duel_enemy_died(enemy: EnemyBase) -> void:
	if enemy != current_duel_enemy:
		return
	current_duel_enemy = null
	# Khôi phục đầy máu cho xe người chơi sau mỗi ải đối kháng
	player.health.current_health = player.health.max_health
	EventBus.player_health_changed.emit(player.health.current_health, player.health.max_health)
	if current_step == Step.DUEL_STALKER:
		_enter_step(Step.DUEL_GUNCARRIER)
	elif current_step == Step.DUEL_GUNCARRIER:
		_enter_step(Step.COMPLETE)


func _on_player_died() -> void:
	# Khôi phục máu xe người chơi và cho thử lại bài đối kháng hiện tại nếu tử trận
	player.health.current_health = player.health.max_health
	player.reset_combat_state()
	player.global_position = Vector2(100, 180)
	EventBus.player_health_changed.emit(player.health.current_health, player.health.max_health)
	if current_duel_enemy != null and is_instance_valid(current_duel_enemy):
		current_duel_enemy.queue_free()
		current_duel_enemy = null
	if current_step == Step.DUEL_STALKER:
		_enter_step(Step.DUEL_STALKER)
	elif current_step == Step.DUEL_GUNCARRIER:
		_enter_step(Step.DUEL_GUNCARRIER)


func _get_enemy_container() -> Node:
	if enemies != null:
		return enemies
	var stage := get_node_or_null("../Stage")
	if stage != null:
		return stage
	return get_parent()
