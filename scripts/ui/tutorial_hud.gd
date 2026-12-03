class_name TutorialHUD
extends Control

signal comms_opened
signal comms_dismissed

const HANDLER_TEXTURE: Texture2D = preload("res://assets/sprites/ui/handler_vane_4f.png")

@export var characters_per_second: float = 55.0

@onready var comms_panel: Panel = $CommsPanel
@onready var portrait: TextureRect = $CommsPanel/Portrait
@onready var title_label: Label = $CommsPanel/Title
@onready var message_label: RichTextLabel = $CommsPanel/Message
@onready var prompt_label: Label = $CommsPanel/Prompt
@onready var continue_hint: Label = $CommsPanel/ContinueHint
@onready var progress_label: Label = $CommsPanel/Progress

@onready var objective_panel: Panel = $ObjectivePanel
@onready var objective_progress: Label = $ObjectivePanel/ObjectiveProgress
@onready var objective_text: Label = $ObjectivePanel/ObjectiveText
@onready var objective_prompt: Label = $ObjectivePanel/ObjectivePrompt
@onready var stages_button: Button = get_node_or_null("StagesButton") as Button

var _comms_open: bool = false
var _typing_progress: float = 0.0
var _typing_complete: bool = false
var _blink_time: float = 0.0


func _ready() -> void:
	if stages_button != null:
		stages_button.pressed.connect(func(): GameManager.go_to_stage_select())


func _process(delta: float) -> void:
	if not _comms_open:
		return
	if not _typing_complete:
		_typing_progress += characters_per_second * delta
		message_label.visible_characters = mini(
			int(_typing_progress), message_label.text.length()
		)
		if message_label.visible_characters >= message_label.text.length():
			_mark_typing_complete()
	else:
		_blink_time += delta
		continue_hint.modulate.a = 0.55 + 0.45 * absf(sin(_blink_time * 3.2))


func _input(event: InputEvent) -> void:
	if not _comms_open:
		return
	var triggered := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			var code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
			triggered = (
				code == KEY_SPACE
				or code == KEY_ENTER
				or code == KEY_KP_ENTER
			)
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if stages_button != null and stages_button.visible and stages_button.get_global_rect().has_point(mouse_event.position):
			return
		triggered = (
			mouse_event.pressed
			and mouse_event.button_index == MOUSE_BUTTON_LEFT
		)
	if triggered:
		get_viewport().set_input_as_handled()
		advance_or_dismiss()


func set_instruction(
	title: String,
	message: String,
	prompt: String,
	progress: String,
	handler_frame: int = 0,
	objective: String = ""
) -> void:
	title_label.text = title
	message_label.text = message
	prompt_label.text = prompt
	progress_label.text = progress
	_set_handler_frame(handler_frame)

	update_objective(objective if not objective.is_empty() else title, prompt, progress)

	_comms_open = true
	_typing_progress = 0.0
	_typing_complete = false
	_blink_time = 0.0
	message_label.visible_characters = 0
	continue_hint.text = "SPACE / ENTER / CLICK TO SKIP"
	continue_hint.modulate.a = 0.85
	comms_panel.visible = true
	objective_panel.visible = false
	comms_opened.emit()


func update_objective(objective: String, prompt: String, progress: String) -> void:
	objective_text.text = objective
	objective_prompt.text = prompt
	objective_progress.text = progress


func advance_or_dismiss() -> void:
	if not _comms_open:
		return
	if not _typing_complete:
		message_label.visible_characters = message_label.text.length()
		_mark_typing_complete()
		return
	dismiss_comms()


func dismiss_comms() -> void:
	if not _comms_open:
		return
	_comms_open = false
	comms_panel.visible = false
	objective_panel.visible = true
	comms_dismissed.emit()


func is_comms_open() -> bool:
	return _comms_open


func is_typing_complete() -> bool:
	return _typing_complete


func _mark_typing_complete() -> void:
	_typing_complete = true
	_blink_time = 0.0
	continue_hint.text = "SPACE / ENTER / CLICK TO CONTINUE  >"
	continue_hint.modulate.a = 1.0


func _set_handler_frame(frame: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = HANDLER_TEXTURE
	atlas.region = Rect2(clampi(frame, 0, 3) * 256, 0, 256, 256)
	portrait.texture = atlas
