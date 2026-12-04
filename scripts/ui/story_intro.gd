class_name StoryIntro
extends Control

const TRAINING_SCENE_PATH := "res://scenes/stages/TrainingChamber.tscn"
const HANDLER_TEXTURE: Texture2D = preload("res://assets/sprites/ui/handler_vane_4f.png")
const PAGES: Array[Dictionary] = [
	{
		"image": preload("res://assets/sprites/story/story_01_prosperity_recruitment.png"),
		"speaker": "YOUR LAST MEMORY",
		"text": "You were a young civilian from Valestia's poorest district. You volunteered for Project Prosperity to keep your family from starving.",
		"portrait": -1,
	},
	{
		"image": preload("res://assets/sprites/story/story_02_aegis_crossing.png"),
		"speaker": "THE KINGDOM'S PROMISE",
		"text": "The Kingdom promised paid reconstruction work beyond Aegis Wall. Once your transport crossed the gate, armed officers sealed the way back.",
		"portrait": -1,
	},
	{
		"image": preload("res://assets/sprites/story/story_03_scrapper_assignment.png"),
		"speaker": "LABOR ASSET REGISTRY",
		"text": "Your civilian identity was erased and replaced with ASSET 01. They locked you inside a stripped-down M-4 Scrapper built to be expendable.",
		"portrait": -1,
	},
	{
		"image": preload("res://assets/sprites/story/story_04_sector_zero_drop.png"),
		"speaker": "SECTOR ZERO",
		"text": "You were dropped into Sector Zero, where human recruits are forced to fight the autonomous Iron Swarm. Survival is your only path home.",
		"portrait": -1,
	},
	{
		"image": preload("res://assets/sprites/story/story_05_handler_order.png"),
		"speaker": "HANDLER VANE",
		"text": "Asset 01, welcome to Project Prosperity. Complete calibration and clear every arena. Fail, and your family receives nothing.",
		"portrait": 1,
	},
]

@export var characters_per_second: float = 42.0

@onready var background: TextureRect = $Background
@onready var portrait: TextureRect = $DialogueBoard/Portrait
@onready var speaker_name: Label = $DialogueBoard/SpeakerName
@onready var dialogue_text: RichTextLabel = $DialogueBoard/DialogueText
@onready var progress_text: Label = $DialogueBoard/ProgressText
@onready var continue_hint: Label = $DialogueBoard/ContinueHint

var page_index: int = 0
var _typing_progress: float = 0.0
var _page_complete: bool = false


func _ready() -> void:
	if AudioManager != null:
		AudioManager.play_music("menu")
	$SkipButton.pressed.connect(_skip_story)
	_show_page(0)


func _process(delta: float) -> void:
	if _page_complete:
		return
	_typing_progress += characters_per_second * delta
	dialogue_text.visible_characters = mini(
		int(_typing_progress), dialogue_text.text.length()
	)
	if dialogue_text.visible_characters >= dialogue_text.text.length():
		_page_complete = true
		continue_hint.text = "CLICK OR PRESS SPACE TO CONTINUE  >"


func _unhandled_input(event: InputEvent) -> void:
	var advance_requested := event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		advance_requested = (
			mouse_event.pressed
			and mouse_event.button_index == MOUSE_BUTTON_LEFT
		)
	if advance_requested:
		get_viewport().set_input_as_handled()
		advance()


func advance() -> void:
	if not _page_complete:
		dialogue_text.visible_characters = dialogue_text.text.length()
		_page_complete = true
		continue_hint.text = "CLICK OR PRESS SPACE TO CONTINUE  >"
		return
	if page_index >= PAGES.size() - 1:
		_finish_story()
		return
	_show_page(page_index + 1)


func _show_page(index: int) -> void:
	page_index = clampi(index, 0, PAGES.size() - 1)
	var page: Dictionary = PAGES[page_index]
	background.texture = page["image"] as Texture2D
	speaker_name.text = page["speaker"] as String
	dialogue_text.text = page["text"] as String
	progress_text.text = "%02d / %02d" % [page_index + 1, PAGES.size()]
	continue_hint.text = "CLICK OR PRESS SPACE TO REVEAL"
	_typing_progress = 0.0
	_page_complete = false
	dialogue_text.visible_characters = 0
	_set_portrait(page["portrait"] as int)


func _set_portrait(frame: int) -> void:
	portrait.visible = frame >= 0
	var text_left := 116.0 if portrait.visible else 22.0
	speaker_name.offset_left = text_left
	dialogue_text.offset_left = text_left
	if not portrait.visible:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = HANDLER_TEXTURE
	atlas.region = Rect2(frame * 256, 0, 256, 256)
	portrait.texture = atlas


func _skip_story() -> void:
	GameManager.mark_intro_seen()
	GameManager.go_to_stage_select()


func _finish_story() -> void:
	GameManager.mark_intro_seen()
	if GameManager.highest_unlocked_stage <= 1 and GameManager.best_stars.is_empty():
		GameManager.go_to_stage(1)
	else:
		GameManager.go_to_stage_select()


static func story_page_count() -> int:
	return PAGES.size()


static func story_uses_english_text() -> bool:
	return (
		(PAGES[0]["text"] as String).contains("young civilian")
		and (PAGES[2]["text"] as String).contains("ASSET 01")
		and (PAGES[3]["text"] as String).contains("Iron Swarm")
		and (PAGES[4]["speaker"] as String) == "HANDLER VANE"
	)
