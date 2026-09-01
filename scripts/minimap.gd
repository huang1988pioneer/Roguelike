extends Control
class_name RoguelikeMinimap

const GENERATED_MAP: Texture2D = preload("res://assets/runtime/ui/dungeon-minimap.png")

var target: Node2D
var world_bounds := Rect2(294.0, 54.0, 900.0, 612.0)
var _last_marker := Vector2(-9999.0, -9999.0)

func configure(new_target: Node2D, bounds: Rect2) -> void:
	target = new_target
	world_bounds = bounds
	_last_marker = Vector2(-9999.0, -9999.0)
	queue_redraw()

func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return
	if target.global_position.distance_squared_to(_last_marker) < 16.0:
		return
	_last_marker = target.global_position
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#090b0b"), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#8d6228"), false, 2.0)
	var map_side := minf(size.x - 16.0, size.y - 12.0)
	var map_rect := Rect2(Vector2((size.x - map_side) * 0.5, (size.y - map_side) * 0.5), Vector2(map_side, map_side))
	draw_texture_rect(GENERATED_MAP, map_rect, false, Color(1.0, 1.0, 1.0, 0.92))
	if is_instance_valid(target) and world_bounds.size.x > 0.0 and world_bounds.size.y > 0.0:
		var normalized := (target.global_position - world_bounds.position) / world_bounds.size
		# Keep the live marker inside the generated map's central explored zone.
		var marker_zone := Rect2(map_rect.position + map_rect.size * Vector2(0.31, 0.29), map_rect.size * Vector2(0.38, 0.42))
		var player_marker := marker_zone.position + normalized * marker_zone.size
		draw_circle(player_marker, 6.0, Color(0.20, 0.85, 1.0, 0.22))
		draw_circle(player_marker, 3.2, Color("#55d9ff"))
		draw_arc(player_marker, 6.0, 0.0, TAU, 18, Color("#d9fbff"), 1.0)
