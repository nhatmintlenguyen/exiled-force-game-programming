class_name FortressPerimeter
extends CombatStageBase
## Màn 09: Fortress Perimeter (GDD mục 7.3.3).
## Tuyến phòng thủ tường so le + cụm che chắn BreakWall; P1 tại (100, 180), 18 kẻ địch qua 3 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 290) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 120) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 240) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(420, 180) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(300, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(300, 290) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 70) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 290) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 120) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 240) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(260, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(420, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(520, 100) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(520, 260) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 60) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 300) },
		],
	]
