class_name HealthComponent
extends Node

signal health_changed(current_health: float, max_health: float)
signal depleted

@export var max_health: float = Constants.PLAYER_MAX_HEALTH

var current_health: float = 0.0


func _ready() -> void:
	current_health = max_health


func set_max_health(new_max: float) -> void:
	max_health = maxf(1.0, new_max)
	current_health = max_health
	health_changed.emit(current_health, max_health)


func take_damage(amount: float) -> bool:
	if amount <= 0.0 or current_health <= 0.0:
		return false
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		depleted.emit()
	return true


func health_ratio() -> float:
	if max_health <= 0.0:
		return 0.0
	return current_health / max_health
