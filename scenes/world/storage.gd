class_name Storage
extends RefCounted
## Items kept in a place: a pile on the ground, the crate, the suitcase, the lean-to.
## Stacks: {id, count, data, age}; age (game minutes) is kept out of data so stacks still merge.
## Space depends on item size (docs/design/inventory.md): big things (large and very large)
## are strictly limited, small and medium items less so, tiny items are never limited.
## A storage without limits (a pile on the ground) takes anything.

signal changed

## {big: max big items, items: max small and medium items}; empty means no limits.
var limits := {}
var stacks: Array[Dictionary] = []


func _init(space := {}) -> void:
	limits = space


func is_empty() -> bool:
	return stacks.is_empty()


## Adds as much as fits; returns what is left over.
func add(item: Dictionary) -> Dictionary:
	var left := item.duplicate(true)
	var fits := mini(int(left.count), _room_for(left.id))
	if fits <= 0:
		return left
	left.count -= fits
	for s in stacks:
		if Data.stackable(s, item):
			s.count += fits
			s.age = 0.0
			changed.emit()
			return left
	var s := Data.stack(item.id, fits, item.data)
	s.age = 0.0
	stacks.append(s)
	changed.emit()
	return left


## "9/12" for small and medium items, plus big things if this storage takes any.
func space_text() -> String:
	if limits.is_empty():
		return ""
	var text := "%d/%d" % [_used("items"), int(limits.get("items", 0))]
	if int(limits.get("big", 0)) > 0:
		text += ", big %d/%d" % [_used("big"), int(limits.big)]
	return text


func count(id: String, filter := Callable()) -> int:
	var total := 0
	for s in stacks:
		if s.id == id and (not filter.is_valid() or filter.call(s)):
			total += int(s.count)
	return total


## Removes up to `amount` of an item; returns how many were removed.
func take(id: String, amount: int, filter := Callable()) -> int:
	var taken := 0
	for s in stacks:
		if taken >= amount or s.id != id or (filter.is_valid() and not filter.call(s)):
			continue
		var n := mini(amount - taken, int(s.count))
		s.count -= n
		taken += n
	_remove_empty()
	return taken


## Removes up to `amount` from one stack; returns what was removed.
func take_at(index: int, amount: int) -> Dictionary:
	var s := stacks[index]
	var n := mini(amount, int(s.count))
	var removed := Data.stack(s.id, n, s.data)
	s.count -= n
	_remove_empty()
	return removed


## Drops emptied stacks and tells listeners that something changed.
func prune() -> void:
	_remove_empty()


## Which limit an item counts against: "big", "items", or "" (tiny: never limited).
static func size_class(id: String) -> String:
	match Data.item(id).get("size", "medium"):
		"tiny":
			return ""
		"large", "drag":
			return "big"
	return "items"


func _room_for(id: String) -> int:
	var kind := size_class(id)
	if limits.is_empty() or kind.is_empty():
		return 1 << 30
	return maxi(0, int(limits.get(kind, 0)) - _used(kind))


func _used(kind: String) -> int:
	var total := 0
	for s in stacks:
		if size_class(s.id) == kind:
			total += int(s.count)
	return total


func _remove_empty() -> void:
	var kept: Array[Dictionary] = []
	for s in stacks:
		if s.count > 0:
			kept.append(s)
	stacks = kept
	changed.emit()
