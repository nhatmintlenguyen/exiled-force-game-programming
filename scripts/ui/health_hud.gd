class_name HealthHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

const CRITICAL_BLINK_SPEED := 10.0

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame
@onready var bar: ProgressBar = $Bar
@onready var pips_container: Control = $Pips
@onready var value_label: Label = $ValueLabel
@onready var low_hp_border: ReferenceRect = get_node_or_null("LowHpBorder") as ReferenceRect

var _frame_style: StyleBoxFlat
var _bar_fill_style: StyleBoxFlat
var _pip_styles: Array[StyleBoxFlat] = []
var _is_critical := false
var _is_danger_one_hp := false
var _blink_time := 0.0


func _ready() -> void:
	_frame_style = HudStyle.make_console_frame_style()
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", _frame_style)
	if bar != null:
		_bar_fill_style = HudStyle.apply_bar_styles(bar, HudStyle.COLOR_HP_HIGH, 1, 2)
	if pips_container != null:
		for child in pips_container.get_children():
			var pip := child as Panel
			if pip != null:
				var pip_style := StyleBoxFlat.new()
				pip_style.border_color = HudStyle.COLOR_BORDER
				pip_style.set_border_width_all(1)
				pip_style.set_corner_radius_all(1)
				pip.add_theme_stylebox_override("panel", pip_style)
				_pip_styles.append(pip_style)

	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	EventBus.player_health_changed.connect(_on_health_changed)

	var initial_current := Constants.PLAYER_MAX_HEALTH
	var initial_max := Constants.PLAYER_MAX_HEALTH
	if not player_path.is_empty() and has_node(player_path):
		var player := get_node(player_path) as PlayerTank
		if is_instance_valid(player) and player.health != null:
			initial_current = player.health.current_health
			initial_max = player.health.max_health
	_on_health_changed(initial_current, initial_max)


func bind_player(player: PlayerTank) -> void:
	if is_instance_valid(player) and player.health != null:
		_on_health_changed(player.health.current_health, player.health.max_health)


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)
	if not _is_critical or _frame_style == null:
		return
	_blink_time += delta
	var pulse := 0.5 + 0.5 * sin(_blink_time * CRITICAL_BLINK_SPEED)
	_frame_style.border_color = HudStyle.COLOR_BORDER.lerp(HudStyle.COLOR_HP_LOW, pulse)
	if low_hp_border != null:
		low_hp_border.visible = _is_danger_one_hp
		if _is_danger_one_hp:
			low_hp_border.border_color = Color(0.898, 0.09, 0.247, 0.25 + 0.55 * pulse)


func _on_health_changed(current: float, max_health: float) -> void:
	var pip_count := maxi(1, int(ceil(max_health)))
	_ensure_pip_count(pip_count)
	var ratio := clampf(current / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	var tier_color := _color_for_health(current)

	if bar != null:
		bar.value = ratio * 100.0
	if _bar_fill_style != null:
		_bar_fill_style.bg_color = tier_color

	var active_pips := int(ceil(current))
	for i in _pip_styles.size():
		if i < active_pips:
			_pip_styles[i].bg_color = tier_color
			_pip_styles[i].border_color = HudStyle.COLOR_BORDER
		else:
			_pip_styles[i].bg_color = Color(0.118, 0.161, 0.231, 0.72)
			_pip_styles[i].border_color = HudStyle.COLOR_BORDER

	if value_label != null:
		value_label.text = "%d / %d HP" % [int(ceil(current)), int(ceil(max_health))]

	_is_critical = current <= 2.0
	_is_danger_one_hp = current > 0.0 and current <= 1.0
	if not _is_critical:
		_blink_time = 0.0
		if _frame_style != null:
			_frame_style.border_color = HudStyle.COLOR_BORDER
	if low_hp_border != null:
		low_hp_border.visible = _is_danger_one_hp
		if _is_danger_one_hp:
			low_hp_border.border_color = Color(0.898, 0.09, 0.247, 0.8)


func _ensure_pip_count(target_count: int) -> void:
	if pips_container == null:
		return
	var children := pips_container.get_children()
	while children.size() < target_count:
		var pip := Panel.new()
		pip.name = "Pip%d" % children.size()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pip_style := StyleBoxFlat.new()
		pip_style.border_color = HudStyle.COLOR_BORDER
		pip_style.set_border_width_all(1)
		pip_style.set_corner_radius_all(1)
		pip.add_theme_stylebox_override("panel", pip_style)
		pips_container.add_child(pip)
		_pip_styles.append(pip_style)
		children.append(pip)
	var gap := 2.0
	var pip_w := (100.0 - gap * float(maxi(0, target_count - 1))) / float(maxi(1, target_count))
	for i in children.size():
		var pip := children[i] as Control
		if pip == null:
			continue
		pip.visible = i < target_count
		pip.offset_left = 3.0 + float(i) * (pip_w + gap)
		pip.offset_right = pip.offset_left + pip_w
		pip.offset_top = 2.0
		pip.offset_bottom = 14.0


func _color_for_health(current: float) -> Color:
	if current > 4.0:
		return HudStyle.COLOR_HP_HIGH
	if current > 2.0:
		return HudStyle.COLOR_HP_MID
	return HudStyle.COLOR_HP_LOW
