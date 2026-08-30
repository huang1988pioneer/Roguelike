extends Node2D
class_name RoguelikeArena

## A deterministic, code-drawn placeholder dungeon. It keeps the prototype
## playable before a final tileset is generated, while preserving the same
## dark navy / cyan visual language as the character sheets.

var arena_size := Vector2(1152.0, 720.0)
const TILE_SIZE := 48.0

func _ready() -> void:
	z_index = -20
	queue_redraw()

func _process(_delta: float) -> void:
	var viewport_size := get_viewport_rect().size
	if viewport_size != arena_size and viewport_size.x > 0.0 and viewport_size.y > 0.0:
		arena_size = viewport_size
		queue_redraw()

func _draw() -> void:
	# Deep background and a subtle tile grid make movement readable without a
	# generated tileset yet.
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color("#090d1a"))
	var columns := int(ceil(arena_size.x / TILE_SIZE))
	var rows := int(ceil(arena_size.y / TILE_SIZE))
	for y in range(rows):
		for x in range(columns):
			var base := Color("#141b31") if (x + y) % 2 == 0 else Color("#11172a")
			var tile_rect := Rect2(Vector2(x * TILE_SIZE, y * TILE_SIZE), Vector2(TILE_SIZE, TILE_SIZE))
			draw_rect(tile_rect, base)
			draw_line(tile_rect.position, tile_rect.position + Vector2(TILE_SIZE, 0.0), Color("#202943"), 1.0)
			draw_line(tile_rect.position, tile_rect.position + Vector2(0.0, TILE_SIZE), Color("#202943"), 1.0)

	# Main room and two side chambers, outlined like a simple dungeon blueprint.
	var main_room := Rect2(Vector2(216.0, 144.0), Vector2(720.0, 432.0))
	var left_room := Rect2(Vector2(72.0, 264.0), Vector2(144.0, 192.0))
	var right_room := Rect2(Vector2(936.0, 264.0), Vector2(144.0, 192.0))
	for room in [main_room, left_room, right_room]:
		draw_rect(room, Color("#192440"), true)
		draw_rect(room, Color("#344b78"), false, 3.0)

	# Doorway/corridor accents.
	draw_rect(Rect2(Vector2(168.0, 336.0), Vector2(96.0, 48.0)), Color("#1b2948"), true)
	draw_rect(Rect2(Vector2(888.0, 336.0), Vector2(96.0, 48.0)), Color("#1b2948"), true)
	draw_line(Vector2(216.0, 336.0), Vector2(264.0, 336.0), Color("#5b80c9"), 2.0)
	draw_line(Vector2(888.0, 336.0), Vector2(936.0, 336.0), Color("#5b80c9"), 2.0)

	# A few static rune points provide orientation and a focal point.
	for point in [Vector2(312.0, 216.0), Vector2(840.0, 216.0), Vector2(312.0, 504.0), Vector2(840.0, 504.0)]:
		draw_circle(point, 9.0, Color("#1e4d78"))
		draw_circle(point, 4.0, Color("#51d4e8"))
		draw_arc(point, 15.0, 0.0, TAU, 24, Color("#2d7690"), 1.0)

	# Player spawn marker.
	var center := arena_size * 0.5
	draw_circle(center + Vector2(0.0, 22.0), 34.0, Color(0.02, 0.05, 0.12, 0.55))
	draw_arc(center + Vector2(0.0, 22.0), 36.0, 0.0, TAU, 40, Color("#355d98"), 2.0)

	# Outer frame.
	draw_rect(Rect2(Vector2(12.0, 12.0), arena_size - Vector2(24.0, 24.0)), Color("#26375e"), false, 2.0)
