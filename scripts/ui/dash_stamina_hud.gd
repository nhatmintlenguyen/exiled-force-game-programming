class_name DashStaminaHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

const READY_FLASH_DURATION := 0.35

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame
@onready var bar: ProgressBar = $Bar
@onready var status_label: Label = $StatusLabel

var _player: PlayerTank
var _frame_style: StyleBoxFlat
var _was_ready := true
var _ready_flash_time := 0.0


func _ready() -> void:
	_frame_style = HudStyle.make_console_frame_style()
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", _frame_style)
	if bar != null:
		HudStyle.apply_bar_styles(bar, HudStyle.COLOR_DASH_FILL, 1, 2)

	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank

	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	EventBus.player_stamina_changed.connect(_on_stamina_changed)

	var initial_ratio := _player.dash.stamina_ratio() if is_instance_valid(_player) else 1.0
	_was_ready = initial_ratio >= 1.0
	_apply_stamina(initial_ratio, false)


func bind_player(player: PlayerTank) -> void:
	_player = player
	if is_instance_valid(_player) and _player.dash != null:
		var ratio := _player.dash.stamina_ratio()
		_was_ready = ratio >= 1.0
		_apply_stamina(ratio, false)


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)
	if _ready_flash_time <= 0.0 or _frame_style == null:
		return
	_ready_flash_time = maxf(0.0, _ready_flash_time - delta)
	var t := _ready_flash_time / READY_FLASH_DURATION
	_frame_style.border_color = HudStyle.COLOR_BORDER.lerp(HudStyle.COLOR_READY_FLASH, t)
	_frame_style.bg_color = HudStyle.COLOR_FRAME_BG.lerp(HudStyle.COLOR_READY_FLASH, t * 0.45)
	if _ready_flash_time <= 0.0:
		_frame_style.border_color = HudStyle.COLOR_BORDER
		_frame_style.bg_color = HudStyle.COLOR_FRAME_BG


func _on_stamina_changed(ratio: float) -> void:
	_apply_stamina(ratio, true)


func _apply_stamina(ratio: float, allow_flash: bool) -> void:
	var clamped := clampf(ratio, 0.0, 1.0)
	if bar != null:
		bar.value = clamped * 100.0

	var is_ready := clamped >= 1.0
	if allow_flash and not _was_ready and is_ready:
		_ready_flash_time = READY_FLASH_DURATION
	_was_ready = is_ready

	if status_label != null:
		if is_ready:
			status_label.text = "READY"
			status_label.add_theme_color_override("font_color", HudStyle.COLOR_DASH_FILL)
		elif clamped <= 0.01:
			status_label.text = "BOOST"
			status_label.add_theme_color_override("font_color", Color(0.706, 0.439, 0.063, 1.0))
		else:
			status_label.text = "%d%%" % int(floor(clamped * 100.0))
			status_label.add_theme_color_override("font_color", HudStyle.COLOR_BORDER)
