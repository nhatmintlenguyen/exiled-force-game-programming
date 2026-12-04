class_name PlayerTank
extends CharacterBody2D

const EXPLOSION_EFFECT_SCENE: PackedScene = preload("res://scenes/effects/ExplosionEffect.tscn")
const HIT_FLASH_COLOR := Color(2.2, 0.65, 0.65, 1.0)

@onready var hull: Sprite2D = $Hull
@onready var turret: TankTurret = $Turret
@onready var movement: MovementComponent = $MovementComponent
@onready var weapon: WeaponController = $WeaponController
@onready var dash: DashComponent = $DashComponent
@onready var bombs: BombController = $BombController
@onready var health: HealthComponent = $HealthComponent

var input_locked: bool = false
var _wait_fire_release: bool = false
var _wait_dash_release: bool = false
var _hit_invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("tactical_actors")
	apply_campaign_upgrades()


func apply_campaign_upgrades() -> void:
	var mods := GameManager.get_player_modifiers() if GameManager != null else {}
	if health != null:
		health.set_max_health(float(mods.get("max_health", Constants.PLAYER_MAX_HEALTH)))
		EventBus.player_health_changed.emit(health.current_health, health.max_health)
	if weapon != null:
		weapon.set_upgrade_stats(
			int(mods.get("magazine_size", Constants.MAGAZINE_SIZE)),
			float(mods.get("reload_duration", Constants.RELOAD_DURATION)),
			float(mods.get("shell_damage", 1.0))
		)
	if dash != null:
		dash.recharge_duration = float(mods.get("dash_recharge", Constants.DASH_RECHARGE))
	if bombs != null:
		bombs.set_capacity(int(mods.get("bomb_capacity", Constants.BOMB_COUNT)))

func _process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if _hit_invuln_timer > 0.0:
		_hit_invuln_timer = maxf(0.0, _hit_invuln_timer - delta)
	_update_hit_visuals()

func _update_hit_visuals() -> void:
	var tint := Color.WHITE
	if _hit_flash_timer > 0.0:
		tint = HIT_FLASH_COLOR
	elif _hit_invuln_timer > 0.0:
		tint.a = 0.35 + 0.65 * absf(sin(_hit_invuln_timer * 28.0))
	if hull != null:
		hull.modulate = tint
	if turret != null:
		turret.modulate = tint

func reset_combat_state() -> void:
	_hit_invuln_timer = 0.0
	_hit_flash_timer = 0.0
	_update_hit_visuals()

func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
		if AudioManager != null:
			AudioManager.set_tracks_moving(false)
	else:
		_wait_fire_release = Input.is_action_pressed("fire")
		_wait_dash_release = Input.is_action_pressed("dash")


func _exit_tree() -> void:
	if AudioManager != null:
		AudioManager.set_tracks_moving(false)

func _physics_process(delta: float) -> void:
	if input_locked:
		velocity = Vector2.ZERO
		return
	if _wait_fire_release and not Input.is_action_pressed("fire"):
		_wait_fire_release = false
	if _wait_dash_release and not Input.is_action_pressed("dash"):
		_wait_dash_release = false

	var input_dir := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down"))
	if not _wait_dash_release and Input.is_action_just_pressed("dash"):
		dash.try_start(input_dir)
	var normal_velocity := movement.velocity_from_input(input_dir)
	velocity = dash.current_velocity(normal_velocity)
	move_and_slide()
	if AudioManager != null:
		AudioManager.set_tracks_moving(velocity.length_squared() > 25.0 and not dash.is_dashing())
	if velocity != Vector2.ZERO:
		hull.frame = hull_frame_for(velocity.angle())
	dash.advance(delta)

	turret.aim_at(get_global_mouse_position(), delta)
	if not _wait_fire_release and Input.is_action_pressed("fire"):
		weapon.try_fire(turret.muzzle_position(), turret.aim_direction())
	if Input.is_action_just_pressed("bomb"):
		bombs.try_deploy(global_position)

## Chọn frame thân xe (0 đến 7) gần nhất với hướng `angle` (radian, 0 = hướng phải, dương = theo chiều kim đồng hồ).
static func hull_frame_for(angle: float) -> int:
	return int(round(fposmod(angle, TAU) / (TAU / 8.0))) % 8

func is_invulnerable() -> bool:
	return dash.is_invulnerable() or _hit_invuln_timer > 0.0

func take_damage(amount: float) -> bool:
	if is_invulnerable():
		return false
	var taken := health.take_damage(amount)
	if taken:
		_hit_invuln_timer = Constants.PLAYER_HIT_INVULN_DURATION
		_hit_flash_timer = Constants.PLAYER_HIT_FLASH_DURATION
		_update_hit_visuals()
		EventBus.player_health_changed.emit(health.current_health, health.max_health)
		if health.current_health <= 0.0:
			_spawn_death_explosion()
			EventBus.player_died.emit()
		else:
			if AudioManager != null:
				AudioManager.play_sfx("player_hit")
				if health.current_health <= 1.0:
					AudioManager.play_sfx("siren_alert", -2.5)
	return taken

func _spawn_death_explosion() -> void:
	if not is_inside_tree():
		return
	var effect := EXPLOSION_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.global_position = global_position
	var effect_layer := get_tree().get_first_node_in_group("effect_layer") as Node2D
	var parent: Node = effect_layer if effect_layer != null else get_parent()
	if parent != null:
		parent.add_child(effect)
