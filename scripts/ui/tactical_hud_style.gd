extends RefCounted
## Shared GDD-aligned StyleBoxFlat builders for the bottom-left Tactical Console Cluster.

const COLOR_FRAME_BG := Color(0.898, 0.875, 0.816, 0.76)
const COLOR_BORDER := Color(0.149, 0.208, 0.29, 0.9)
const COLOR_TRACK_BG := Color("1E293B")

const CLUSTER_ZONE := Rect2(0.0, 258.0, 185.0, 102.0)
const CLUSTER_REST_ALPHA := 0.88
const CLUSTER_FADED_ALPHA := 0.22
const CLUSTER_FADE_SPEED := 5.0

const COLOR_HP_HIGH := Color("2EA043")
const COLOR_HP_MID := Color("F2B36B")
const COLOR_HP_LOW := Color("E5173F")

const COLOR_RELOAD_FILL := Color("F2B36B")
const COLOR_DASH_FILL := Color("1D5FE0")
const COLOR_READY_FLASH := Color("F8FAFC")


static func make_console_frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_FRAME_BG
	style.border_color = COLOR_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	return style


static func make_bar_background_style(border_width: int = 1, corner_radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_TRACK_BG
	style.border_color = COLOR_BORDER
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(corner_radius)
	return style


static func make_bar_fill_style(fill_color: Color, inset_border: int = 1, corner_radius: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = Color(0.0, 0.0, 0.0, 0.0)
	style.set_border_width_all(inset_border)
	style.set_corner_radius_all(corner_radius)
	return style


static func apply_bar_styles(
	bar: ProgressBar,
	fill_color: Color,
	border_width: int = 1,
	corner_radius: int = 2
) -> StyleBoxFlat:
	var bg_style := make_bar_background_style(border_width, corner_radius)
	var fill_style := make_bar_fill_style(fill_color, border_width, maxi(1, corner_radius - 1))
	bar.add_theme_stylebox_override("background", bg_style)
	bar.add_theme_stylebox_override("fill", fill_style)
	return fill_style


static func compute_cluster_target_alpha(tree: SceneTree, zone: Rect2 = CLUSTER_ZONE) -> float:
	if tree == null:
		return CLUSTER_REST_ALPHA
	for actor in tree.get_nodes_in_group("tactical_actors"):
		if actor is Node2D and is_instance_valid(actor):
			var node2d := actor as Node2D
			if node2d.visible and zone.has_point(node2d.global_position):
				return CLUSTER_FADED_ALPHA
	if ObjectPoolManager != null:
		for shell in ObjectPoolManager.active_projectiles:
			if is_instance_valid(shell) and shell.visible and zone.has_point(shell.global_position):
				return CLUSTER_FADED_ALPHA
	return CLUSTER_REST_ALPHA


static func update_hud_fade(hud: Control, delta: float, zone: Rect2 = CLUSTER_ZONE) -> void:
	if hud == null or not hud.is_inside_tree():
		return
	var target := compute_cluster_target_alpha(hud.get_tree(), zone)
	hud.modulate.a = move_toward(hud.modulate.a, target, CLUSTER_FADE_SPEED * delta)
