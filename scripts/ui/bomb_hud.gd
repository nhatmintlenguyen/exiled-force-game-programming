class_name BombHUD
extends Control

const HudStyle = preload("res://scripts/ui/tactical_hud_style.gd")

@export var player_path: NodePath

@onready var console_frame: Panel = $ConsoleFrame

var _player: PlayerTank
var _icons: Array[TextureRect] = []


func _ready() -> void:
	modulate.a = HudStyle.CLUSTER_REST_ALPHA
	if console_frame != null:
		console_frame.add_theme_stylebox_override("panel", HudStyle.make_console_frame_style())
	if not player_path.is_empty() and has_node(player_path):
		_player = get_node(player_path) as PlayerTank
	for child in $Bombs.get_children():
		_icons.append(child as TextureRect)
	EventBus.player_bombs_changed.connect(_on_bombs_changed)
	if is_instance_valid(_player):
		_ensure_slot_count(_player.bombs.capacity)
		_update_icons(_player.bombs.remaining_count())
	else:
		_ensure_slot_count(_icons.size())
		_update_icons(_icons.size())


func bind_player(player: PlayerTank) -> void:
	_player = player
	if is_instance_valid(_player) and _player.bombs != null:
		_ensure_slot_count(_player.bombs.capacity)
		_update_icons(_player.bombs.remaining_count())


func _process(delta: float) -> void:
	HudStyle.update_hud_fade(self, delta)


func _on_bombs_changed(remaining: int, capacity: int) -> void:
	_ensure_slot_count(capacity)
	_update_icons(remaining)


func _ensure_slot_count(capacity: int) -> void:
	var target := maxi(0, capacity)
	while _icons.size() < target and not _icons.is_empty():
		var template := _icons[0]
		var extra := template.duplicate() as TextureRect
		extra.name = "Bomb%d" % _icons.size()
		$Bombs.add_child(extra)
		_icons.append(extra)
	var icon_size := 20.0 if target <= 2 else 15.0
	var top_offset := 0.0 if target <= 2 else 2.5
	var step := 26.0 if target <= 2 else (46.0 - icon_size) / float(maxi(1, target - 1))
	for i in _icons.size():
		var icon := _icons[i]
		icon.visible = i < target
		icon.offset_left = float(i) * step
		icon.offset_right = icon.offset_left + icon_size
		icon.offset_top = top_offset
		icon.offset_bottom = top_offset + icon_size


func _update_icons(remaining: int) -> void:
	for i in _icons.size():
		if not _icons[i].visible:
			continue
		_icons[i].modulate = (
			Color.WHITE
			if i < remaining
			else Color(1.0, 1.0, 1.0, 0.18)
		)
