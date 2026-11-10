class_name ExplosionEffect
extends Sprite2D

@export var frame_duration: float = 0.05

var _elapsed: float = 0.0

func _ready() -> void:
	frame = 0

func _process(delta: float) -> void:
	_elapsed += delta
	while _elapsed >= frame_duration:
		_elapsed -= frame_duration
		if frame >= hframes - 1:
			queue_free()
			return
		frame += 1
