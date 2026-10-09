class_name MapObject
extends Sprite2D
## Something standing on a hex. Cycles through its frames if it has more than one.

const FRAME_TIME := 0.35

var type := ""

var _elapsed := 0.0


func _ready() -> void:
	set_process(hframes > 1)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= FRAME_TIME:
		_elapsed -= FRAME_TIME
		frame = (frame + 1) % hframes
