class_name BombHUD
extends Control

@export var player_path: NodePath

var _player: PlayerTank
var _icons: Array[TextureRect] = []


func _ready() -> void:
	_player = get_node(player_path) as PlayerTank
	for child in $Bombs.get_children():
		_icons.append(child as TextureRect)
	_update_hud()


func _process(_delta: float) -> void:
	_update_hud()


func _update_hud() -> void:
	if not is_instance_valid(_player):
		return
	var remaining := _player.bombs.remaining_count()
	for i in _icons.size():
		_icons[i].modulate = (
			Color.WHITE
			if i < remaining
			else Color(1.0, 1.0, 1.0, 0.18)
		)
