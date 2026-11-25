class_name Prefs
extends RefCounted
## The app's own preferences, apart from the saved game: they outlive New game (the tutorial
## seen, docs/design/tutorial.md#only-on-the-first-playthrough).

const PATH := "user://prefs.cfg"


static func get_value(key: String, default: Variant = null) -> Variant:
	var config := ConfigFile.new()
	config.load(PATH)
	return config.get_value("app", key, default)


static func set_value(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("app", key, value)
	config.save(PATH)
