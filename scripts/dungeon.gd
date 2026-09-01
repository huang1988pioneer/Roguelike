class_name RoguelikeDungeon
extends RefCounted

## Fixed branching dungeon for one run. Rooms persist as visited/cleared so
## walking through a door changes the live scene instead of spawning the next
## wave in the same hall.

const OPPOSITE := {
	"north": "south",
	"south": "north",
	"east": "west",
	"west": "east"
}
const DIRECTIONS: Array[String] = ["north", "east", "south", "west"]
const MAX_UPGRADES := 3


var current_id := "start"
var visited: Dictionary = {}
var cleared: Dictionary = {}
var collected_loot: Dictionary = {}
var _rooms: Dictionary = {}


static func opposite(direction: String) -> String:
	return String(OPPOSITE.get(direction, "south"))


func _init() -> void:
	_register_rooms()
	reset()


func reset() -> void:
	current_id = "start"
	visited = {"start": true}
	cleared.clear()
	collected_loot.clear()


func definition(room_id: String) -> Dictionary:
	return _rooms.get(room_id, _rooms["start"]) as Dictionary


func current() -> Dictionary:
	return definition(current_id)


func room_ids() -> Array[String]:
	var ids: Array[String] = []
	for room_id in _rooms.keys():
		ids.append(String(room_id))
	ids.sort()
	return ids


func room_count() -> int:
	return _rooms.size()


func visited_count() -> int:
	return visited.size()


func loot_total() -> int:
	var total := 0
	for room in _rooms.values():
		var loot_items: Array = room.get("loot", [])
		total += loot_items.size()
	return total


func collected_count() -> int:
	return collected_loot.size()


func is_visited(room_id: String) -> bool:
	return bool(visited.get(room_id, false))


func is_cleared(room_id: String) -> bool:
	return bool(cleared.get(room_id, false))


func is_known(room_id: String) -> bool:
	if is_visited(room_id):
		return true
	for visited_id in visited.keys():
		var exits: Dictionary = definition(String(visited_id)).get("exits", {})
		for dest in exits.values():
			if String(dest) == room_id:
				return true
	return false


func visit(room_id: String) -> void:
	if not _rooms.has(room_id):
		return
	current_id = room_id
	visited[room_id] = true


func mark_cleared(room_id: String = "") -> void:
	var target_id := current_id if room_id.is_empty() else room_id
	cleared[target_id] = true


func is_loot_collected(room_id: String, index: int) -> bool:
	return bool(collected_loot.get(_loot_key(room_id, index), false))


func mark_loot_collected(room_id: String, index: int) -> void:
	collected_loot[_loot_key(room_id, index)] = true


func neighbor(room_id: String, direction: String) -> String:
	var exits: Dictionary = definition(room_id).get("exits", {})
	return String(exits.get(direction, ""))


func is_door_open(room_id: String, direction: String) -> bool:
	return not neighbor(room_id, direction).is_empty() and is_cleared(room_id)


func door_states(room_id: String = "") -> Dictionary:
	var target_id := current_id if room_id.is_empty() else room_id
	var states := {}
	var exits: Dictionary = definition(target_id).get("exits", {})
	var opened := is_cleared(target_id)
	for direction in exits.keys():
		var dest_id := String(exits[direction])
		states[String(direction)] = {
			"open": opened,
			"name": String(definition(dest_id).get("name", dest_id)),
			"dest": dest_id
		}
	return states


func open_directions(room_id: String = "") -> Array[String]:
	var dirs: Array[String] = []
	var states := door_states(room_id)
	for direction in states.keys():
		if bool(states[direction]["open"]):
			dirs.append(String(direction))
	return dirs


func grid_bounds() -> Rect2i:
	var min_cell := Vector2i(999, 999)
	var max_cell := Vector2i(-999, -999)
	for room in _rooms.values():
		var cell: Vector2i = room["grid"]
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	return Rect2i(min_cell, max_cell - min_cell + Vector2i.ONE)


func _loot_key(room_id: String, index: int) -> String:
	return "%s:%d" % [room_id, index]


func _register_rooms() -> void:
	var rooms: Array[Dictionary] = [
		{
			"id": "start",
			"name": "入口大廳",
			"kind": "start",
			"grid": Vector2i(0, 1),
			"art": "vault",
			"tint": Color(1.0, 0.97, 0.90),
			"overlay": Color(0.08, 0.05, 0.02, 0.08),
			"enemies": 3,
			"boss": false,
			"threat": 1,
			"upgrade": false,
			"loot": [],
			"exits": {"east": "guard"}
		},
		{
			"id": "guard",
			"name": "守衛廳",
			"kind": "combat",
			"grid": Vector2i(1, 1),
			"art": "hall",
			"tint": Color(1.0, 0.98, 0.94),
			"overlay": Color(0.04, 0.03, 0.02, 0.10),
			"enemies": 5,
			"boss": false,
			"threat": 1,
			"upgrade": true,
			"loot": [{"kind": "gold", "pos": Vector2(0.74, 0.68)}],
			"exits": {"west": "start", "east": "cross", "south": "armory"}
		},
		{
			"id": "armory",
			"name": "兵器庫",
			"kind": "combat",
			"grid": Vector2i(1, 2),
			"art": "hall",
			"tint": Color(0.94, 0.88, 0.80),
			"overlay": Color(0.08, 0.04, 0.02, 0.14),
			"enemies": 6,
			"boss": false,
			"threat": 2,
			"upgrade": true,
			"loot": [{"kind": "crystal", "pos": Vector2(0.28, 0.70)}],
			"exits": {"north": "guard"}
		},
		{
			"id": "cross",
			"name": "十字迴廊",
			"kind": "combat",
			"grid": Vector2i(2, 1),
			"art": "hall",
			"tint": Color(0.90, 0.93, 0.98),
			"overlay": Color(0.03, 0.04, 0.06, 0.12),
			"enemies": 6,
			"boss": false,
			"threat": 2,
			"upgrade": true,
			"loot": [],
			"exits": {"west": "guard", "north": "treasure", "south": "shrine", "east": "hall"}
		},
		{
			"id": "treasure",
			"name": "藏寶庫",
			"kind": "treasure",
			"grid": Vector2i(2, 0),
			"art": "vault",
			"tint": Color(1.0, 0.92, 0.70),
			"overlay": Color(0.12, 0.08, 0.02, 0.10),
			"enemies": 0,
			"boss": false,
			"threat": 1,
			"upgrade": false,
			"loot": [
				{"kind": "chest", "pos": Vector2(0.50, 0.36)},
				{"kind": "gold", "pos": Vector2(0.68, 0.62)},
				{"kind": "crystal", "pos": Vector2(0.32, 0.64)},
				{"kind": "soul", "pos": Vector2(0.52, 0.74)}
			],
			"exits": {"south": "cross"}
		},
		{
			"id": "shrine",
			"name": "月光神龕",
			"kind": "shrine",
			"grid": Vector2i(2, 2),
			"art": "vault",
			"tint": Color(0.72, 0.90, 1.0),
			"overlay": Color(0.02, 0.08, 0.12, 0.16),
			"enemies": 0,
			"boss": false,
			"threat": 1,
			"upgrade": true,
			"loot": [{"kind": "soul", "pos": Vector2(0.50, 0.58)}],
			"exits": {"north": "cross"}
		},
		{
			"id": "hall",
			"name": "暗影長廊",
			"kind": "combat",
			"grid": Vector2i(3, 1),
			"art": "hall",
			"tint": Color(0.80, 0.74, 0.86),
			"overlay": Color(0.06, 0.03, 0.08, 0.18),
			"enemies": 8,
			"boss": false,
			"threat": 3,
			"upgrade": true,
			"loot": [{"kind": "gold", "pos": Vector2(0.70, 0.42)}],
			"exits": {"west": "cross", "east": "boss"}
		},
		{
			"id": "boss",
			"name": "王座之間",
			"kind": "boss",
			"grid": Vector2i(4, 1),
			"art": "hall",
			"tint": Color(0.78, 0.52, 0.58),
			"overlay": Color(0.14, 0.02, 0.05, 0.24),
			"enemies": 3,
			"boss": true,
			"threat": 4,
			"upgrade": false,
			"loot": [],
			"exits": {"west": "hall"}
		}
	]
	for room in rooms:
		_rooms[String(room["id"])] = room
