extends Node
## Keeps the last errors the engine reports (script errors included), so the HUD can show
## them on a phone without a computer attached. Registered first among the autoloads.

const KEEP := 3

var _logger := ErrorCatcher.new()


func _init() -> void:
	OS.add_logger(_logger)


## The last few errors, newest last.
func last() -> Array[String]:
	return _logger.read()


class ErrorCatcher:
	extends Logger

	var _lines: Array[String] = []
	var _mutex := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := "%s:%d %s: %s" % [file.get_file(), line, function, rationale if not rationale.is_empty() else code]
		_mutex.lock()
		_lines.append(text)
		if _lines.size() > KEEP:
			_lines.pop_front()
		_mutex.unlock()

	func read() -> Array[String]:
		_mutex.lock()
		var copy := _lines.duplicate()
		_mutex.unlock()
		return copy
