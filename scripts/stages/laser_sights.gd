class_name LaserSights
extends CombatStageBase
## Màn 05: Laser Sights (GDD mục 7.3.3).
## 4 boongke đặc 40x60 đối xứng; giới thiệu Sniper Strider; P1 tại (100, 180), 11 kẻ địch qua 2 đợt.


func _configure_waves() -> Array:
	return [
		[
			{ "scene": SNIPER_SCENE, "position": Vector2(540, 180) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 80) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(540, 280) },
			{ "scene": STALKER_SCENE, "position": Vector2(460, 55) },
			{ "scene": STALKER_SCENE, "position": Vector2(460, 305) },
		],
		[
			{ "scene": SNIPER_SCENE, "position": Vector2(100, 60) },
			{ "scene": SNIPER_SCENE, "position": Vector2(320, 60) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(320, 300) },
			{ "scene": GUNCARRIER_SCENE, "position": Vector2(180, 55) },
			{ "scene": STALKER_SCENE, "position": Vector2(500, 180) },
			{ "scene": STALKER_SCENE, "position": Vector2(320, 180) },
		],
	]
