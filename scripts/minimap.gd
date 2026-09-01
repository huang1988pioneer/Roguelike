extends Control
class_name RoguelikeMinimap

var target: Node2D
var world_bounds := Rect2(294.0, 54.0, 900.0, 612.0)
var dungeon
var _last_marker := Vector2(-9999.0, -9999.0)
var _redraw_clock := 0.0


func configure(new_target: Node2D, bounds: Rect2, new_dungeon = null) -> void:
	target = new_target
	world_bounds = bounds
	if new_dungeon != null:
		dungeon = new_dungeon
	_last_marker = Vector2(-9999.0, -9999.0)
	queue_redraw()


func _process(delta: float) -> void:
	_redraw_clock += delta
	var moved := false
	if is_instance_valid(target) and target.global_position.distance_squared_to(_last_marker) >= 16.0:
		_last_marker = target.global_position
		moved = true
	if moved or _redraw_clock >= 0.08:
		_redraw_clock = 0.0
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#090b0b"), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#8d6228"), false, 2.0)
	if dungeon == null:
		return
	var bounds: Rect2i = dungeon.grid_bounds()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	var cell := Vector2(38.0, 30.0)
	var gap := Vector2(16.0, 14.0)
	var graph_size := Vector2(
		float(bounds.size.x) * cell.x + float(bounds.size.x - 1) * gap.x,
		float(bounds.size.y) * cell.y + float(bounds.size.y - 1) * gap.y
	)
	var origin := (size - graph_size) * 0.5
	var room_rects := {}
	for room_id in dungeon.room_ids():
		var room: Dictionary = dungeon.definition(room_id)
		var cell_pos: Vector2i = room["grid"] - bounds.position
		var room_origin := origin + Vector2(float(cell_pos.x) * (cell.x + gap.x), float(cell_pos.y) * (cell.y + gap.y))
		room_rects[room_id] = Rect2(room_origin, cell)
	_draw_corridors(room_rects)
	for room_id in dungeon.room_ids():
		_draw_room_cell(room_id, dungeon.definition(room_id), room_rects[room_id] as Rect2)


func _draw_corridors(room_rects: Dictionary) -> void:
	for room_id in dungeon.room_ids():
		if not dungeon.is_known(room_id):
			continue
		var room: Dictionary = dungeon.definition(room_id)
		var from_rect: Rect2 = room_rects[room_id]
		var exits: Dictionary = room.get("exits", {})
		for direction in exits.keys():
			var dest_id := String(exits[direction])
			if not room_rects.has(dest_id):
				continue
			if dest_id < room_id:
				continue
			var to_rect: Rect2 = room_rects[dest_id]
			var known_link: bool = bool(dungeon.is_known(dest_id)) or bool(dungeon.is_visited(room_id))
			if not known_link:
				continue
			var color := Color(0.62, 0.46, 0.24, 0.85) if dungeon.is_visited(dest_id) and dungeon.is_visited(room_id) else Color(0.32, 0.26, 0.18, 0.55)
			draw_line(from_rect.get_center(), to_rect.get_center(), color, 4.0)


func _draw_room_cell(room_id: String, room: Dictionary, room_rect: Rect2) -> void:
	var known: bool = bool(dungeon.is_known(room_id))
	var visited: bool = bool(dungeon.is_visited(room_id))
	var current: bool = String(dungeon.current_id) == room_id
	if not known and not current:
		return
	var fill := Color(0.10, 0.10, 0.11, 0.92)
	var border := Color("#4a3a28")
	if visited:
		fill = Color(0.18, 0.17, 0.16, 0.96)
		border = Color("#8d6228")
	if dungeon.is_cleared(room_id):
		fill = Color(0.16, 0.20, 0.18, 0.96)
	if current:
		var pulse := 0.55 + sin(Time.get_ticks_msec() * 0.006) * 0.22
		fill = Color(0.12, 0.28, 0.34, 0.88 + pulse * 0.08)
		border = Color("#55d9ff")
	draw_rect(room_rect, fill, true)
	draw_rect(room_rect, border, false, 2.0 if current else 1.0)
	if visited or current:
		_draw_room_icon(room_rect.get_center(), String(room.get("kind", "combat")), current)
	else:
		_draw_unknown_mark(room_rect.get_center())
	if current and is_instance_valid(target) and world_bounds.size.x > 0.0 and world_bounds.size.y > 0.0:
		var normalized := (target.global_position - world_bounds.position) / world_bounds.size
		normalized.x = clampf(normalized.x, 0.12, 0.88)
		normalized.y = clampf(normalized.y, 0.12, 0.88)
		var marker := room_rect.position + normalized * room_rect.size
		draw_circle(marker, 5.5, Color(0.20, 0.85, 1.0, 0.22))
		draw_circle(marker, 2.8, Color("#55d9ff"))
		draw_arc(marker, 5.5, 0.0, TAU, 16, Color("#d9fbff"), 1.0)


func _draw_unknown_mark(center: Vector2) -> void:
	draw_circle(center, 3.0, Color("#7d6a4e"))


func _draw_room_icon(center: Vector2, kind: String, current: bool) -> void:
	var accent := Color("#d8c18b") if not current else Color("#d9fbff")
	match kind:
		"start":
			draw_circle(center, 4.0, accent)
		"treasure":
			draw_rect(Rect2(center - Vector2(5.0, 4.0), Vector2(10.0, 8.0)), Color("#e6a83d"), true)
		"shrine":
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0.0, -6.0),
				center + Vector2(5.0, 5.0),
				center + Vector2(-5.0, 5.0)
			]), Color("#55d9ff"))
		"boss":
			draw_circle(center, 5.0, Color("#c45a58"))
			draw_circle(center + Vector2(-3.0, -1.0), 1.4, Color("#1a0c0c"))
			draw_circle(center + Vector2(3.0, -1.0), 1.4, Color("#1a0c0c"))
		_:
			draw_circle(center, 3.2, Color("#9a4038") if not current else accent)
