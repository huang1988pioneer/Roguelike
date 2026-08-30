extends Node2D
class_name RoguelikeEnemy

signal defeated(enemy: RoguelikeEnemy)

var target: Node2D
var variant := 0
var max_health := 36.0
var health := 36.0
var move_speed := 62.0
var radius := 18.0
var velocity := Vector2.ZERO
var hit_flash := 0.0
var hit_cooldown := 0.0

const BODY_COLORS := [Color("#a64e83"), Color("#4d8f9b"), Color("#a57945")]
const ACCENT_COLORS := [Color("#f58db4"), Color("#78e6dc"), Color("#ffd27e")]

func setup(enemy_variant: int, enemy_target: Node2D) -> void:
	variant = enemy_variant % BODY_COLORS.size()
	target = enemy_target
	max_health = 30.0 + variant * 12.0
	health = max_health
	move_speed = 54.0 + variant * 11.0
	radius = 16.0 + variant * 2.0
	z_index = 4
	queue_redraw()

func _process(delta: float) -> void:
	hit_flash = maxf(0.0, hit_flash - delta)
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	if is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length() > radius + 28.0:
			velocity = velocity.move_toward(to_target.normalized() * move_speed, 420.0 * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	global_position += velocity * delta
	var bounds := get_viewport_rect().size
	global_position.x = clampf(global_position.x, 42.0, bounds.x - 42.0)
	global_position.y = clampf(global_position.y, 96.0, bounds.y - 42.0)
	queue_redraw()

func hit(amount: float, direction: Vector2) -> void:
	if hit_cooldown > 0.0:
		return
	hit_cooldown = 0.08
	health -= amount
	hit_flash = 0.12
	if direction.length_squared() > 0.0:
		velocity = direction.normalized() * 230.0
	if health <= 0.0:
		defeated.emit(self)
		queue_free()

func _draw() -> void:
	var body_color: Color = BODY_COLORS[variant]
	var accent_color: Color = ACCENT_COLORS[variant]
	if hit_flash > 0.0:
		body_color = Color("#ffffff")
	# Soft ground shadow, deliberately simple so it remains readable above the
	# procedural placeholder floor.
	draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.35, 0.48))
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, 0.34))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Slime-like enemy silhouette.
	draw_circle(Vector2(0.0, -2.0), radius, body_color)
	draw_arc(Vector2(0.0, -2.0), radius, 0.0, TAU, 24, Color("#211a37"), 3.0)
	draw_circle(Vector2(-radius * 0.34, -radius * 0.12), 3.2, Color("#fff4dc"))
	draw_circle(Vector2(radius * 0.34, -radius * 0.12), 3.2, Color("#fff4dc"))
	draw_circle(Vector2(-radius * 0.34, -radius * 0.12), 1.5, Color("#211a37"))
	draw_circle(Vector2(radius * 0.34, -radius * 0.12), 1.5, Color("#211a37"))
	draw_line(Vector2(-radius * 0.35, radius * 0.36), Vector2(0.0, radius * 0.5), accent_color, 2.0)
	draw_line(Vector2(0.0, radius * 0.5), Vector2(radius * 0.35, radius * 0.36), accent_color, 2.0)

	# Health pip bar.
	var bar_width := radius * 2.2
	draw_rect(Rect2(Vector2(-bar_width * 0.5, -radius - 12.0), Vector2(bar_width, 4.0)), Color("#241a35"), true)
	draw_rect(Rect2(Vector2(-bar_width * 0.5, -radius - 12.0), Vector2(bar_width * clampf(health / max_health, 0.0, 1.0), 4.0)), accent_color, true)
