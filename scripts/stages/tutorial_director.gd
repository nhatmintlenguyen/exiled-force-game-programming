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

@onready var player: PlayerTank = get_node(player_path) as PlayerTank
@onready var hud: TutorialHUD = get_node(hud_path) as TutorialHUD
@onready var alpha: Sprite2D = get_node(alpha_path) as Sprite2D
@onready var beta: Sprite2D = get_node(beta_path) as Sprite2D
@onready var gamma: Sprite2D = get_node(gamma_path) as Sprite2D
@onready var bomb_marker: Sprite2D = get_node(bomb_marker_path) as Sprite2D
@onready var shock_zone: Sprite2D = get_node(shock_zone_path) as Sprite2D
@onready var target: Sprite2D = get_node(target_path) as Sprite2D

var current_step: int = Step.MOVE_ALPHA
var _dash_seen: bool = false
var _animation_time: float = 0.0


func _ready() -> void:
	player.dash.dash_started.connect(_on_dash_started)
	player.weapon.fired.connect(_on_weapon_fired)
	player.weapon.reload_started.connect(_on_reload_started)
	player.bombs.bomb_deployed.connect(_on_bomb_deployed)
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
				"STEP 1 / 7",
				0
			)
		Step.MOVE_BETA:
			hud.set_instruction(
				"STEERING TEST",
				"Good. Continue through the arena to CHECKPOINT BETA.",
				"[W] [A] [S] [D]",
				"STEP 2 / 7",
				0
			)
		Step.DASH_GAMMA:
			_dash_seen = false
			hud.set_instruction(
				"QUICK-BOOST",
				"Cross the energized floor and reach GAMMA while boosting.",
				"MOVE + [SPACE]",
				"STEP 3 / 7",
				2
			)
		Step.FIRE:
			hud.set_instruction(
				"WEAPON CALIBRATION",
				"Aim the turret with the cursor and fire one kinetic shell.",
				"MOUSE + [LMB]",
				"STEP 4 / 7",
				1
			)
		Step.RICOCHET:
			hud.set_instruction(
				"RICOCHET TEST",
				"Bank a shell off any solid wall. One bounce is permitted.",
				"AIM AT WALL + [LMB]",
				"STEP 5 / 7",
				1
			)
		Step.RELOAD:
			hud.set_instruction(
				"ORDNANCE CYCLE",
				"Empty the four-round magazine. Reload begins automatically.",
				"FIRE UNTIL EMPTY",
				"STEP 6 / 7",
				0
			)
		Step.BOMB:
			hud.set_instruction(
				"DEMOLITION TEST",
				"Place a bomb beside the orange wall. Move clear, then shoot it or wait.",
				"[RMB]  •  BLAST RADIUS 80",
				"STEP 7 / 7",
				2
			)
		Step.COMPLETE:
			hud.set_instruction(
				"TRAINING COMPLETE",
				"Calibration accepted. Sector Zero deployment is now authorized.",
				"SURVIVE. COMPLETE THE MISSION.",
				"READY",
				0
			)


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
		hud.set_instruction(
			"BOMB ARMED",
			"Clear the blast radius. The fuse detonates in two seconds, or immediately when shot.",
			"MOVE CLEAR OR SHOOT THE BOMB",
			"STEP 7 / 7",
			2
		)


func _on_break_wall_destroyed() -> void:
	if current_step == Step.BOMB:
		_enter_step(Step.COMPLETE)
