class_name DropzoneTrial
extends Node2D
## Màn 02: Dropzone Trial (GDD mục 7.3.2).
## Đấu trường trống 640x360, P1 xuất hiện tại (100, 200), 8 kẻ địch qua 2 đợt.

const STALKER_SCENE := "res://scenes/entities/Stalker.tscn"
const GUNCARRIER_SCENE := "res://scenes/entities/Guncarrier.tscn"

@onready var wave_director: WaveDirector = $WaveDirector


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("combat")
	if NetworkManager != null:
		NetworkManager.bind_stage(self)
	wave_director.waves = [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 90) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 150) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 210) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 270) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(320, 60) },
			{ "scene": STALKER_SCENE, "position": Vector2(320, 300) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(100, 60) },
		],
	]
	wave_director.start()
