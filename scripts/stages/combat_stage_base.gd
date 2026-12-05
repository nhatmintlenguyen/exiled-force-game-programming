class_name CombatStageBase
extends Node2D
## Lớp nền chung cho các màn chiến đấu theo wave (Màn 03-05+).

const STALKER_SCENE := "res://scenes/entities/Stalker.tscn"
const GUNCARRIER_SCENE := "res://scenes/entities/Guncarrier.tscn"
const SNIPER_SCENE := "res://scenes/entities/SniperStrider.tscn"

@onready var wave_director: WaveDirector = $WaveDirector


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("combat")
	if NetworkManager != null:
		NetworkManager.bind_stage(self)
	wave_director.waves = _configure_waves()
	wave_director.start()


func _configure_waves() -> Array:
	return []
