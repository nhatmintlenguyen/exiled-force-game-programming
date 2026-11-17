class_name HealthHUD
extends Control

@onready var bar: ProgressBar = $Bar
@onready var value_label: Label = $ValueLabel


func _ready() -> void:
	EventBus.player_health_changed.connect(_on_health_changed)
	_on_health_changed(Constants.PLAYER_MAX_HEALTH, Constants.PLAYER_MAX_HEALTH)


func _on_health_changed(current: float, max_health: float) -> void:
	var ratio := clampf(current / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0
	if bar != null:
		bar.value = ratio * 100.0
	if value_label != null:
		value_label.text = "%d / %d HP" % [int(ceil(current)), int(ceil(max_health))]
