class_name AmmoHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame
@onready var reload_bar: ProgressBar = $ReloadBar

var _player: PlayerTank
var _icons: Array[TextureRect] = []


func _ready() -> void:
	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", HudStyle.make_console_frame_style())
	if reload_bar != null:
		HudStyle.apply_bar_styles(reload_bar, HudStyle.COLOR_RELOAD_FILL, 1, 2)

	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank
	for child in $Shells.get_children():
		_icons.append(child as TextureRect)
	EventBus.player_ammo_changed.connect(_on_ammo_changed)
	EventBus.player_reload_started.connect(_on_reload_started)
	EventBus.player_reload_progress.connect(_on_reload_progress)
	EventBus.player_reload_completed.connect(_on_reload_completed)
	if is_instance_valid(_player):
		_ensure_slot_count(_player.weapon.magazine_size)
		_update_icons(_player.weapon.ammo_count())
		reload_bar.visible = _player.weapon.is_reloading()
		reload_bar.value = _player.weapon.reload_progress() * 100.0
	else:
		_ensure_slot_count(_icons.size())
		_update_icons(_icons.size())
		reload_bar.visible = false


func bind_player(player: PlayerTank) -> void:
	_player = player
	if is_instance_valid(_player) and _player.weapon != null:
		_ensure_slot_count(_player.weapon.magazine_size)
		_update_icons(_player.weapon.ammo_count())
		reload_bar.visible = _player.weapon.is_reloading()
		reload_bar.value = _player.weapon.reload_progress() * 100.0


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)


func _on_ammo_changed(current: int, max_capacity: int) -> void:
	_ensure_slot_count(max_capacity)
	_update_icons(current)


func _ensure_slot_count(max_capacity: int) -> void:
	var target := maxi(1, max_capacity)
	while _icons.size() < target and not _icons.is_empty():
		var template := _icons[0]
		var extra := template.duplicate() as TextureRect
		extra.name = "Shell%d" % _icons.size()
		$Shells.add_child(extra)
		_icons.append(extra)
	var step := 22.0 if target <= 4 else (82.0 - 16.0) / float(maxi(1, target - 1))
	for i in _icons.size():
		var icon := _icons[i]
		icon.visible = i < target
		icon.offset_left = float(i) * step
		icon.offset_right = icon.offset_left + 16.0
		icon.offset_top = 0.0
		icon.offset_bottom = 16.0


func _update_icons(ammo: int) -> void:
	for i in _icons.size():
		if not _icons[i].visible:
			continue
		_icons[i].modulate = Color.WHITE if i < ammo else Color(1.0, 1.0, 1.0, 0.18)


func _on_reload_started(_duration: float) -> void:
	reload_bar.visible = true
	reload_bar.value = 0.0


func _on_reload_progress(progress: float) -> void:
	reload_bar.visible = true
	reload_bar.value = progress * 100.0


func _on_reload_completed() -> void:
	reload_bar.visible = false
	reload_bar.value = 100.0
