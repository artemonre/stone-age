extends CanvasLayer
## On-screen UI. Lives on its own layer so the world never depends on screen layout.

@onready var _info: Label = %Info


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_info)
	add_child(timer)
	_update_info()


func _update_info() -> void:
	_info.text = "v%s  ·  %d FPS" % [
		ProjectSettings.get_setting("application/config/version"),
		Engine.get_frames_per_second(),
	]
