class_name ColossalFortressStage
extends CombatStageBase
## Màn Boss: Colossal Fortress (200 HP, 2 pha + Venting).
## GDD mục 7.3.4: ban đầu chỉ có duy nhất 1 Boss tại (320, 100); 2 trụ chắn 30x80 tại (160, 220) và (480, 220).

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")
const BOSS_SCENE := "res://scenes/entities/BossFortress.tscn"

@onready var boss_hud_panel: Panel = $HUDLayer/BossHealthPanel
@onready var boss_title_label: Label = $HUDLayer/BossHealthPanel/TitleLabel
@onready var boss_hp_bar: ProgressBar = $HUDLayer/BossHealthPanel/Bar
@onready var boss_hp_value: Label = $HUDLayer/BossHealthPanel/ValueLabel
@onready var wave_banner: WaveBannerHUD = $HUDLayer/WaveBannerHUD

var _boss_fill_style: StyleBoxFlat


func _ready() -> void:
	if boss_hud_panel != null:
		boss_hud_panel.add_theme_stylebox_override("panel", HudStyle.make_console_frame_style())
	if boss_hp_bar != null:
		_boss_fill_style = HudStyle.apply_bar_styles(boss_hp_bar, Color("D93A4A"), 1, 2)
	wave_director.enemy_spawned.connect(_on_enemy_spawned)
	super._ready()
	if AudioManager != null:
		AudioManager.play_music("boss")


func _configure_waves() -> Array:
	return [
		[
			{ "scene": BOSS_SCENE, "position": Vector2(320, 100) },
		],
	]


func _on_enemy_spawned(enemy: EnemyBase) -> void:
	if enemy is BossFortress:
		var boss := enemy as BossFortress
		boss.boss_status_changed.connect(_on_boss_status_changed)
		_on_boss_status_changed(boss.health.current_health, boss.max_health, boss.phase, boss.is_venting)


func _on_boss_status_changed(current_hp: float, max_hp: float, phase: int, is_venting: bool) -> void:
	if boss_hp_bar != null:
		boss_hp_bar.value = (clampf(current_hp / max_hp, 0.0, 1.0) * 100.0) if max_hp > 0.0 else 0.0
	if boss_hp_value != null:
		boss_hp_value.text = "%d / %d" % [int(ceil(current_hp)), int(ceil(max_hp))]
	if boss_title_label != null:
		if is_venting:
			boss_title_label.text = "COLOSSAL FORTRESS • VENTING (+50% DMG!)"
		elif phase == 2:
			boss_title_label.text = "COLOSSAL FORTRESS • PHASE 2"
		else:
			boss_title_label.text = "COLOSSAL FORTRESS • PHASE 1"
	if _boss_fill_style != null:
		_boss_fill_style.bg_color = Color("FFC83D") if is_venting else Color("D93A4A")
