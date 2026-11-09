class_name PlayerTank
extends CharacterBody2D
## Xe người chơi M-4 Scrapper. Sprite do tools/asset-gen (three.js) sinh ra:
## thân xe 8 hướng (frame k = quay k*45 độ theo chiều kim đồng hồ), tháp pháo riêng.


@onready var hull: Sprite2D = $Hull
@onready var turret: TankTurret = $Turret
@onready var movement: MovementComponent = $MovementComponent
@onready var weapon: WeaponController = $WeaponController

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

func _physics_process(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down"))
	velocity = movement.velocity_from_input(input_dir)
	move_and_slide()
	if velocity != Vector2.ZERO:
		hull.frame = hull_frame_for(velocity.angle())

	turret.aim_at(get_global_mouse_position(), delta)
	if Input.is_action_pressed("fire"):
		weapon.try_fire(turret.muzzle_position(), turret.aim_direction())

## Chọn frame thân xe (0 đến 7) gần nhất với hướng `angle` (radian, 0 = hướng phải, dương = theo chiều kim đồng hồ).
static func hull_frame_for(angle: float) -> int:
	return int(round(fposmod(angle, TAU) / (TAU / 8.0))) % 8
