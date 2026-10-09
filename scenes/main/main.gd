extends Node2D
## Root scene: puts the world, the camera and the HUD together.

@onready var _world: World = $World
@onready var _camera: Camera2D = $Camera


func _ready() -> void:
	_camera.position = _world.get_map_center()
