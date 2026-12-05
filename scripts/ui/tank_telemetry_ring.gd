class_name TankTelemetryRing
extends Node2D
## Vòng thông số diegetic quanh xe tăng và hồng tâm chiến thuật theo chuột.

const STAMINA_RADIUS := 19.0
const STAMINA_START_ANGLE := deg_to_rad(15.0)
const STAMINA_END_ANGLE := deg_to_rad(165.0)
const STAMINA_WIDTH := 3.0

const PIP_Y := -22.0
const PIP_SIZE := Vector2(4.0, 3.0)
const PIP_STEP := 5.0

const RELOAD_RADIUS := 22.0
const RELOAD_WIDTH := 2.5

const CROSSHAIR_RADIUS := 9.0
const CROSSHAIR_INNER_RADIUS := 5.0
const CROSSHAIR_OUTER_RADIUS := 11.0
const CROSSHAIR_AMMO_RADIUS := 13.0
const CROSSHAIR_AMMO_DOT_RADIUS := 1.8

var hp_current: float = Constants.PLAYER_MAX_HEALTH
var hp_max: float = Constants.PLAYER_MAX_HEALTH
var stamina_ratio: float = 1.0
var ammo_current: int = Constants.MAGAZINE_SIZE
var ammo_max: int = Constants.MAGAZINE_SIZE
var is_reloading: bool = false
var reload_progress: float = 0.0
var ready_flash_timer: float = 0.0


func _ready() -> void:
	z_index = 25
	_sync_initial_state_from_parent()
	_connect_event_bus()


func _process(delta: float) -> void:
	ready_flash_timer = maxf(0.0, ready_flash_timer - delta)
	var parent := get_parent() as PlayerTank
	if parent != null and NetworkManager != null and NetworkManager.is_coop():
		_sync_initial_state_from_parent()
	queue_redraw()


func _draw() -> void:
	var parent := get_parent() as PlayerTank
	if parent != null and parent.is_eliminated:
		return
	_draw_stamina_arc()
	_draw_armor_pips()
	if is_reloading:
		_draw_reload_arc()
	if parent == null or parent.is_local_controlled():
		_draw_tactical_crosshair()


func _sync_initial_state_from_parent() -> void:
	var parent := get_parent()
	if not (parent is PlayerTank):
		return
	var tank := parent as PlayerTank
	var health_comp := tank.health if tank.health != null else tank.get_node_or_null("HealthComponent") as HealthComponent
	if health_comp != null and health_comp.is_node_ready():
		hp_current = health_comp.current_health
		hp_max = health_comp.max_health
	var dash_comp := tank.dash if tank.dash != null else tank.get_node_or_null("DashComponent") as DashComponent
	if dash_comp != null and dash_comp.is_node_ready():
		stamina_ratio = dash_comp.stamina_ratio()
	var weapon_comp := tank.weapon if tank.weapon != null else tank.get_node_or_null("WeaponController") as WeaponController
	if weapon_comp != null and weapon_comp.is_node_ready():
		ammo_current = weapon_comp.ammo_count()
		ammo_max = maxi(1, weapon_comp.magazine_size)
		is_reloading = weapon_comp.is_reloading()
		reload_progress = weapon_comp.reload_progress() if is_reloading else 0.0


func _connect_event_bus() -> void:
	EventBus.player_health_changed.connect(func(c: float, m: float):
		if _allows_global_event():
			_on_player_health_changed(c, m)
	)
	EventBus.player_stamina_changed.connect(func(r: float):
		if _allows_global_event():
			_on_player_stamina_changed(r)
	)
	EventBus.player_ammo_changed.connect(func(c: int, m: int):
		if _allows_global_event():
			_on_player_ammo_changed(c, m)
	)
	EventBus.player_reload_started.connect(func(d: float):
		if _allows_global_event():
			_on_player_reload_started(d)
	)
	EventBus.player_reload_progress.connect(func(p: float):
		if _allows_global_event():
			_on_player_reload_progress(p)
	)
	EventBus.player_reload_completed.connect(func():
		if _allows_global_event():
			_on_player_reload_completed()
	)


func _allows_global_event() -> bool:
	var parent := get_parent() as PlayerTank
	return parent == null or parent.is_local_controlled()


func _on_player_health_changed(current: float, max_health: float) -> void:
	hp_current = current
	hp_max = max_health
	queue_redraw()


func _on_player_stamina_changed(ratio: float) -> void:
	if stamina_ratio < 1.0 and ratio >= 1.0:
		ready_flash_timer = 0.4
	stamina_ratio = ratio
	queue_redraw()


func _on_player_ammo_changed(current: int, max_capacity: int) -> void:
	ammo_current = current
	if max_capacity > 0:
		ammo_max = max_capacity
	queue_redraw()


func _on_player_reload_started(_duration: float) -> void:
	is_reloading = true
	reload_progress = 0.0
	queue_redraw()


func _on_player_reload_progress(progress: float) -> void:
	is_reloading = true
	reload_progress = progress
	queue_redraw()


func _on_player_reload_completed() -> void:
	is_reloading = false
	reload_progress = 1.0
	queue_redraw()


func _draw_stamina_arc() -> void:
	var bg_color := Color(Constants.COLOR_OUTLINE, 0.35)
	draw_arc(Vector2.ZERO, STAMINA_RADIUS, STAMINA_START_ANGLE, STAMINA_END_ANGLE, 24, bg_color, STAMINA_WIDTH, true)

	if stamina_ratio <= 0.01:
		return

	var clamped := clampf(stamina_ratio, 0.0, 1.0)
	var end_angle := lerpf(STAMINA_START_ANGLE, STAMINA_END_ANGLE, clamped)
	var fill_color: Color
	if ready_flash_timer > 0.0:
		fill_color = Color.WHITE
	else:
		var alpha := 0.35 if stamina_ratio >= 1.0 else 0.95
		fill_color = Color(Constants.COLOR_PLAYER_BULLET, alpha)
	draw_arc(Vector2.ZERO, STAMINA_RADIUS, STAMINA_START_ANGLE, end_angle, 24, fill_color, STAMINA_WIDTH, true)


func _draw_armor_pips() -> void:
	var total_pips := maxi(1, int(ceil(hp_max)))
	var active_pips := int(ceil(hp_current))
	var start_x := -(total_pips * PIP_STEP - 1.0) * 0.5
	var active_color := _armor_pip_color()
	var inactive_color := Color(0.149, 0.208, 0.29, 0.35)

	for i in range(total_pips):
		var color := active_color if i < active_pips else inactive_color
		var pos := Vector2(start_x + i * PIP_STEP, PIP_Y)
		draw_rect(Rect2(pos, PIP_SIZE), color)


func _armor_pip_color() -> Color:
	if hp_current > 4.0:
		return Color("2ea043")
	if hp_current > 2.0:
		return Constants.COLOR_BREAK_WALL
	return Constants.COLOR_ENEMY_BULLET


func _draw_reload_arc() -> void:
	var bg_color := Color(Constants.COLOR_OUTLINE, 0.25)
	draw_arc(Vector2.ZERO, RELOAD_RADIUS, 0.0, TAU, 32, bg_color, RELOAD_WIDTH, true)

	var clamped := clampf(reload_progress, 0.0, 1.0)
	if clamped <= 0.0:
		return
	var start_angle := -PI * 0.5
	var end_angle := start_angle + TAU * clamped
	draw_arc(Vector2.ZERO, RELOAD_RADIUS, start_angle, end_angle, 32, Constants.COLOR_BREAK_WALL, RELOAD_WIDTH, true)


func _draw_tactical_crosshair() -> void:
	var aim := to_local(get_global_mouse_position())
	var line_color := Color(0.149, 0.208, 0.29, 0.7)
	draw_arc(aim, CROSSHAIR_RADIUS, 0.0, TAU, 32, line_color, 1.2, true)

	# 4 vạch ngắm chữ thập chừa khoảng trống quanh tâm.
	for i in range(4):
		var dir := Vector2.from_angle(i * PI * 0.5)
		draw_line(aim + dir * CROSSHAIR_INNER_RADIUS, aim + dir * CROSSHAIR_OUTER_RADIUS, line_color, 1.2, true)

	# Các chấm báo đạn quanh hồng tâm (tự thích ứng 4 hoặc 5 viên khi nâng cấp Extended Drum).
	var empty_dot_color := Color(0.149, 0.208, 0.29, 0.25)
	var pip_total := maxi(1, ammo_max)
	for i in range(pip_total):
		var angle := deg_to_rad(45.0) + float(i) * (TAU / float(pip_total))
		var dot_pos := aim + Vector2.from_angle(angle) * CROSSHAIR_AMMO_RADIUS
		var dot_color := Constants.COLOR_PLAYER_BULLET if i < ammo_current else empty_dot_color
		draw_circle(dot_pos, CROSSHAIR_AMMO_DOT_RADIUS, dot_color)
