extends Node2D
class_name RoguelikeEnemyProjectile

signal hit_target(damage: float, impact_position: Vector2, variant: int)

var target: Node2D
var variant := 0
var damage := 8.0
var speed := 190.0
var lifetime := 0.0
var max_lifetime := 3.2
var velocity := Vector2.ZERO
var _elapsed := 0.0

const TRAIL_COLORS := [Color("#f0b64b"), Color("#b85dff"), Color("#55d9ff")]
const CORE_COLORS := [Color("#fff1bd"), Color("#f3c8ff"), Color("#d9fbff")]

func setup(origin: Vector2, projectile_target: Node2D, projectile_variant: int, projectile_damage: float) -> void:
	global_position = origin
	target = projectile_target
	variant = clampi(projectile_variant, 0, TRAIL_COLORS.size() - 1)
	damage = projectile_damage
	speed = 206.0 + float(variant) * 22.0
	z_index = 16
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	lifetime += delta
	if not is_instance_valid(target):
		queue_free()
		return
	var to_target := target.global_position - global_position
	var direction := to_target.normalized() if to_target.length_squared() > 0.001 else Vector2.RIGHT
	velocity = velocity.move_toward(direction * speed, 820.0 * delta)
	global_position += velocity * delta
	if to_target.length() <= 24.0:
		hit_target.emit(damage, global_position, variant)
		queue_free()
		return
	if lifetime >= max_lifetime:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var color: Color = TRAIL_COLORS[variant]
	var core: Color = CORE_COLORS[variant]
	var direction := velocity.normalized() if velocity.length_squared() > 0.01 else Vector2.RIGHT
	var tail := -direction * (22.0 + sin(_elapsed * 14.0) * 3.0)
	draw_line(tail, Vector2.ZERO, Color(color.r, color.g, color.b, 0.18), 12.0)
	draw_line(tail, Vector2.ZERO, Color(color.r, color.g, color.b, 0.74), 4.0)
	draw_circle(Vector2.ZERO, 12.0 + sin(_elapsed * 10.0) * 1.5, Color(color.r, color.g, color.b, 0.16))
	draw_circle(Vector2.ZERO, 6.5, color)
	draw_circle(Vector2.ZERO, 2.8, core)
	draw_arc(Vector2.ZERO, 10.0, _elapsed * 4.0, _elapsed * 4.0 + PI * 1.35, 16, Color(core.r, core.g, core.b, 0.78), 1.4)
