class_name PlayerTank
extends CharacterBody2D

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

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	EventBus.player_health_changed.emit(health.current_health, health.max_health)

func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
	else:
		_wait_fire_release = Input.is_action_pressed("fire")
		_wait_dash_release = Input.is_action_pressed("dash")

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
	return dash.is_invulnerable()

func take_damage(amount: float) -> bool:
	if is_invulnerable():
		return false
	var taken := health.take_damage(amount)
	if taken:
		EventBus.player_health_changed.emit(health.current_health, health.max_health)
		if health.current_health <= 0.0:
			EventBus.player_died.emit()
	return taken
