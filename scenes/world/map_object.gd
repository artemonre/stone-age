class_name MapObject
extends Sprite2D
## Something standing on a hex. Cycles through its frames if it has more than one.

const FRAME_TIME := 0.35

var type := ""
## Items kept inside (the crate, the suitcase, a pile on the ground); null if none.
var storage: Storage
## Minutes of fire left (a fireplace); 0 means not burning.
var fuel := 0.0
## A shelter's state: condition in percent, what the roof is made of, and its bedding.
var durability := 100.0
var roof := ""
var bedding := ""
var bedding_left := 0.0
## A palm's coconuts up in the crown, and game minutes towards the next one ripening.
var coconuts := 0
var growth := 0.0
## Water in a rain catcher, in the units containers hold (a bottle holds 50).
var water := 0.0
## A pile has been seen (it shows on the map from then on).
var known := false
## A one-time thing has been done here (the engine salvaged, the staves gathered).
var used := false
## Anything else a special object keeps.
var data := {}

var _elapsed := 0.0


func _ready() -> void:
	set_process(hframes > 1)


## Swaps the picture, e.g. a fireplace starting to burn.
func set_look(tex: Texture2D, frames := 1, anchor := Vector2.ZERO) -> void:
	texture = tex
	hframes = frames
	frame = 0
	offset = -anchor
	set_process(frames > 1)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= FRAME_TIME:
		_elapsed -= FRAME_TIME
		frame = (frame + 1) % hframes
