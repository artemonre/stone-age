class_name Inventory
extends RefCounted
## What a character carries and wears. Slots hold stacks: {id, count, data}.
## Items are small (pockets, hands, bag), medium (hands, bag), large (both hands)
## or drag (the dragged slot only). See docs/design/inventory.md.

signal changed

const ROWS := ["hands", "pockets", "bag", "dragged"]
const WEAR_SLOTS := ["head", "body", "layer", "legs", "feet", "wrist"]
## Fills the second hand while a large item is held in the first.
const BOTH_HANDS := "both_hands"

var slots := {
	hands = [null, null],
	pockets = [],
	bag = [],
	dragged = [null],
}
var worn := {}
## Hands that can't be used (a broken arm).
var blocked_hands := 0


func usable_hands() -> int:
	return 2 - blocked_hands


func is_dragging() -> bool:
	return slots.dragged[0] != null


## Every carried stack: [{row, index, stack}].
func entries() -> Array:
	var result := []
	for row: String in ROWS:
		var list: Array = slots[row]
		for i in list.size():
			if list[i] is Dictionary:
				result.append({row = row, index = i, stack = list[i]})
	return result


func count(id: String, filter := Callable()) -> int:
	var total := 0
	for entry: Dictionary in entries():
		if entry.stack.id == id and (not filter.is_valid() or filter.call(entry.stack)):
			total += int(entry.stack.count)
	return total


## Removes up to `amount` of an item; returns how many were removed.
func take(id: String, amount: int, filter := Callable()) -> int:
	var taken := 0
	for row: String in ["bag", "pockets", "hands", "dragged"]:
		var list: Array = slots[row]
		for i in list.size():
			var s = list[i]
			if taken >= amount or not (s is Dictionary) or s.id != id:
				continue
			if filter.is_valid() and not filter.call(s):
				continue
			var n := mini(amount - taken, int(s.count))
			s.count -= n
			taken += n
			if s.count <= 0:
				remove_at(row, i)
	if taken > 0:
		changed.emit()
	return taken


## The first carried stack that passes the filter: {row, index, stack} or {}.
func find(filter: Callable) -> Dictionary:
	for entry: Dictionary in entries():
		if filter.call(entry.stack):
			return entry
	return {}


func remove_at(row: String, index: int) -> Dictionary:
	var list: Array = slots[row]
	var s = list[index]
	if not (s is Dictionary):
		return {}
	list[index] = null
	if row == "hands" and index == 0 and list[1] is String:
		list[1] = null
	changed.emit()
	return s


## Adds as much as fits; returns what is left over (count 0 when everything fit).
func add(item: Dictionary) -> Dictionary:
	var left := item.duplicate(true)
	var size := _size(left.id)
	if size == "drag":
		if slots.dragged[0] == null:
			slots.dragged[0] = left.duplicate(true)
			slots.dragged[0].count = 1
			left.count -= 1
	elif size == "large":
		if usable_hands() == 2 and slots.hands[0] == null and slots.hands[1] == null:
			slots.hands[0] = left.duplicate(true)
			slots.hands[0].count = 1
			slots.hands[1] = BOTH_HANDS
			left.count -= 1
	else:
		var rows := ["pockets", "hands", "bag"] if size == "small" else ["hands", "bag"]
		left = _fill(left, rows)
	changed.emit()
	return left


## Puts a stack away anywhere except the hands; returns what is left over.
func stash(item: Dictionary) -> Dictionary:
	var size := _size(item.id)
	if size in ["large", "drag"]:
		return item
	var rows := ["pockets", "bag"] if size == "small" else ["bag"]
	var left := _fill(item.duplicate(true), rows)
	changed.emit()
	return left


## Empties the hands into pockets and bag (needed to drag something while walking).
## Returns false, leaving the rest in the hands, if something doesn't fit.
func free_hands() -> bool:
	for i in 2:
		var s = slots.hands[i]
		if not (s is Dictionary):
			continue
		remove_at("hands", i)
		var left := stash(s)
		if left.count > 0:
			slots.hands[i] = left
			if _size(left.id) == "large":
				slots.hands[1] = BOTH_HANDS
			changed.emit()
			return false
	return true


## Moves a carried stack into a hand (a tool being used). Whatever was in the way is
## put away, or returned to be dropped when there is no room.
func bring_to_hand(row: String, index: int) -> Array:
	var displaced := []
	if row == "hands" or usable_hands() == 0:
		return displaced
	var item := remove_at(row, index)
	var hand := 0
	if _size(item.id) == "large":
		for i in 2:
			displaced.append_array(_clear_hand(i))
	else:
		hand = 0 if slots.hands[0] == null else (1 if usable_hands() == 2 and slots.hands[1] == null else 0)
		displaced.append_array(_clear_hand(hand))
	slots.hands[hand] = item
	if _size(item.id) == "large":
		slots.hands[1] = BOTH_HANDS
	changed.emit()
	return displaced


## Sets how many hands are blocked; returns stacks that no longer fit (to drop).
func set_blocked_hands(n: int) -> Array:
	blocked_hands = n
	var displaced := []
	if n > 0:
		displaced.append_array(_clear_hand(1))
		if slots.hands[0] is Dictionary and _size(slots.hands[0].id) == "large":
			displaced.append_array(_clear_hand(0))
	changed.emit()
	return displaced


## Puts an item on; returns stacks that no longer fit (to drop).
func wear(item: Dictionary) -> Array:
	var slot: String = Data.item(item.id).get("wear", "")
	var displaced := []
	if slot.is_empty():
		return [item]
	if worn.get(slot) != null:
		displaced.append_array(take_off(slot))
	worn[slot] = item
	if slot == "legs":
		displaced.append_array(_resize_pockets())
	changed.emit()
	return displaced


## Takes an item off and carries it if possible; returns stacks to drop.
func take_off(slot: String) -> Array:
	var item = worn.get(slot)
	if item == null:
		return []
	worn.erase(slot)
	var displaced := []
	if slot == "legs":
		# What was in the pockets goes to the hands if it can, else to the ground.
		for s: Dictionary in _resize_pockets():
			var rest := add(s)
			if rest.count > 0:
				displaced.append(rest)
	var left := add(item)
	if left.count > 0:
		displaced.append(left)
	changed.emit()
	return displaced


func is_worn(id: String) -> bool:
	for slot: String in worn:
		if worn[slot] != null and worn[slot].id == id:
			return true
	return false


func _size(id: String) -> String:
	return Data.item(id).get("size", "medium")


func _fill(left: Dictionary, rows: Array) -> Dictionary:
	var limit := Data.max_stack(left.id)
	for row: String in rows:
		var list: Array = slots[row]
		for i in list.size():
			if left.count <= 0:
				return left
			if row == "hands" and i >= usable_hands():
				continue
			var s = list[i]
			if s is Dictionary and Data.stackable(s, left) and s.count < limit:
				var n := mini(limit - int(s.count), int(left.count))
				s.count += n
				left.count -= n
	for row: String in rows:
		var list: Array = slots[row]
		for i in list.size():
			if left.count <= 0:
				return left
			if row == "hands" and i >= usable_hands():
				continue
			if list[i] == null:
				var n := mini(limit, int(left.count))
				list[i] = Data.stack(left.id, n, left.data)
				left.count -= n
	return left


func _clear_hand(i: int) -> Array:
	var s = slots.hands[i]
	if s is String:
		s = slots.hands[0]
		i = 0
	if not (s is Dictionary):
		return []
	remove_at("hands", i)
	var left := stash(s)
	return [left] if left.count > 0 else []


func _resize_pockets() -> Array:
	var legs = worn.get("legs")
	var n := int(Data.item(legs.id).get("pockets", 0)) if legs != null else 0
	var list: Array = slots.pockets
	var displaced := []
	while list.size() > n:
		var s = list.pop_back()
		if s is Dictionary:
			displaced.append(s)
	while list.size() < n:
		list.append(null)
	return displaced
