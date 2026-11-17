extends RefCounted
## Shared GDD-aligned StyleBoxFlat builders for the bottom-left Tactical Console Cluster.

const COLOR_FRAME_BG := Color("E5DFD0")
const COLOR_BORDER := Color("26354A")
const COLOR_TRACK_BG := Color("1E293B")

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
