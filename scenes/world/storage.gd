class_name Storage
extends RefCounted
## Items kept in a place: a pile on the ground, the crate, the suitcase, the lean-to.
## Stacks: {id, count, data}. How long a stack has been kept (game minutes) is data._age,
## which doesn't keep stacks apart; a merged stack takes the older age.
## Space is counted in cells, like the inventory: one cell holds one stack, up to the item's
## stack size. Big things (large and very large) get few cells, small and medium items more,
## tiny items are never limited (docs/design/inventory.md). A storage without limits (a pile
## on the ground) takes anything, in stacks of any size.

signal changed

## {big: cells for big things, items: cells for small and medium things}; empty means no limits.
var limits := {}
var stacks: Array[Dictionary] = []


func _init(space := {}) -> void:
	limits = space


func is_empty() -> bool:
	return stacks.is_empty()


## Adds as much as fits; returns what is left over.
func add(item: Dictionary) -> Dictionary:
	var left := item.duplicate(true)
	var limit := _stack_limit(left.id)
	var added := false
	# First fill matching stacks, then start new ones while there are free cells.
	for s in stacks:
		if left.count > 0 and Data.stackable(s, left) and s.count < limit:
			var n := mini(limit - int(s.count), int(left.count))
			s.count += n
			Data.merge_age(s, left)
			left.count -= n
			added = true
	while left.count > 0 and _free_cells(Storage.size_class(left.id)) > 0:
		var n := mini(limit, int(left.count))
		var s := Data.stack(left.id, n, left.data)
		stacks.append(s)
		left.count -= n
		added = true
	if added:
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


## A stack can be split when it has two or more and there is a free cell for the second part.
func can_split(index: int) -> bool:
	var s := stacks[index]
	return int(s.count) >= 2 and _free_cells(size_class(s.id)) > 0


## Splits a stack in two: `n` of it go to a new stack right after it.
func split(index: int, n: int) -> bool:
	if not can_split(index):
		return false
	var s := stacks[index]
	n = clampi(n, 1, int(s.count) - 1)
	s.count -= n
	var part := Data.stack(s.id, n, s.data)
	stacks.insert(index + 1, part)
	changed.emit()
	return true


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


## How many cells of a size class are taken.
func used_cells(kind: String) -> int:
	var total := 0
	for s in stacks:
		if size_class(s.id) == kind:
			total += 1
	return total


func _free_cells(kind: String) -> int:
	if limits.is_empty() or kind.is_empty():
		return 1 << 30
	return maxi(0, int(limits.get(kind, 0)) - used_cells(kind))


## Stacks in a limited storage hold up to the item's stack size; on the ground (and for tiny
## things) any amount.
func _stack_limit(id: String) -> int:
	if limits.is_empty() or size_class(id).is_empty():
		return 1 << 30
	return Data.max_stack(id)


func _remove_empty() -> void:
	var kept: Array[Dictionary] = []
	for s in stacks:
		if s.count > 0:
			kept.append(s)
	stacks = kept
	changed.emit()
