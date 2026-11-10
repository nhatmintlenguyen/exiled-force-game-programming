class_name DashStaminaHUD
extends Control

@export var player_path: NodePath

@onready var bar: ProgressBar = $Bar

var _player: PlayerTank

func _ready() -> void:
	_player = get_node(player_path) as PlayerTank
	_update_bar()

func _process(_delta: float) -> void:
	_update_bar()

func _update_bar() -> void:
	if is_instance_valid(_player):
		bar.value = _player.dash.stamina_ratio() * 100.0
