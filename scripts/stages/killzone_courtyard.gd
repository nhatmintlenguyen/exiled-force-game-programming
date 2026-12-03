class_name KillzoneCourtyard
extends CombatStageBase
## Màn 07: Killzone Courtyard (GDD mục 7.3.3).
## Sân trung tâm trống + 4 lô cốt góc; P1 tại (110, 180), 15 kẻ địch qua 3 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(545, 75) },
			{ "scene": STALKER_SCENE, "position": Vector2(545, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(545, 285) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(490, 140) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(490, 220) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(320, 60) },
			{ "scene": STALKER_SCENE, "position": Vector2(320, 300) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(120, 55) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(120, 305) },
			{ "scene": SNIPER_SCENE, "position": Vector2(565, 55) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(320, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(545, 130) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(545, 230) },
			{ "scene": SNIPER_SCENE, "position": Vector2(565, 55) },
			{ "scene": SNIPER_SCENE, "position": Vector2(565, 305) },
		],
	]
