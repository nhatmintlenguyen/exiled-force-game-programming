class_name UpgradeTree
extends Control
## F-20: Cây nâng cấp dùng Sao (6 nâng cấp, tổng 15★ qua 2 nhánh Firepower và Survivability).

const COLOR_CARD := Color("EAF0F4")
const COLOR_CARD_OWNED := Color("DCEFE2")
const COLOR_BORDER := Color("26354A")
const COLOR_OWNED_BORDER := Color("2EA043")
const COLOR_ACCENT := Color("1D5FE0")
const COLOR_STAR := Color("E5A00D")
const COLOR_MUTED := Color("60748C")

@onready var stars_status_label: Label = $HeaderPanel/StarsStatusLabel
@onready var refund_button: Button = $HeaderPanel/RefundButton
@onready var stages_button: Button = $HeaderPanel/StagesButton
@onready var menu_button: Button = $HeaderPanel/MenuButton
@onready var firepower_list: VBoxContainer = $FirepowerColumn/UpgradeList
@onready var survivability_list: VBoxContainer = $SurvivabilityColumn/UpgradeList

var _upgrade_buttons: Dictionary = {}


func _ready() -> void:
	refund_button.pressed.connect(_on_refund_pressed)
	stages_button.pressed.connect(func(): GameManager.go_to_stage_select())
	menu_button.pressed.connect(func(): GameManager.go_to_main_menu())
	refresh()


func refresh() -> void:
	var earned := GameManager.total_campaign_stars()
	var avail := GameManager.available_stars()
	stars_status_label.text = "AVAILABLE: %d ★  (EARNED: %d / 15 ★)" % [avail, earned]
	refund_button.disabled = GameManager.purchased_upgrades.is_empty()

	for container in [firepower_list, survivability_list]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	_upgrade_buttons.clear()

	for info in GameManager.UPGRADES:
		var card := _build_upgrade_card(info)
		if String(info["branch"]) == "Firepower":
			firepower_list.add_child(card)
		else:
			survivability_list.add_child(card)


func _build_upgrade_card(info: Dictionary) -> Panel:
	var uid := String(info["id"])
	var cost := int(info["cost"])
	var owned := GameManager.has_upgrade(uid)
	var can_buy := GameManager.can_purchase_upgrade(uid)

	var card := Panel.new()
	card.custom_minimum_size = Vector2(298, 78)
	card.add_theme_stylebox_override("panel", _make_card_style(owned))

	var name_label := Label.new()
	name_label.position = Vector2(12, 8)
	name_label.size = Vector2(214, 18)
	name_label.text = String(info["name"]).to_upper()
	name_label.add_theme_color_override("font_color", COLOR_BORDER)
	name_label.add_theme_font_size_override("font_size", 11)
	card.add_child(name_label)

	var cost_label := Label.new()
	cost_label.position = Vector2(228, 8)
	cost_label.size = Vector2(58, 18)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.text = "OWNED" if owned else "%d ★" % cost
	cost_label.add_theme_color_override("font_color", COLOR_OWNED_BORDER if owned else COLOR_STAR)
	cost_label.add_theme_font_size_override("font_size", 11)
	card.add_child(cost_label)

	var desc_label := Label.new()
	desc_label.position = Vector2(12, 28)
	desc_label.size = Vector2(274, 16)
	desc_label.text = String(info["description"])
	desc_label.add_theme_color_override("font_color", COLOR_MUTED)
	desc_label.add_theme_font_size_override("font_size", 9)
	card.add_child(desc_label)

	var btn := Button.new()
	btn.position = Vector2(12, 48)
	btn.size = Vector2(274, 22)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 9)
	if owned:
		btn.text = "EQUIPPED"
		btn.disabled = true
	elif can_buy:
		btn.text = "UNLOCK FOR %d ★" % cost
		btn.pressed.connect(func(): _on_buy_upgrade(uid))
	else:
		btn.text = "NEED %d ★" % cost
		btn.disabled = true
	card.add_child(btn)
	_upgrade_buttons[uid] = btn

	return card


func get_upgrade_button(upgrade_id: String) -> Button:
	return _upgrade_buttons.get(upgrade_id, null) as Button


func _make_card_style(owned: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_CARD_OWNED if owned else COLOR_CARD
	style.border_color = COLOR_OWNED_BORDER if owned else COLOR_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	return style


func _on_buy_upgrade(uid: String) -> void:
	if GameManager.purchase_upgrade(uid):
		refresh()


func _on_refund_pressed() -> void:
	GameManager.refund_all_upgrades()
	refresh()
