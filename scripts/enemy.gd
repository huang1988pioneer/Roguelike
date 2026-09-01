extends Node2D
class_name RoguelikeEnemy

signal defeated(enemy: RoguelikeEnemy)
signal attack_requested(origin: Vector2, direction: Vector2, damage: float, variant: int)

var target: Node2D
var movement_bounds := Rect2(294.0, 54.0, 900.0, 612.0)
var variant := 0
var max_health := 36.0
var health := 36.0
var move_speed := 62.0
var radius := 18.0
var velocity := Vector2.ZERO
var hit_flash := 0.0
var hit_cooldown := 0.0
var attack_timer := 0.0
var elapsed := 0.0
var orbit_phase := 0.0
var is_boss := false
var _art_sprite: Sprite2D
var _art_base_scale := Vector2.ONE
var _art_base_y := -22.0
var _redraw_clock := 0.0
var _last_health := -1.0

const BODY_COLORS := [Color("#3b3834"), Color("#24352b"), Color("#282039")]
const ACCENT_COLORS := [Color("#e3b769"), Color("#8dcc72"), Color("#b564ff")]
const ENEMY_TEXTURE_PATHS := [
	"res://assets/runtime/enemies/shadow-archer-clean.png",
	"res://assets/runtime/enemies/shadow-rogue-clean.png",
	"res://assets/runtime/enemies/shadow-brute-clean.png"
]
const BOSS_TEXTURE_PATH := "res://assets/runtime/enemies/shadow-boss-king-v1.png"

func setup(enemy_variant: int, enemy_target: Node2D, bounds := Rect2(294.0, 54.0, 900.0, 612.0), boss := false) -> void:
	variant = enemy_variant % BODY_COLORS.size()
	is_boss = boss
	orbit_phase = float(enemy_variant) * 1.618
	target = enemy_target
	movement_bounds = bounds
	max_health = 380.0 if is_boss else 38.0 + variant * 16.0
	health = max_health
	move_speed = 44.0 if is_boss else 52.0 + variant * 12.0
	radius = 34.0 if is_boss else 20.0 + variant * 2.0
	attack_timer = 1.0 + fmod(absf(orbit_phase), 1.7)
	z_index = 8 if is_boss else 7
	add_to_group("roguelike_enemies")
	_build_art_sprite()
	queue_redraw()

func _build_art_sprite() -> void:
	var texture_path: String = BOSS_TEXTURE_PATH if is_boss else String(ENEMY_TEXTURE_PATHS[variant])
	var texture := load(texture_path) as Texture2D
	if texture == null:
		return
	_art_base_y = -42.0 if is_boss else -22.0
	_art_sprite = Sprite2D.new()
	_art_sprite.name = "HighDetailEnemy"
	_art_sprite.texture = texture
	_art_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art_sprite.position = Vector2(0.0, _art_base_y)
	var target_height := 216.0 if is_boss else (128.0 if variant < 2 else 142.0)
	var uniform_scale := target_height / float(texture.get_height())
	_art_base_scale = Vector2(uniform_scale, uniform_scale)
	_art_sprite.scale = _art_base_scale
	add_child(_art_sprite)

func _process(delta: float) -> void:
	elapsed += delta
	hit_flash = maxf(0.0, hit_flash - delta)
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	if is_instance_valid(target):
		var to_target := target.global_position - global_position
		var distance_to_target := to_target.length()
		var toward := to_target.normalized() if distance_to_target > 0.01 else Vector2.RIGHT
		var orbit_sign := -1.0 if sin(orbit_phase) < 0.0 else 1.0
		var tangent := toward.orthogonal() * orbit_sign
		var lunging := sin(elapsed * 1.7 + orbit_phase) > 0.88
		var desired_distance := 48.0 if lunging else 174.0 + float(variant) * 21.0
		var desired_velocity := tangent * move_speed * (0.24 if lunging else 0.58)
		if distance_to_target > desired_distance + 12.0:
			desired_velocity += toward * move_speed
		elif distance_to_target < desired_distance - 12.0:
			desired_velocity -= toward * move_speed * 0.78
		velocity = velocity.move_toward(desired_velocity, 360.0 * delta)
		if attack_timer <= 0.0:
			var attack_range := 520.0 if is_boss else 430.0 + float(variant) * 32.0
			if distance_to_target <= attack_range:
				var attack_interval := 1.55 if is_boss else 2.25 + float(variant) * 0.55
				attack_timer = attack_interval
				var attack_damage := 13.0 if is_boss else 7.0 + float(variant) * 2.5
				attack_requested.emit(global_position + toward * 28.0, toward, attack_damage, variant)
	var separation := Vector2.ZERO
	var siblings := get_parent().get_children() if get_parent() != null else []
	for other in siblings:
		if other == self or not is_instance_valid(other) or not (other is RoguelikeEnemy):
			continue
		var away: Vector2 = global_position - other.global_position
		var away_length := away.length()
		var minimum_distance := radius + float(other.radius) + 10.0
		if away.length_squared() > 0.01 and away_length < minimum_distance:
			separation += away / away_length * (minimum_distance - away_length) / minimum_distance
	velocity += separation * 245.0
	global_position += velocity * delta
	global_position.x = clampf(global_position.x, movement_bounds.position.x + 36.0, movement_bounds.end.x - 36.0)
	global_position.y = clampf(global_position.y, movement_bounds.position.y + 40.0, movement_bounds.end.y - 34.0)
	if is_instance_valid(_art_sprite):
		_art_sprite.position.y = _art_base_y + sin(elapsed * 5.0 + float(variant)) * 1.8
		if absf(velocity.x) > 2.0:
			_art_sprite.flip_h = velocity.x > 0.0
		_art_sprite.modulate = Color.WHITE if hit_flash <= 0.0 else Color("#fff0dd")
	_redraw_clock += delta
	if hit_flash > 0.0 or health != _last_health or _redraw_clock >= 0.08:
		_last_health = health
		_redraw_clock = 0.0
		queue_redraw()

func hit(amount: float, direction: Vector2) -> bool:
	if hit_cooldown > 0.0:
		return false
	hit_cooldown = 0.08 if not is_boss else 0.045
	health -= amount
	hit_flash = 0.12
	if direction.length_squared() > 0.0:
		velocity = direction.normalized() * 230.0
	if health <= 0.0:
		defeated.emit(self)
		queue_free()
	return true

func _draw() -> void:
	var bob := sin(elapsed * 4.0 + float(variant)) * 1.5
	var body_color: Color = Color("#ffffff") if hit_flash > 0.0 else BODY_COLORS[variant]
	var accent_color: Color = Color("#ffffff") if hit_flash > 0.0 else ACCENT_COLORS[variant]
	draw_set_transform(Vector2(0.0, 17.0), 0.0, Vector2(1.45, 0.48))
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, 0.46))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if not is_instance_valid(_art_sprite):
		match variant:
			0:
				_draw_bone_warden(body_color, accent_color, bob)
			1:
				_draw_hooded_thief(body_color, accent_color, bob)
			_:
				_draw_crystal_hound(body_color, accent_color, bob)
	_draw_health_bar(accent_color)

func _draw_bone_warden(body_color: Color, accent_color: Color, bob: float) -> void:
	var center := Vector2(0.0, bob)
	draw_circle(center + Vector2(0.0, 4.0), radius, body_color)
	_draw_cat_head(center + Vector2(0.0, -11.0), body_color, accent_color)
	# Bone mask and shoulder armor.
	draw_arc(center + Vector2(0.0, -12.0), 16.0, PI * 1.08, PI * 1.92, 18, Color("#b8aa8d"), 5.0)
	draw_line(center + Vector2(-19.0, 1.0), center + Vector2(-30.0, 13.0), Color("#a6977a"), 6.0)
	draw_line(center + Vector2(19.0, 1.0), center + Vector2(30.0, 13.0), Color("#a6977a"), 6.0)
	# Curved saber.
	draw_line(center + Vector2(15.0, 10.0), center + Vector2(37.0, -12.0), Color("#d9d5c8"), 5.0)
	draw_arc(center + Vector2(34.0, -8.0), 13.0, -0.8, 1.3, 16, Color("#f4e9c9"), 3.0)

func _draw_hooded_thief(body_color: Color, accent_color: Color, bob: float) -> void:
	var center := Vector2(0.0, bob)
	var cloak := PackedVector2Array([
		center + Vector2(0.0, -32.0),
		center + Vector2(25.0, -5.0),
		center + Vector2(20.0, 25.0),
		center + Vector2(-20.0, 25.0),
		center + Vector2(-25.0, -5.0)
	])
	draw_colored_polygon(cloak, Color("#1a211b") if hit_flash <= 0.0 else body_color)
	draw_polyline(PackedVector2Array([cloak[0], cloak[1], cloak[2], cloak[3], cloak[4], cloak[0]]), accent_color.darkened(0.45), 3.0)
	_draw_cat_head(center + Vector2(0.0, -8.0), body_color, accent_color)
	draw_arc(center + Vector2(0.0, -10.0), 22.0, PI, TAU, 24, Color("#344b38"), 7.0)
	# Twin hooked blades.
	for direction in [-1.0, 1.0]:
		draw_line(center + Vector2(direction * 13.0, 8.0), center + Vector2(direction * 35.0, 20.0), Color("#aeb8aa"), 4.0)
		draw_arc(center + Vector2(direction * 32.0, 15.0), 9.0, -1.0 if direction > 0.0 else 2.1, 1.2 if direction > 0.0 else 4.2, 12, Color("#d7e0d5"), 3.0)

func _draw_crystal_hound(body_color: Color, accent_color: Color, bob: float) -> void:
	var center := Vector2(0.0, bob + 2.0)
	draw_circle(center + Vector2(0.0, 5.0), radius + 2.0, body_color)
	_draw_cat_head(center + Vector2(0.0, -10.0), body_color, accent_color)
	# Violet crystal spines.
	for spine_index in range(5):
		var x := -20.0 + spine_index * 10.0
		var height := 20.0 + float((spine_index * 7) % 13)
		var base := center + Vector2(x, -12.0)
		var shard := PackedVector2Array([
			base + Vector2(-5.0, 2.0),
			base + Vector2(1.0, -height),
			base + Vector2(6.0, 2.0)
		])
		draw_colored_polygon(shard, Color(accent_color.r, accent_color.g, accent_color.b, 0.78))
		draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2]]), accent_color.lightened(0.25), 1.3)
	draw_arc(center + Vector2(0.0, 6.0), radius + 6.0, 0.2, PI - 0.2, 22, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), 3.0)

func _draw_cat_head(center: Vector2, body_color: Color, accent_color: Color) -> void:
	draw_circle(center, 15.0, body_color.lightened(0.05))
	var left_ear := PackedVector2Array([center + Vector2(-13.0, -8.0), center + Vector2(-10.0, -24.0), center + Vector2(-2.0, -13.0)])
	var right_ear := PackedVector2Array([center + Vector2(13.0, -8.0), center + Vector2(10.0, -24.0), center + Vector2(2.0, -13.0)])
	draw_colored_polygon(left_ear, body_color)
	draw_colored_polygon(right_ear, body_color)
	draw_circle(center + Vector2(-5.0, -2.0), 3.0, accent_color)
	draw_circle(center + Vector2(5.0, -2.0), 3.0, accent_color)
	draw_circle(center + Vector2(-5.0, -2.0), 1.2, Color("#120d0d"))
	draw_circle(center + Vector2(5.0, -2.0), 1.2, Color("#120d0d"))
	draw_line(center + Vector2(-3.0, 6.0), center + Vector2(0.0, 8.0), accent_color, 1.5)
	draw_line(center + Vector2(0.0, 8.0), center + Vector2(3.0, 6.0), accent_color, 1.5)

func _draw_health_bar(accent_color: Color) -> void:
	var bar_width := radius * 2.4
	var bar_y := -116.0 if is_boss and is_instance_valid(_art_sprite) else (-69.0 if is_instance_valid(_art_sprite) else -radius - 34.0)
	var bar_rect := Rect2(Vector2(-bar_width * 0.5, bar_y), Vector2(bar_width, 6.0))
	draw_rect(bar_rect, Color("#130d0e"), true)
	draw_rect(Rect2(bar_rect.position, Vector2(bar_width * clampf(health / max_health, 0.0, 1.0), bar_rect.size.y)), accent_color, true)
	draw_rect(bar_rect, Color("#704037"), false, 1.0)
