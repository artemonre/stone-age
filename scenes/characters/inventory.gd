class_name Inventory
extends RefCounted
## What a character carries and wears. Slots hold stacks: {id, count, data}.
## Sizes (docs/design/inventory.md):
## - tiny (tinder, a phone): a stack fits in one hand or a pocket;
## - small (a can): one per hand or an armful in both hands, and one per pocket;
## - medium (a bottle, branches): one per hand, or a stack as an armful in both hands;
## - large (an aluminium sheet): one at a time, in both hands;
## - drag (a log, the suitcase): one at a time, in the dragged slot.
## Big things stack only on the ground or in storage.

signal changed

const ROWS := ["hands", "pockets", "bag", "dragged"]
const WEAR_SLOTS := ["head", "body", "layer", "legs", "feet", "wrist", "shoulder"]
## Fills the second hand while the first holds a large item or an armful.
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
		normalize()
		changed.emit()
	return taken


## An armful that shrank to a single item is held in one hand again.
func normalize() -> void:
	var h: Array = slots.hands
	if h[1] is String and h[0] is Dictionary and _size(h[0].id) != "large" and h[0].count <= 1:
		h[1] = null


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
	elif size == "tiny":
		left = _fill(left, ["pockets", "hands"] + _bag_for(size, left.id))
	else:
		left = _to_hands(left)
		if size == "small":
			left = _one_per_slot(left, "pockets")
		left = _fill(left, _bag_for(size, left.id))
	changed.emit()
	return left


## Puts a stack away anywhere except the hands; returns what is left over.
func stash(item: Dictionary) -> Dictionary:
	var size := _size(item.id)
	if size in ["large", "drag"]:
		return item
	var left := item.duplicate(true)
	if size == "tiny":
		left = _fill(left, ["pockets"] + _bag_for(size, left.id))
	else:
		if size == "small":
			left = _one_per_slot(left, "pockets")
		left = _fill(left, _bag_for(size, left.id))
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
			if _needs_both_hands(left):
				slots.hands[i] = null
				slots.hands[0] = left
				slots.hands[1] = BOTH_HANDS
			changed.emit()
			return false
	return true


## Takes an item into the hands, making room if needed: whatever the hands hold goes to
## pockets or bag. Something dragged is let go (returned in `dropped`) for a new thing to drag.
## Returns {left, dropped}: `left` is what couldn't be taken (nothing changes then).
func take_into_hands(item: Dictionary) -> Dictionary:
	var dropped := []
	if _size(item.id) == "drag":
		if slots.dragged[0] != null:
			dropped.append(slots.dragged[0])
			slots.dragged[0] = null
		return {left = add(item), dropped = dropped}
	var before := slots.duplicate(true)
	var left := add(item)
	if left.count <= 0:
		return {left = left, dropped = dropped}
	# Not all of it fit: try again with the hands emptied into pockets and bag,
	# and keep whichever way takes more.
	var first_try := slots.duplicate(true)
	slots = before.duplicate(true)
	var second := add(item) if free_hands() else item.duplicate(true)
	if second.count >= left.count:
		slots = first_try
	else:
		left = second
	changed.emit()
	return {left = left, dropped = dropped}


## Moves a carried stack into a hand (a tool being used). Whatever was in the way is
## put away, or returned to be dropped when there is no room.
func bring_to_hand(row: String, index: int) -> Array:
	var displaced := []
	if row == "hands" or usable_hands() == 0:
		return displaced
	var item := remove_at(row, index)
	var hand := 0
	var both := _needs_both_hands(item)
	if both and usable_hands() < 2:
		return [item]
	if both:
		for i in 2:
			displaced.append_array(_clear_hand(i))
	else:
		hand = 0 if slots.hands[0] == null else (1 if usable_hands() == 2 and slots.hands[1] == null else 0)
		displaced.append_array(_clear_hand(hand))
	slots.hands[hand] = item
	if both:
		slots.hands[1] = BOTH_HANDS
	changed.emit()
	return displaced


## Where the second part of a split stack would go: an empty slot in the same row (for an
## armful of two, the second hand). Returns the slot index, or -1 when there is no room.
func split_slot(row: String, index: int) -> int:
	var list: Array = slots[row]
	var s = list[index]
	if row == "dragged" or not (s is Dictionary) or int(s.count) < 2:
		return -1
	if row == "hands":
		if list[1] is String:
			return 1 if int(s.count) == 2 else -1
		if index >= usable_hands() or usable_hands() < 2:
			return -1
		return 1 - index if list[1 - index] == null else -1
	return list.find(null)


## Splits a stack in two: `n` of it go to a new stack beside it. False when there is no room.
func split(row: String, index: int, n: int) -> bool:
	var at := split_slot(row, index)
	if at < 0:
		return false
	var s: Dictionary = slots[row][index]
	n = clampi(n, 1, int(s.count) - 1)
	s.count -= n
	slots[row][at] = Data.stack(s.id, n, s.data)
	changed.emit()
	return true


## Whether a stack could lie in this slot by itself (whatever is there now): an armful or a
## large thing needs both hands, a pocket holds tiny things or one small thing, the bag what
## it was made for.
func fits_slot(s: Dictionary, row: String, index: int) -> bool:
	var size := _size(s.id)
	match row:
		"hands":
			if size == "drag" or index >= usable_hands():
				return false
			return usable_hands() == 2 if _needs_both_hands(s) else true
		"pockets":
			return size == "tiny" or (size == "small" and int(s.count) == 1)
		"bag":
			return not _bag_for(size, s.id).is_empty() and int(s.count) <= Data.max_stack(s.id)
		"dragged":
			return size == "drag"
	return false


## Moves a stack to another slot: onto the same kind of thing (as much as fits), into an empty
## slot, or swapping places with what is there. False (and nothing changes) if it can't go there.
func move(from_row: String, from_index: int, to_row: String, to_index: int) -> bool:
	if to_row == "hands" and slots.hands[to_index] is String:
		to_index = 0
	if from_row == "hands" and slots.hands[from_index] is String:
		from_index = 0
	if from_row == to_row and from_index == to_index:
		return false
	var a = slots[from_row][from_index]
	if not (a is Dictionary):
		return false
	var backup := {}
	for row: String in slots:
		backup[row] = (slots[row] as Array).duplicate()
	remove_at(from_row, from_index)
	var b = slots[to_row][to_index]
	if b is Dictionary:
		remove_at(to_row, to_index)
	var ok := false
	if b is Dictionary and Data.stackable(a, b):
		var total := int(a.count) + int(b.count)
		var merged := Data.stack(b.id, mini(total, Data.max_stack(b.id)), b.data)
		Data.merge_age(merged, a)
		var rest := total - int(merged.count)
		ok = put_at(merged, to_row, to_index) and (rest == 0 or put_at(Data.stack(a.id, rest, a.data), from_row, from_index))
	else:
		ok = put_at(a, to_row, to_index) and (not (b is Dictionary) or put_at(b, from_row, from_index))
	if not ok:
		slots = backup
		return false
	changed.emit()
	return true


## Puts a stack into an empty slot if it fits there (an armful takes both hands).
func put_at(s: Dictionary, row: String, index: int) -> bool:
	if not fits_slot(s, row, index):
		return false
	var list: Array = slots[row]
	if row == "hands" and _needs_both_hands(s):
		if list[0] != null or list[1] != null:
			return false
		list[0] = s
		list[1] = BOTH_HANDS
		return true
	if list[index] != null:
		return false
	list[index] = s
	return true


## Takes a thing from a pocket or the bag into a hand: a free one, or swapping with what a
## hand holds if that fits where this came from. Otherwise the hand is put away or emptied
## (returned to be dropped).
func hold(row: String, index: int) -> Array:
	var hands: Array = slots.hands
	for i in usable_hands():
		if hands[i] == null:
			return bring_to_hand(row, index)
	for i in usable_hands():
		if move(row, index, "hands", i):
			return []
	return bring_to_hand(row, index)


## Sets how many hands are blocked; returns stacks that no longer fit (to drop).
func set_blocked_hands(n: int) -> Array:
	blocked_hands = n
	var displaced := []
	var h: Array = slots.hands
	if n > 0 and h[1] != null:
		if h[1] is String:
			# A large item or an armful needs both hands: it falls.
			displaced.append(remove_at("hands", 0))
		elif h[0] == null:
			# One thing in the broken arm's hand: the good hand takes it.
			h[0] = h[1]
			h[1] = null
		else:
			displaced.append(remove_at("hands", 1))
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
	elif slot == "shoulder":
		displaced.append_array(_resize_row("bag", "shoulder", "bag_slots"))
	changed.emit()
	return displaced


## Takes an item off and carries it if possible; returns stacks to drop.
func take_off(slot: String) -> Array:
	var item = worn.get(slot)
	if item == null:
		return []
	worn.erase(slot)
	var displaced := []
	var emptied := []
	if slot == "legs":
		emptied = _resize_pockets()
	elif slot == "shoulder":
		emptied = _resize_row("bag", "shoulder", "bag_slots")
	if not emptied.is_empty():
		# What was in the pockets or the bag goes to the hands if it can, else to the ground.
		for s: Dictionary in emptied:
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


## A large thing or an armful (two or more small or medium things).
func needs_both_hands(s: Dictionary) -> bool:
	return _needs_both_hands(s)


func _needs_both_hands(s: Dictionary) -> bool:
	var size := _size(s.id)
	return size == "large" or (size in ["small", "medium"] and int(s.count) > 1)


## Small and medium things: one per hand, or a stack carried as an armful in both hands.
func _to_hands(left: Dictionary) -> Dictionary:
	var limit := Data.max_stack(left.id)
	var h: Array = slots.hands
	# Add to a matching stack already held; a single held item becomes an armful if the other hand is free.
	for i in usable_hands():
		var s = h[i]
		if left.count <= 0 or limit <= 1 or not (s is Dictionary) or not Data.stackable(s, left):
			continue
		if not (h[1] is String):
			if usable_hands() < 2 or h[1 - i] != null:
				continue
			h[0] = s
			h[1] = BOTH_HANDS
		var n := mini(limit - int(s.count), int(left.count))
		s.count += n
		Data.merge_age(s, left)
		left.count -= n
	if left.count <= 0:
		return left
	if usable_hands() == 2 and h[0] == null and h[1] == null and left.count >= 2 and limit > 1:
		var n := mini(limit, int(left.count))
		h[0] = Data.stack(left.id, n, left.data)
		h[1] = BOTH_HANDS
		left.count -= n
		return left
	for i in usable_hands():
		if left.count > 0 and h[i] == null:
			h[i] = Data.stack(left.id, 1, left.data)
			left.count -= 1
	return left


## Puts single items into empty slots of a row (small things in pockets: one each).
func _one_per_slot(left: Dictionary, row: String) -> Dictionary:
	var list: Array = slots[row]
	for i in list.size():
		if left.count <= 0:
			break
		if list[i] == null:
			list[i] = Data.stack(left.id, 1, left.data)
			left.count -= 1
	return left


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
				Data.merge_age(s, left)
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


## The bag row, if the bag worn takes things of this size (long, bulky things never fit).
func _bag_for(size: String, id := "") -> Array:
	var bag = worn.get("shoulder")
	if bag == null or size not in Data.item(bag.id).get("bag_holds", []):
		return []
	if not id.is_empty() and Data.item(id).get("bulky", false):
		return []
	return ["bag"]


func _resize_pockets() -> Array:
	return _resize_row("pockets", "legs", "pockets")


## Makes a row as long as the worn item gives (jeans: pockets, a bag: its slots); returns
## what no longer fits.
func _resize_row(row: String, slot: String, key: String) -> Array:
	var item = worn.get(slot)
	var n := int(Data.item(item.id).get(key, 0)) if item != null else 0
	var list: Array = slots[row]
	var displaced := []
	while list.size() > n:
		var s = list.pop_back()
		if s is Dictionary:
			displaced.append(s)
	while list.size() < n:
		list.append(null)
	return displaced
