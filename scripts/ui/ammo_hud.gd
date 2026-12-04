class_name AmmoHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame
@onready var reload_bar: ProgressBar = $ReloadBar

var _player: PlayerTank
var _icons: Array[TextureRect] = []


func _ready() -> void:
	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", HudStyle.make_console_frame_style())
	if reload_bar != null:
		HudStyle.apply_bar_styles(reload_bar, HudStyle.COLOR_RELOAD_FILL, 1, 2)

	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank
	for child in $Shells.get_children():
		_icons.append(child as TextureRect)
	EventBus.player_ammo_changed.connect(_on_ammo_changed)
	EventBus.player_reload_started.connect(_on_reload_started)
	EventBus.player_reload_progress.connect(_on_reload_progress)
	EventBus.player_reload_completed.connect(_on_reload_completed)
	if is_instance_valid(_player):
		_update_icons(_player.weapon.ammo_count())
		reload_bar.visible = _player.weapon.is_reloading()
		reload_bar.value = _player.weapon.reload_progress() * 100.0
	else:
		_update_icons(_icons.size())
		reload_bar.visible = false


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)


func _on_ammo_changed(current: int, _max_capacity: int) -> void:
	_update_icons(current)


func _update_icons(ammo: int) -> void:
	for i in _icons.size():
		_icons[i].modulate = Color.WHITE if i < ammo else Color(1.0, 1.0, 1.0, 0.18)


func _on_reload_started(_duration: float) -> void:
	reload_bar.visible = true
	reload_bar.value = 0.0


func _on_reload_progress(progress: float) -> void:
	reload_bar.visible = true
	reload_bar.value = progress * 100.0


func _on_reload_completed() -> void:
	reload_bar.visible = false
	reload_bar.value = 100.0
