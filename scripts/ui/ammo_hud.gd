class_name AmmoHUD
extends Control

@export var player_path: NodePath

@onready var reload_bar: ProgressBar = $ReloadBar

var _player: PlayerTank
var _icons: Array[TextureRect] = []

func _ready() -> void:
	_player = get_node(player_path) as PlayerTank
	for child in $Shells.get_children():
		_icons.append(child as TextureRect)
	_update_hud()

func _process(_delta: float) -> void:
	_update_hud()

func _update_hud() -> void:
	if not is_instance_valid(_player):
		return
	var ammo := _player.weapon.ammo_count()
	for i in _icons.size():
		_icons[i].modulate = Color.WHITE if i < ammo else Color(1.0, 1.0, 1.0, 0.18)
	reload_bar.visible = _player.weapon.is_reloading()
	reload_bar.value = _player.weapon.reload_progress() * 100.0
