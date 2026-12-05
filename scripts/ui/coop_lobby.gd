class_name CoopLobby
extends Control
## F-14: Màn hình tạo phòng / kết nối Co-op 2 người qua ENet LAN (UDP cổng 7777).

const STAGE_IDS := [2, 3, 4, 5, 6]

@onready var status_label: Label = $CardPanel/StatusLabel
@onready var p1_status_label: Label = $CardPanel/PlayersRow/P1Card/StatusLabel
@onready var p2_status_label: Label = $CardPanel/PlayersRow/P2Card/StatusLabel
@onready var stage_label: Label = $CardPanel/StageRow/StageLabel
@onready var prev_stage_btn: Button = $CardPanel/StageRow/PrevButton
@onready var next_stage_btn: Button = $CardPanel/StageRow/NextButton
@onready var ip_input: LineEdit = $CardPanel/ConnectionRow/IpInput
@onready var port_input: LineEdit = $CardPanel/ConnectionRow/PortInput
@onready var host_btn: Button = $CardPanel/ActionRow/HostButton
@onready var join_btn: Button = $CardPanel/ActionRow/JoinButton
@onready var deploy_btn: Button = $CardPanel/ActionRow/DeployButton
@onready var disconnect_btn: Button = $CardPanel/ActionRow/DisconnectButton
@onready var back_btn: Button = $CardPanel/ActionRow/BackButton


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("menu")
	_apply_readable_styles()
	prev_stage_btn.pressed.connect(func(): _shift_stage(-1))
	next_stage_btn.pressed.connect(func(): _shift_stage(1))
	host_btn.pressed.connect(_on_host_pressed)
	join_btn.pressed.connect(_on_join_pressed)
	deploy_btn.pressed.connect(_on_deploy_pressed)
	disconnect_btn.pressed.connect(_on_disconnect_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	if not NetworkManager.is_coop():
		NetworkManager.set_lobby_stage(GameManager.coop_continue_stage_id())
	NetworkManager.lobby_updated.connect(refresh)
	refresh()


func refresh() -> void:
	var st_id := NetworkManager.selected_stage_id
	var st_info := GameManager.get_stage_info(st_id)
	stage_label.text = "%02d · %s" % [st_id, String(st_info.get("name", "Dropzone Trial")).to_upper()]

	var role := NetworkManager.role
	if role == NetworkManager.Role.SOLO:
		status_label.text = NetworkManager.disconnect_error if not NetworkManager.disconnect_error.is_empty() else "SELECT HOST OR JOIN LAN SESSION (PORT 7777)"
		status_label.add_theme_color_override("font_color", Color("E5173F") if not NetworkManager.disconnect_error.is_empty() else Color("1D5FE0"))
		p1_status_label.text = "LOCAL HOST SLOT"
		p2_status_label.text = "NOT CONNECTED"
	elif role == NetworkManager.Role.HOST:
		var has_p2 := NetworkManager.client_peer_id > 0
		status_label.text = "PLAYER 2 JOINED — READY TO DEPLOY" if has_p2 else "HOSTING ON UDP PORT %d — WAITING FOR P2..." % _parsed_port()
		status_label.add_theme_color_override("font_color", Color("2EA043") if has_p2 else Color("1D5FE0"))
		p1_status_label.text = "HOST READY (OLIVE)"
		p2_status_label.text = "CONNECTED (#%d)" % NetworkManager.client_peer_id if has_p2 else "WAITING..."
	else:
		var connected := NetworkManager.local_peer_id > 1
		status_label.text = "CONNECTED TO HOST — WAITING FOR DEPLOY" if connected else "CONNECTING TO %s:%d..." % [ip_input.text, _parsed_port()]
		status_label.add_theme_color_override("font_color", Color("2EA043") if connected else Color("1D5FE0"))
		p1_status_label.text = "HOST (OLIVE)"
		p2_status_label.text = "YOU (COBALT #%d)" % NetworkManager.local_peer_id if connected else "CONNECTING..."

	var is_idle := role == NetworkManager.Role.SOLO
	host_btn.visible = is_idle
	join_btn.visible = is_idle
	ip_input.editable = is_idle
	port_input.editable = is_idle
	prev_stage_btn.disabled = role == NetworkManager.Role.CLIENT
	next_stage_btn.disabled = role == NetworkManager.Role.CLIENT
	deploy_btn.visible = role == NetworkManager.Role.HOST
	deploy_btn.disabled = not NetworkManager.is_peer_ready_to_deploy()
	disconnect_btn.visible = not is_idle


func _parsed_port() -> int:
	var p := int(port_input.text)
	return p if p > 0 and p <= 65535 else Constants.NET_PORT


func _shift_stage(delta: int) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	var idx := STAGE_IDS.find(NetworkManager.selected_stage_id)
	if idx < 0:
		idx = 0
	var next_idx := posmod(idx + delta, STAGE_IDS.size())
	NetworkManager.set_lobby_stage(STAGE_IDS[next_idx])


func _on_host_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	NetworkManager.host_game(_parsed_port())


func _on_join_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	NetworkManager.join_game(ip_input.text, _parsed_port())


func _on_deploy_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	NetworkManager.start_coop_stage(NetworkManager.selected_stage_id)


func _on_disconnect_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	NetworkManager.disconnect_session()


func _on_back_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	NetworkManager.disconnect_session()
	GameManager.go_to_main_menu()


func _apply_readable_styles() -> void:
	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color("DFE6EE")
	btn_norm.border_color = Color("26354A")
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(4)
	var btn_hover := btn_norm.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color("CEDAEE")
	var btn_dis := btn_norm.duplicate() as StyleBoxFlat
	btn_dis.bg_color = Color("E8ECEF")
	btn_dis.border_color = Color("AAB6C4")
	for btn in [prev_stage_btn, next_stage_btn, host_btn, join_btn, deploy_btn, disconnect_btn, back_btn]:
		btn.add_theme_stylebox_override("normal", btn_norm)
		btn.add_theme_stylebox_override("hover", btn_hover)
		btn.add_theme_stylebox_override("pressed", btn_hover)
		btn.add_theme_stylebox_override("disabled", btn_dis)
		btn.add_theme_color_override("font_color", Color("26354A"))
		btn.add_theme_color_override("font_hover_color", Color("1D5FE0"))
		btn.add_theme_color_override("font_disabled_color", Color("8C9AAA"))
	var deploy_sb := btn_norm.duplicate() as StyleBoxFlat
	deploy_sb.bg_color = Color("1D5FE0")
	deploy_sb.border_color = Color("164AB5")
	deploy_btn.add_theme_stylebox_override("normal", deploy_sb)
	deploy_btn.add_theme_color_override("font_color", Color.WHITE)
	var input_sb := StyleBoxFlat.new()
	input_sb.bg_color = Color.WHITE
	input_sb.border_color = Color("26354A")
	input_sb.set_border_width_all(1)
	input_sb.set_corner_radius_all(3)
	for le in [ip_input, port_input]:
		le.add_theme_stylebox_override("normal", input_sb)
		le.add_theme_color_override("font_color", Color("26354A"))
