extends CharacterBody2D
class_name RoguelikePlayer

signal attack_started(origin: Vector2, direction: Vector2, damage: float, reach: float)
signal health_changed(current: float, maximum: float)
signal character_changed(display_name: String, archetype: String)
signal died

const FRAME_SIZE := 64
const SHEET_COLUMNS := 2
const SHEET_ROWS := 2

var character_id := "calico"
var display_name := "三花貓"
var archetype := "敏捷近戰"
var speed := 230.0
var max_health := 100.0
var health := 100.0
var attack_damage := 20.0
var attack_reach := 96.0

var _sprite: AnimatedSprite2D
var _attack_cooldown := 0.0
var _attack_time := 0.0
var _damage_invulnerability := 0.0
var _facing := Vector2.DOWN
var _configured := false

func configure(character_data: Dictionary) -> void:
	character_id = String(character_data.get("id", "calico"))
	display_name = String(character_data.get("display_name", character_id))
	archetype = String(character_data.get("archetype", "冒險者"))
	speed = float(character_data.get("speed", 230.0))
	max_health = float(character_data.get("max_health", 100.0))
	attack_damage = float(character_data.get("attack_damage", 20.0))
	attack_reach = float(character_data.get("attack_reach", 96.0))
	health = max_health
	_build_animations()
	_configured = true
	character_changed.emit(display_name, archetype)
	health_changed.emit(health, max_health)
	queue_redraw()

func _ready() -> void:
	z_index = 10
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	collision.shape = circle
	add_child(collision)
	queue_redraw()

func _build_animations() -> void:
	if is_instance_valid(_sprite):
		_sprite.queue_free()

	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(2.0, 2.0)
	_sprite.centered = true
	add_child(_sprite)

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")
	var animation_rates := {"idle": 6.0, "walk": 10.0, "attack": 12.0}
	for animation_name in animation_rates:
		sprite_frames.add_animation(animation_name)
		sprite_frames.set_animation_speed(animation_name, animation_rates[animation_name])
		sprite_frames.set_animation_loop(animation_name, animation_name != "attack")
		var path := "res://assets/characters/%s/%s.png" % [character_id, animation_name]
		var sheet := load(path) as Texture2D
		if sheet == null:
			push_error("Missing character sheet: %s" % path)
			continue
		for row in range(SHEET_ROWS):
			for column in range(SHEET_COLUMNS):
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
				sprite_frames.add_frame(animation_name, frame)
	_sprite.sprite_frames = sprite_frames
	_sprite.animation = &"idle"
	_sprite.play()

func _physics_process(delta: float) -> void:
	if not _configured:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_attack_time = maxf(0.0, _attack_time - delta)
	_damage_invulnerability = maxf(0.0, _damage_invulnerability - delta)
	if _damage_invulnerability <= 0.0 and is_instance_valid(_sprite):
		_sprite.modulate = Color.WHITE

	var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_direction.length_squared() > 0.0:
		_facing = input_direction.normalized()
	velocity = input_direction * speed
	move_and_slide()

	var viewport_size := get_viewport_rect().size
	global_position.x = clampf(global_position.x, 54.0, viewport_size.x - 54.0)
	global_position.y = clampf(global_position.y, 112.0, viewport_size.y - 58.0)

	if Input.is_action_just_pressed("attack"):
		perform_attack()

	if _attack_time <= 0.0:
		_set_animation(&"walk" if input_direction.length_squared() > 0.0 else &"idle")

func perform_attack() -> void:
	if _attack_cooldown > 0.0 or _attack_time > 0.0:
		return
	_attack_cooldown = 0.55
	_attack_time = 0.44
	_set_animation(&"attack")
	attack_started.emit(global_position + _facing * 18.0, _facing, attack_damage, attack_reach)

func take_damage(amount: float) -> void:
	if _damage_invulnerability > 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	_damage_invulnerability = 0.35
	if is_instance_valid(_sprite):
		_sprite.modulate = Color("#ff9eae")
	health_changed.emit(health, max_health)
	if health <= 0.0:
		died.emit()

func restore_full_health() -> void:
	health = max_health
	health_changed.emit(health, max_health)

func _set_animation(animation_name: StringName) -> void:
	if not is_instance_valid(_sprite):
		return
	if _sprite.animation != animation_name:
		_sprite.play(animation_name)
	elif not _sprite.is_playing():
		_sprite.play()

func _draw() -> void:
	# Elliptical shadow under the 2x-scaled character.
	draw_set_transform(Vector2(0.0, 34.0), 0.0, Vector2(1.65, 0.48))
	draw_circle(Vector2.ZERO, 25.0, Color(0.0, 0.0, 0.0, 0.36))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
