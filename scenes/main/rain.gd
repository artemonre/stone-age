extends Node2D
## Falling rain drawn over the world (under the HUD) while it rains.

const DROPS := 90
const SPEED := 900.0
const LENGTH := 22.0
const COLOR := Color(0.75, 0.85, 1.0, 0.35)

var _drops: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Weather.changed.connect(func(_raining: bool) -> void: queue_redraw())


func _process(delta: float) -> void:
	if not Weather.raining:
		if not _drops.is_empty():
			_drops.clear()
			queue_redraw()
		return
	var screen := get_viewport_rect().size
	while _drops.size() < DROPS:
		_drops.append(Vector2(_rng.randf() * screen.x, _rng.randf() * screen.y))
	for i in _drops.size():
		_drops[i] += Vector2(-0.25, 1.0) * SPEED * delta
		if _drops[i].y > screen.y:
			_drops[i] = Vector2(_rng.randf() * screen.x * 1.2, -LENGTH)
	queue_redraw()


func _draw() -> void:
	var width := maxf(1.0, get_viewport_rect().size.x / 360.0)
	for d in _drops:
		draw_line(d, d + Vector2(-0.25, 1.0) * LENGTH, COLOR, width)
