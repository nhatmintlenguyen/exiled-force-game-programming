class_name WaveBannerHUD
extends Control

@export var wave_start_display_duration: float = 1.5

@onready var banner_panel: Control = $BannerPanel
@onready var banner_title: Label = $BannerPanel/Title
@onready var banner_subtitle: Label = $BannerPanel/Subtitle

var _auto_hide_timer: float = -1.0


func _ready() -> void:
	hide_banner()


func _process(delta: float) -> void:
	if _auto_hide_timer > 0.0:
		_auto_hide_timer -= delta
		if _auto_hide_timer <= 0.0:
			_auto_hide_timer = -1.0
			hide_banner()


func hide_banner() -> void:
	_auto_hide_timer = -1.0
	if banner_panel:
		banner_panel.visible = false


func show_wave_start(wave_num: int, total_waves: int) -> void:
	if banner_panel and banner_title:
		banner_panel.visible = true
		banner_title.text = "WAVE %d / %d" % [wave_num, total_waves]
		if banner_subtitle:
			banner_subtitle.text = "HOSTILES INCOMING"
		_auto_hide_timer = wave_start_display_duration


func show_intermission(cleared_wave: int, _next_wave: int, _duration: float) -> void:
	_auto_hide_timer = -1.0
	if banner_panel and banner_title:
		banner_panel.visible = true
		banner_title.text = "WAVE %d CLEARED" % cleared_wave
		if banner_subtitle:
			banner_subtitle.text = "NEXT WAVE IN 2.0s"


func show_stage_clear() -> void:
	_auto_hide_timer = -1.0
	if banner_panel and banner_title:
		banner_panel.visible = true
		banner_title.text = "STAGE CLEAR"
		if banner_subtitle:
			banner_subtitle.text = "ALL THREATS ELIMINATED"
