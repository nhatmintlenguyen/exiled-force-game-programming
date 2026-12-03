class_name VanguardSiege
extends CombatStageBase
## Màn 08: Vanguard Siege (GDD mục 7.3.3).
## Hai lan can đặc ngang 140x20 tại y=110 và y=230; P1 tại (100, 180), 16 kẻ địch qua 3 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": STALKER_SCENE, "position": Vector2(540, 80) },
			{ "scene": STALKER_SCENE, "position": Vector2(540, 280) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 140) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 220) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(480, 180) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(320, 60) },
			{ "scene": STALKER_SCENE, "position": Vector2(320, 300) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(480, 70) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(480, 290) },
			{ "scene": SNIPER_SCENE, "position": Vector2(555, 180) },
		],
		[
			{ "scene": STALKER_SCENE, "position": Vector2(200, 70) },
			{ "scene": STALKER_SCENE, "position": Vector2(200, 290) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(460, 140) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(460, 220) },
			{ "scene": SNIPER_SCENE, "position": Vector2(555, 70) },
			{ "scene": SNIPER_SCENE, "position": Vector2(555, 290) },
		],
	]
