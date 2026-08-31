extends Label
class_name RoguelikeFloatingNumber

## Small, self-contained combat feedback label that rises and fades in world space.
## It is intentionally lightweight so damage and pickup feedback can be spawned
## without adding another scene to the project.

var lifetime := 0.0
var duration := 0.72
var drift := Vector2(0.0, -46.0)
var start_position := Vector2.ZERO

func setup(message: String, color: Color, world_position: Vector2) -> void:
	text = message
	start_position = world_position
	position = world_position
	size = Vector2(120.0, 34.0)
	offset_left = -60.0
	offset_right = 60.0
	offset_top = -17.0
	offset_bottom = 17.0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 21)
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0.02, 0.012, 0.008, 0.95))
	add_theme_constant_override("outline_size", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 80

func _ready() -> void:
	modulate.a = 1.0

func _process(delta: float) -> void:
	lifetime += delta
	var progress := clampf(lifetime / duration, 0.0, 1.0)
	position = start_position + drift * progress
	modulate.a = 1.0 - smoothstep(0.55, 1.0, progress)
	scale = Vector2.ONE * (1.0 + progress * 0.08)
	if lifetime >= duration:
		queue_free()
