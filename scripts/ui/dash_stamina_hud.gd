class_name DashStaminaHUD
extends Control

@export var player_path: NodePath

@onready var bar: ProgressBar = $Bar

var _player: PlayerTank


func _ready() -> void:
	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank
	EventBus.player_stamina_changed.connect(_on_stamina_changed)
	if is_instance_valid(_player):
		bar.value = _player.dash.stamina_ratio() * 100.0
	else:
		bar.value = 100.0


func _on_stamina_changed(ratio: float) -> void:
	bar.value = ratio * 100.0
