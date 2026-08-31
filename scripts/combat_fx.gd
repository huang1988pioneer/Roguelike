extends Node2D
class_name RoguelikeCombatFX

var effect_kind := "gold"
var direction := Vector2.RIGHT
var reach := 110.0
var lifetime := 0.0
var duration := 0.38
var _art_sprite: Sprite2D
var _art_base_scale := Vector2.ONE

const EFFECT_PATHS := {
	"gold": "res://assets/runtime/effects/golden-paw-slash-v2.png",
	"violet": "res://assets/runtime/effects/violet-burst-v2.png",
	"ice": "res://assets/runtime/effects/ice-burst-v2.png"
}

func setup(kind: String, attack_direction: Vector2, attack_reach: float) -> void:
	effect_kind = kind
	direction = attack_direction.normalized() if attack_direction.length_squared() > 0.0 else Vector2.RIGHT
	reach = attack_reach
	z_index = 18
	_build_art_effect()

func _build_art_effect() -> void:
	var texture := load(String(EFFECT_PATHS.get(effect_kind, EFFECT_PATHS["gold"]))) as Texture2D
	if texture == null:
		return
	var desired_width := reach * 2.15
	if effect_kind == "violet":
		desired_width = reach * 2.0
	elif effect_kind == "ice":
		desired_width = reach * 1.42
	_art_sprite = Sprite2D.new()
	_art_sprite.name = "RenderedCombatEffect"
	_art_sprite.texture = texture
	_art_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_art_sprite.material = material
	var uniform_scale := desired_width / float(texture.get_width())
	_art_base_scale = Vector2(uniform_scale, uniform_scale)
	_art_sprite.scale = _art_base_scale * 0.68
	if effect_kind == "gold":
		_art_sprite.position = direction * reach * 0.45
		_art_sprite.rotation = direction.angle() - 0.15
	elif effect_kind == "violet":
		_art_sprite.position = direction * reach * 0.48
		_art_sprite.rotation = direction.angle()
	else:
		_art_sprite.position = direction * reach * 0.48
		_art_sprite.rotation = direction.angle()
	add_child(_art_sprite)

func _process(delta: float) -> void:
	lifetime += delta
	if is_instance_valid(_art_sprite):
		var progress := clampf(lifetime / duration, 0.0, 1.0)
		_art_sprite.scale = _art_base_scale * lerpf(0.68, 1.06, sin(progress * PI * 0.72))
		_art_sprite.modulate.a = pow(1.0 - progress, 0.52)
	queue_redraw()
	if lifetime >= duration:
		queue_free()

func _draw() -> void:
	var progress := clampf(lifetime / duration, 0.0, 1.0)
	var fade := 1.0 - progress
	match effect_kind:
		"violet":
			_draw_violet(progress, fade)
		"ice":
			_draw_ice(progress, fade)
		_:
			_draw_gold(progress, fade)

func _draw_gold(progress: float, fade: float) -> void:
	var rotation_offset := direction.angle()
	var radius := lerpf(34.0, reach, minf(1.0, progress * 1.8))
	draw_arc(Vector2.ZERO, radius, rotation_offset - 0.92, rotation_offset + 0.92, 34, Color(1.0, 0.72, 0.18, 0.88 * fade), 12.0)
	draw_arc(Vector2.ZERO, radius + 5.0, rotation_offset - 0.78, rotation_offset + 0.78, 30, Color(1.0, 0.95, 0.68, 0.78 * fade), 3.0)
	for spark_index in range(7):
		var angle := rotation_offset - 0.85 + float(spark_index) * 0.27
		var spark_origin := Vector2.from_angle(angle) * (radius + float(spark_index % 2) * 8.0)
		draw_line(spark_origin, spark_origin + Vector2.from_angle(angle) * (12.0 + spark_index * 1.5), Color(1.0, 0.70, 0.16, fade), 2.0)

func _draw_violet(progress: float, fade: float) -> void:
	var end := direction * reach * minf(1.0, progress * 2.2)
	draw_line(Vector2.ZERO, end, Color(0.48, 0.12, 0.90, 0.32 * fade), 17.0)
	draw_line(Vector2.ZERO, end, Color(0.75, 0.28, 1.0, 0.86 * fade), 8.0)
	draw_line(Vector2.ZERO, end, Color(0.96, 0.78, 1.0, 0.92 * fade), 2.0)
	draw_circle(end, 19.0 + sin(progress * PI) * 8.0, Color(0.55, 0.15, 1.0, 0.18 * fade))
	for spark_index in range(10):
		var angle := float(spark_index) * TAU / 10.0 + progress * 2.0
		var spark_start := end + Vector2.from_angle(angle) * 9.0
		draw_line(spark_start, spark_start + Vector2.from_angle(angle) * 14.0, Color(0.82, 0.40, 1.0, fade), 2.0)

func _draw_ice(progress: float, fade: float) -> void:
	var center := direction * reach * 0.48
	var radius := lerpf(12.0, 58.0, minf(1.0, progress * 1.7))
	draw_circle(center, radius, Color(0.12, 0.65, 1.0, 0.12 * fade))
	draw_arc(center, radius, 0.0, TAU, 40, Color(0.35, 0.88, 1.0, 0.82 * fade), 4.0)
	for shard_index in range(8):
		var angle := TAU * float(shard_index) / 8.0
		var shard_base := center + Vector2.from_angle(angle) * (radius * 0.62)
		var outward := Vector2.from_angle(angle)
		var side := outward.orthogonal()
		var shard := PackedVector2Array([
			shard_base - side * 5.0,
			center + outward * (radius + 18.0),
			shard_base + side * 5.0,
			center + outward * radius * 0.82
		])
		draw_colored_polygon(shard, Color(0.25, 0.78, 1.0, 0.70 * fade))
		draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2]]), Color(0.78, 0.97, 1.0, fade), 1.4)
