extends Node2D
class_name RoguelikeArena

## Runtime implementation of the concept-art dungeon.  A production-resolution
## pre-rendered room supplies the stone, moss, props, light, and depth.  The
## procedural drawing path remains as a fallback if the texture is unavailable.

const DUNGEON_HALL: Texture2D = preload("res://assets/runtime/environment/dungeon-room-v2.png")
const DUNGEON_VAULT: Texture2D = preload("res://assets/runtime/environment/dungeon-room-v1.png")
const DUNGEON_BACKGROUND: Texture2D = DUNGEON_HALL

var arena_size := Vector2(1536.0, 1024.0)
var play_area := Rect2(294.0, 54.0, 900.0, 612.0)
var room_title := "入口大廳"
var room_tint := Color.WHITE
var overlay_color := Color(0.04, 0.03, 0.02, 0.08)
var door_states: Dictionary = {}
var highlighted_door := ""
var _room_texture: Texture2D = DUNGEON_HALL
var _elapsed := 0.0
var _redraw_clock := 0.0
var _title_label: Label
var _door_labels: Array[Label] = []

const TILE_SIZE := 42.0
const FLOOR_A := Color("#181a19")
const FLOOR_B := Color("#1d201d")
const MORTAR := Color("#0e100f")
const BRONZE := Color("#8d6228")
const GOLD := Color("#e6a83d")
const CYAN := Color("#55d9ff")
const VIOLET := Color("#a24cff")

func _ready() -> void:
	z_index = -20
	_update_layout(get_viewport_rect().size)
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	var viewport_size := get_viewport_rect().size
	if viewport_size != arena_size and viewport_size.x > 0.0 and viewport_size.y > 0.0:
		_update_layout(viewport_size)
		queue_redraw()
		return
	# Door glow and the procedural fallback both need a low-rate redraw.
	_redraw_clock += delta
	if _redraw_clock >= 1.0 / 18.0:
		_redraw_clock = 0.0
		if not door_states.is_empty() or _room_texture == null:
			queue_redraw()

func _update_layout(viewport_size: Vector2) -> void:
	arena_size = viewport_size
	var scale_factor := viewport_size / Vector2(1536.0, 1024.0)
	play_area = Rect2(Vector2(294.0, 54.0) * scale_factor, Vector2(900.0, 612.0) * scale_factor)
	if not door_states.is_empty():
		_sync_room_labels()

func get_play_area() -> Rect2:
	return play_area


func present(room: Dictionary, states: Dictionary) -> void:
	room_title = String(room.get("name", "地牢"))
	room_tint = room.get("tint", Color.WHITE)
	overlay_color = room.get("overlay", Color(0.04, 0.03, 0.02, 0.08))
	_room_texture = DUNGEON_VAULT if String(room.get("art", "hall")) == "vault" else DUNGEON_HALL
	door_states = states
	_sync_room_labels()
	queue_redraw()


func set_highlighted_door(direction: String) -> void:
	if highlighted_door == direction:
		return
	highlighted_door = direction
	queue_redraw()


func get_door_rect(direction: String) -> Rect2:
	var center := play_area.get_center()
	match direction:
		"north":
			return Rect2(Vector2(center.x - 58.0, play_area.position.y), Vector2(116.0, 54.0))
		"south":
			return Rect2(Vector2(center.x - 58.0, play_area.end.y - 54.0), Vector2(116.0, 54.0))
		"east":
			return Rect2(Vector2(play_area.end.x - 54.0, center.y - 58.0), Vector2(54.0, 116.0))
		"west":
			return Rect2(Vector2(play_area.position.x, center.y - 58.0), Vector2(54.0, 116.0))
		_:
			return Rect2()


func get_entry_position(from_direction: String) -> Vector2:
	var center := play_area.get_center()
	var inset := 118.0
	match from_direction:
		"north":
			return Vector2(center.x, play_area.position.y + inset)
		"south":
			return Vector2(center.x, play_area.end.y - inset)
		"east":
			return Vector2(play_area.end.x - inset, center.y)
		"west":
			return Vector2(play_area.position.x + inset, center.y)
		_:
			return center


func _sync_room_labels() -> void:
	if not is_instance_valid(_title_label):
		_title_label = Label.new()
		_title_label.name = "RoomTitle"
		_title_label.size = Vector2(240.0, 24.0)
		_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_title_label.add_theme_font_size_override("font_size", 15)
		_title_label.add_theme_color_override("font_color", Color("#f0c878"))
		_title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.92))
		_title_label.add_theme_constant_override("outline_size", 4)
		_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title_label.z_index = 4
		add_child(_title_label)
	_title_label.text = room_title
	_title_label.position = play_area.position + Vector2(16.0, 8.0)
	for label in _door_labels:
		if is_instance_valid(label):
			label.queue_free()
	_door_labels.clear()
	for direction in door_states.keys():
		var state: Dictionary = door_states[direction]
		var opened := bool(state.get("open", false))
		var door_rect := get_door_rect(String(direction))
		var label := Label.new()
		label.text = ("%s" % ("進入" if opened else "上鎖")) + " · " + String(state.get("name", ""))
		label.size = Vector2(150.0, 20.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color("#8ae9ff") if opened else Color("#c48a7a"))
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
		label.add_theme_constant_override("outline_size", 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.z_index = 5
		match String(direction):
			"north":
				label.position = Vector2(door_rect.get_center().x - 75.0, door_rect.end.y + 2.0)
			"south":
				label.position = Vector2(door_rect.get_center().x - 75.0, door_rect.position.y - 22.0)
			"east":
				label.position = Vector2(door_rect.position.x - 154.0, door_rect.get_center().y - 10.0)
			"west":
				label.position = Vector2(door_rect.end.x + 4.0, door_rect.get_center().y - 10.0)
		add_child(label)
		_door_labels.append(label)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color("#070807"))
	if _room_texture != null:
		draw_texture_rect(_room_texture, play_area, false, room_tint)
		draw_rect(play_area, overlay_color, true)
		draw_rect(play_area, Color(0.66, 0.42, 0.14, 0.72), false, 2.0)
		_draw_doors()
	else:
		_draw_floor()
		_draw_walls()
		_draw_environment_props()
		_draw_lighting()
		_draw_doors()

func _draw_floor() -> void:
	draw_rect(play_area, Color("#111310"), true)
	var columns := int(ceil(play_area.size.x / TILE_SIZE))
	var rows := int(ceil(play_area.size.y / TILE_SIZE))
	for row in range(rows):
		for column in range(columns):
			var origin := play_area.position + Vector2(column * TILE_SIZE, row * TILE_SIZE)
			var inset := 1.0 + float((column * 7 + row * 11) % 3)
			var tile_rect := Rect2(origin + Vector2(inset, inset), Vector2(TILE_SIZE - inset * 2.0, TILE_SIZE - inset * 2.0))
			var color := FLOOR_A if (column + row) % 2 == 0 else FLOOR_B
			color = color.lightened(float((column * 13 + row * 5) % 4) * 0.012)
			draw_rect(tile_rect, color, true)
			draw_rect(tile_rect, MORTAR, false, 1.0)
			if (column * 17 + row * 23) % 11 == 0:
				var crack_start := tile_rect.position + Vector2(tile_rect.size.x * 0.25, tile_rect.size.y * 0.2)
				draw_polyline(PackedVector2Array([
					crack_start,
					crack_start + Vector2(8.0, 7.0),
					crack_start + Vector2(5.0, 17.0),
					crack_start + Vector2(13.0, 25.0)
				]), Color("#090a09"), 1.4)
			if (column * 5 + row * 19) % 17 == 0:
				draw_circle(tile_rect.position + tile_rect.size * 0.72, 4.0, Color(0.15, 0.25, 0.10, 0.32))

	var center := play_area.get_center()
	draw_circle(center, 76.0, Color(0.03, 0.04, 0.035, 0.55))
	draw_arc(center, 74.0, 0.0, TAU, 64, Color(0.50, 0.36, 0.18, 0.38), 2.0)
	draw_arc(center, 55.0, 0.0, TAU, 48, Color(0.23, 0.42, 0.47, 0.28), 1.5)
	for spoke in range(8):
		var direction := Vector2.from_angle(TAU * float(spoke) / 8.0)
		draw_line(center + direction * 55.0, center + direction * 72.0, Color(0.55, 0.42, 0.21, 0.34), 2.0)

func _draw_walls() -> void:
	var thickness := 22.0
	var top_wall := Rect2(play_area.position - Vector2(10.0, 20.0), Vector2(play_area.size.x + 20.0, thickness))
	var left_wall := Rect2(play_area.position - Vector2(12.0, 0.0), Vector2(thickness, play_area.size.y + 8.0))
	var right_wall := Rect2(Vector2(play_area.end.x - 10.0, play_area.position.y), Vector2(thickness, play_area.size.y + 8.0))
	for wall in [top_wall, left_wall, right_wall]:
		draw_rect(wall, Color("#24211c"), true)
		draw_rect(wall, Color("#0b0c0b"), false, 3.0)

	var block_width := 52.0
	var block_count := int(ceil(top_wall.size.x / block_width))
	for block in range(block_count):
		var block_rect := Rect2(top_wall.position + Vector2(block * block_width, 1.0), Vector2(block_width - 2.0, thickness - 2.0))
		draw_rect(block_rect, Color("#302c24").lightened(float(block % 3) * 0.025), true)
		draw_rect(block_rect, Color("#171612"), false, 1.0)

	for side_x in [left_wall.position.x, right_wall.position.x]:
		var count := int(ceil(left_wall.size.y / 44.0))
		for block in range(count):
			var block_rect := Rect2(Vector2(side_x + 1.0, play_area.position.y + block * 44.0), Vector2(thickness - 2.0, 42.0))
			draw_rect(block_rect, Color("#2b2821").lightened(float((block + 1) % 3) * 0.018), true)
			draw_rect(block_rect, Color("#14130f"), false, 1.0)

	for pillar_position in [
		play_area.position + Vector2(15.0, 22.0),
		Vector2(play_area.end.x - 15.0, play_area.position.y + 22.0),
		Vector2(play_area.position.x + 15.0, play_area.end.y - 22.0),
		play_area.end - Vector2(15.0, 22.0)
	]:
		_draw_pillar(pillar_position)

func _draw_pillar(position: Vector2) -> void:
	draw_circle(position + Vector2(3.0, 8.0), 24.0, Color(0.0, 0.0, 0.0, 0.48))
	draw_rect(Rect2(position - Vector2(16.0, 24.0), Vector2(32.0, 48.0)), Color("#343026"), true)
	draw_rect(Rect2(position - Vector2(19.0, 27.0), Vector2(38.0, 9.0)), Color("#4a402d"), true)
	draw_rect(Rect2(position - Vector2(19.0, -18.0), Vector2(38.0, 9.0)), Color("#211e19"), true)
	draw_circle(position, 7.0, Color("#151712"))
	draw_arc(position, 8.0, 0.0, TAU, 20, BRONZE, 1.3)

func _draw_environment_props() -> void:
	var chest_position := play_area.position + Vector2(play_area.size.x * 0.43, 38.0)
	_draw_chest(chest_position)
	for offset in [Vector2(42.0, 18.0), Vector2(54.0, 25.0), Vector2(35.0, 30.0)]:
		draw_circle(chest_position + offset, 5.0, Color("#d6962e"))
		draw_arc(chest_position + offset, 5.0, 0.0, TAU, 16, Color("#ffcf62"), 1.0)

	_draw_shrine(play_area.position + Vector2(play_area.size.x - 98.0, 82.0))
	_draw_crystals(play_area.position + Vector2(78.0, play_area.size.y - 72.0), VIOLET)
	_draw_pot(play_area.position + Vector2(92.0, 92.0))
	_draw_pot(play_area.position + Vector2(120.0, 104.0))
	_draw_crate(play_area.position + Vector2(play_area.size.x - 84.0, play_area.size.y - 76.0))
	_draw_brazier(play_area.position + Vector2(56.0, 48.0), 0.0)
	_draw_brazier(Vector2(play_area.end.x - 58.0, play_area.position.y + 48.0), 1.7)

func _draw_chest(position: Vector2) -> void:
	draw_rect(Rect2(position + Vector2(-30.0, -2.0), Vector2(60.0, 34.0)), Color("#5b3518"), true)
	draw_rect(Rect2(position + Vector2(-31.0, -3.0), Vector2(62.0, 35.0)), Color("#1a120c"), false, 3.0)
	draw_arc(position + Vector2(0.0, -1.0), 30.0, PI, TAU, 28, Color("#84532a"), 13.0)
	draw_arc(position + Vector2(0.0, -1.0), 31.0, PI, TAU, 28, Color("#1a120c"), 3.0)
	draw_line(position + Vector2(0.0, -31.0), position + Vector2(0.0, 31.0), BRONZE, 5.0)
	draw_rect(Rect2(position + Vector2(-6.0, 9.0), Vector2(12.0, 14.0)), GOLD, true)

func _draw_shrine(position: Vector2) -> void:
	var pulse := 0.82 + sin(_elapsed * 2.2) * 0.12
	draw_circle(position, 52.0, Color(0.05, 0.60, 0.95, 0.08 * pulse))
	draw_circle(position, 32.0, Color(0.12, 0.75, 1.0, 0.12 * pulse))
	draw_rect(Rect2(position - Vector2(25.0, 20.0), Vector2(50.0, 42.0)), Color("#202a2d"), true)
	draw_rect(Rect2(position - Vector2(28.0, 23.0), Vector2(56.0, 48.0)), Color("#49606a"), false, 3.0)
	var crystal := PackedVector2Array([
		position + Vector2(0.0, -34.0),
		position + Vector2(14.0, -8.0),
		position + Vector2(8.0, 18.0),
		position + Vector2(-8.0, 18.0),
		position + Vector2(-14.0, -8.0)
	])
	draw_colored_polygon(crystal, Color(0.18, 0.72, 1.0, 0.88))
	draw_polyline(PackedVector2Array([crystal[0], crystal[1], crystal[2], crystal[3], crystal[4], crystal[0]]), CYAN, 2.0)
	draw_line(position + Vector2(0.0, -32.0), position + Vector2(0.0, 16.0), Color("#d3f7ff"), 2.0)

func _draw_crystals(position: Vector2, color: Color) -> void:
	for crystal_data in [
		[Vector2(-22.0, 8.0), 28.0, -0.18],
		[Vector2(0.0, 0.0), 42.0, 0.08],
		[Vector2(24.0, 12.0), 24.0, 0.24]
	]:
		var base: Vector2 = position + crystal_data[0]
		var height: float = crystal_data[1]
		var lean: float = crystal_data[2]
		var polygon := PackedVector2Array([
			base + Vector2(-8.0, 8.0),
			base + Vector2(lean * height, -height),
			base + Vector2(9.0, 8.0),
			base + Vector2(3.0, 15.0),
			base + Vector2(-5.0, 15.0)
		])
		draw_colored_polygon(polygon, Color(color.r, color.g, color.b, 0.78))
		draw_polyline(PackedVector2Array([polygon[0], polygon[1], polygon[2], polygon[3], polygon[4], polygon[0]]), color.lightened(0.25), 1.5)
	draw_circle(position + Vector2(0.0, 8.0), 44.0, Color(color.r, color.g, color.b, 0.08))

func _draw_brazier(position: Vector2, phase: float) -> void:
	var flicker := sin(_elapsed * 9.0 + phase) * 3.0
	draw_circle(position, 48.0 + flicker, Color(1.0, 0.42, 0.06, 0.055))
	draw_rect(Rect2(position + Vector2(-18.0, 8.0), Vector2(36.0, 13.0)), Color("#3b3025"), true)
	draw_arc(position + Vector2(0.0, 5.0), 20.0, 0.0, PI, 20, BRONZE, 4.0)
	var flame := PackedVector2Array([
		position + Vector2(-11.0, 5.0),
		position + Vector2(-4.0, -18.0 - flicker),
		position + Vector2(1.0, -9.0),
		position + Vector2(7.0, -29.0 + flicker),
		position + Vector2(13.0, 5.0)
	])
	draw_colored_polygon(flame, Color("#ff7a18"))
	draw_colored_polygon(PackedVector2Array([
		position + Vector2(-4.0, 4.0),
		position + Vector2(1.0, -13.0),
		position + Vector2(7.0, 4.0)
	]), Color("#ffe57a"))

func _draw_pot(position: Vector2) -> void:
	draw_circle(position + Vector2(0.0, 6.0), 14.0, Color("#49301d"))
	draw_rect(Rect2(position + Vector2(-10.0, -11.0), Vector2(20.0, 7.0)), Color("#744824"), true)
	draw_arc(position + Vector2(0.0, 5.0), 14.0, 0.0, TAU, 24, Color("#1e1710"), 2.0)

func _draw_crate(position: Vector2) -> void:
	draw_rect(Rect2(position - Vector2(24.0, 24.0), Vector2(48.0, 48.0)), Color("#56371d"), true)
	draw_rect(Rect2(position - Vector2(24.0, 24.0), Vector2(48.0, 48.0)), Color("#1b140d"), false, 3.0)
	draw_line(position - Vector2(20.0, 20.0), position + Vector2(20.0, 20.0), Color("#8a5c2d"), 4.0)
	draw_line(position + Vector2(20.0, -20.0), position - Vector2(20.0, -20.0), Color("#8a5c2d"), 4.0)

func _draw_lighting() -> void:
	draw_rect(Rect2(Vector2(play_area.position.x - 8.0, 0.0), Vector2(8.0, arena_size.y)), Color(0.0, 0.0, 0.0, 0.62))
	draw_rect(Rect2(Vector2(play_area.end.x, 0.0), Vector2(8.0, arena_size.y)), Color(0.0, 0.0, 0.0, 0.62))
	draw_rect(play_area, Color("#a17432"), false, 2.0)


func _draw_doors() -> void:
	for direction in door_states.keys():
		_draw_door(String(direction), door_states[direction] as Dictionary)


func _draw_door(direction: String, state: Dictionary) -> void:
	var opened := bool(state.get("open", false))
	var door_rect := get_door_rect(direction)
	var pulse := 0.55 + sin(_elapsed * 4.2) * 0.22
	if highlighted_door == direction:
		pulse = 0.82 + sin(_elapsed * 7.5) * 0.18
	var frame := Color("#3a2a1c")
	var inner := Color(0.08, 0.04, 0.05, 0.92)
	var glow := Color(0.72, 0.18, 0.16, 0.16 + pulse * 0.08)
	if opened:
		frame = Color("#c8a05a")
		inner = Color(0.08, 0.42, 0.58, 0.42 + pulse * 0.22)
		glow = Color(0.35, 0.85, 1.0, 0.16 + pulse * 0.18)
	draw_circle(door_rect.get_center(), 52.0 + pulse * 10.0, glow)
	draw_rect(door_rect.grow(4.0), Color(0.02, 0.02, 0.02, 0.55), true)
	draw_rect(door_rect.grow(2.0), frame, false, 3.0)
	draw_rect(door_rect, inner, true)
	draw_rect(door_rect, frame.lightened(0.18), false, 2.0)
	var center := door_rect.get_center()
	if opened:
		draw_circle(center, 11.0 + pulse * 3.0, Color(0.85, 0.97, 1.0, 0.35 + pulse * 0.2))
		draw_arc(center, 16.0 + pulse * 2.0, 0.0, TAU, 22, Color("#d9fbff"), 1.6)
		var arrow := _door_arrow(direction, center, 18.0 + pulse * 4.0)
		draw_colored_polygon(arrow, Color(0.78, 0.95, 1.0, 0.88))
	else:
		draw_line(door_rect.position + Vector2(8.0, 8.0), door_rect.end - Vector2(8.0, 8.0), Color("#9a4038"), 3.0)
		draw_line(Vector2(door_rect.end.x - 8.0, door_rect.position.y + 8.0), Vector2(door_rect.position.x + 8.0, door_rect.end.y - 8.0), Color("#9a4038"), 3.0)
		draw_circle(center, 7.0, Color("#5c201c"))
		draw_arc(center, 8.0, 0.0, TAU, 16, Color("#c46a58"), 1.4)


func _door_arrow(direction: String, center: Vector2, length: float) -> PackedVector2Array:
	var tip := Vector2.RIGHT
	match direction:
		"north":
			tip = Vector2.UP
		"south":
			tip = Vector2.DOWN
		"west":
			tip = Vector2.LEFT
		_:
			tip = Vector2.RIGHT
	var side := tip.orthogonal()
	return PackedVector2Array([
		center + tip * length,
		center - tip * length * 0.42 + side * 10.0,
		center - tip * length * 0.18,
		center - tip * length * 0.42 - side * 10.0
	])
