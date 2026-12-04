class_name FortressPerimeter
extends CombatStageBase
## Màn 05: Fortress Perimeter (GDD mục 7.3.3).
## Tuyến phòng thủ tường so le + cụm che chắn BreakWall; P1 tại (100, 180), 15 kẻ địch qua 3 đợt (3S+2G; 2S+2G+1R; 1S+2G+2R).


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 75) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 285) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 130) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 230) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(300, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(300, 290) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 70) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(500, 290) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 180) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(260, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(420, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(520, 260) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 60) },
			{ "scene": SNIPER_SCENE, "position": Vector2(560, 300) },
		],
	]
