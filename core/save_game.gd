extends Node
## Reads and writes the save file. The format carries a version from the first save on,
## so later versions of the game can convert old saves (see the roadmap principles).

const PATH := "user://save.json"
const VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(PATH)


## The saved game, or {} if there is none (or it is from an unknown version).
func load_data() -> Dictionary:
	if not has_save():
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (data is Dictionary) or int(data.get("version", 0)) != VERSION:
		return {}
	return data


func write(data: Dictionary) -> void:
	data.version = VERSION
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))


func delete() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
