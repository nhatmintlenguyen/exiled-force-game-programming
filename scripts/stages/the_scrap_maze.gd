class_name TheScrapMaze
extends CombatStageBase
## Màn 06: The Scrap Maze (GDD mục 7.3.3).
## 8 khối thép đặc + 12 BreakWall tạo hành lang hẹp; P1 tại (100, 280), 14 kẻ địch qua 3 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(490, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 120) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(490, 120) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(290, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(350, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 260) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(490, 290) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 180) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(130, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 290) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(270, 50) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(370, 310) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 70) },
		],
	]
