class_name BreachAndClear
extends CombatStageBase
## Màn 04: Breach & Laser (GDD mục 7.3.3).
## Rào chắn chữ thập BreakWall ở trung tâm + 4 trụ góc; P1 tại (120, 270), 12 kẻ địch qua 3 đợt (4S; 2S+2G; 1R+2G+1S).


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(520, 80) },
			{ "scene": STALKER_SCENE, "position": Vector2(480, 80) },
			{ "scene": STALKER_SCENE, "position": Vector2(520, 120) },
			{ "scene": STALKER_SCENE, "position": Vector2(480, 120) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(120, 80) },
			{ "scene": STALKER_SCENE, "position": Vector2(520, 270) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(440, 80) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(440, 280) },
		],
		[
			{ "scene": SNIPER_SCENE, "position": Vector2(540, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(480, 90) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(480, 270) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 100) },
		],
	]
