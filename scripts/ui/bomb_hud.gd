class_name BombHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame

var _player: PlayerTank
var _icons: Array[TextureRect] = []


func _ready() -> void:
	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", HudStyle.make_console_frame_style())
	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank
	for child in $Bombs.get_children():
		_icons.append(child as TextureRect)
	EventBus.player_bombs_changed.connect(_on_bombs_changed)
	if is_instance_valid(_player):
		_update_icons(_player.bombs.remaining_count())
	else:
		_update_icons(_icons.size())


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)


func _on_bombs_changed(remaining: int, _capacity: int) -> void:
	_update_icons(remaining)


func _update_icons(remaining: int) -> void:
	for i in _icons.size():
		_icons[i].modulate = (
			Color.WHITE
			if i < remaining
			else Color(1.0, 1.0, 1.0, 0.18)
		)
