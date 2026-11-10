class_name TutorialHUD
extends Control

const HANDLER_TEXTURE: Texture2D = preload("res://assets/sprites/ui/handler_vane_4f.png")

@onready var portrait: TextureRect = $CommsPanel/Portrait
@onready var title_label: Label = $CommsPanel/Title
@onready var message_label: RichTextLabel = $CommsPanel/Message
@onready var prompt_label: Label = $CommsPanel/Prompt
@onready var progress_label: Label = $CommsPanel/Progress


func set_instruction(
	title: String,
	message: String,
	prompt: String,
	progress: String,
	handler_frame: int = 0
) -> void:
	title_label.text = title
	message_label.text = message
	prompt_label.text = prompt
	progress_label.text = progress
	_set_handler_frame(handler_frame)


func _set_handler_frame(frame: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = HANDLER_TEXTURE
	atlas.region = Rect2(clampi(frame, 0, 3) * 256, 0, 256, 256)
	portrait.texture = atlas
