class_name CrossfireTrenches
extends CombatStageBase
## Màn 03: Crossfire Trenches (GDD mục 7.3.3).
## 4 trụ thép đặc 20x120 chia 3 hào bắn; P1 tại (100, 180), 10 kẻ địch qua 2 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 90) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 270) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(470, 60) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(470, 300) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(320, 80) },
			{ "scene": STALKER_SCENE, "position": Vector2(320, 280) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(170, 60) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(170, 300) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(320, 180) },
		],
	]
