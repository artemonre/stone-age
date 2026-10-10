class_name Storage
extends RefCounted
## Items kept in a place: a pile on the ground, the crate, the suitcase.
## Stacks: {id, count, data, age}; age (game minutes) is kept out of data so stacks still merge.

signal changed

## Most stacks it can hold; 0 means no limit (a pile on the ground).
var capacity := 0
var stacks: Array[Dictionary] = []


func _init(cap := 0) -> void:
	capacity = cap


func is_empty() -> bool:
	return stacks.is_empty()


## Adds as much as fits; returns what is left over.
func add(item: Dictionary) -> Dictionary:
	var left := item.duplicate(true)
	for s in stacks:
		if Data.stackable(s, left):
			s.count += left.count
			s.age = 0.0
			left.count = 0
			changed.emit()
			return left
	if capacity == 0 or stacks.size() < capacity:
		var s := Data.stack(left.id, left.count, left.data)
		s.age = 0.0
		stacks.append(s)
		left.count = 0
		changed.emit()
	return left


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


func _remove_empty() -> void:
	var kept: Array[Dictionary] = []
	for s in stacks:
		if s.count > 0:
			kept.append(s)
	stacks = kept
	changed.emit()
