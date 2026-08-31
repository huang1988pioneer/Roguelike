extends CharacterBody2D
class_name RoguelikePlayer

signal attack_started(origin: Vector2, direction: Vector2, damage: float, reach: float)
signal health_changed(current: float, maximum: float)
signal character_changed(display_name: String, archetype: String)
signal died

const FRAME_SIZE := 64
const SHEET_COLUMNS := 2
const SHEET_ROWS := 2
const HERO_TEXTURE_PATHS := {
	"white": "res://assets/runtime/characters/white-hero.png",
	"calico": "res://assets/runtime/characters/calico-hero.png",
	"maid": "res://assets/runtime/characters/maid-hero.png"
}
const ACTION_SHEET_PATHS := {
	"white": "res://assets/runtime/characters/white-action-sheet-v1.png",
	"calico": "res://assets/runtime/characters/calico-action-sheet-v1.png",
	"maid": "res://assets/runtime/characters/maid-action-sheet-v1.png"
}
const SPECIAL_SHEET_PATHS := {
	"white": "res://assets/runtime/characters/white-special-sheet-v1.png",
	"calico": "res://assets/runtime/characters/calico-special-sheet-v1.png",
	"maid": "res://assets/runtime/characters/maid-special-sheet-v1.png"
}

var character_id := "calico"
var display_name := "三花貓"
var archetype := "敏捷近戰"
var speed := 230.0
var max_health := 100.0
var health := 100.0
var attack_damage := 20.0
var attack_reach := 96.0
var movement_bounds := Rect2(294.0, 54.0, 900.0, 612.0)

var _sprite: AnimatedSprite2D
var _hero_sprite: Sprite2D
var _world_tag: Control
var _world_health_bar: ProgressBar
var _world_name_label: Label
var _hero_base_scale := Vector2.ONE
var _hero_base_y := -18.0
var _action_base_scale := Vector2.ONE
var _action_base_y := -58.0
var _uses_generated_action_sheet := false
var _uses_generated_special_sheet := false
var _attack_cooldown := 0.0
var _attack_time := 0.0
var _dash_cooldown := 0.0
var _dash_time := 0.0
var _dash_direction := Vector2.DOWN
var _action_lock_time := 0.0
var _damage_invulnerability := 0.0
var _facing := Vector2.DOWN
var _configured := false
var _elapsed := 0.0
var input_enabled := true
var _virtual_move := Vector2.ZERO

func set_movement_bounds(bounds: Rect2) -> void:
	movement_bounds = bounds

func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO
		_virtual_move = Vector2.ZERO
		_dash_time = 0.0
		if _attack_time <= 0.0 and _action_lock_time <= 0.0:
			_set_animation(&"idle")

func set_virtual_move(move_direction: Vector2) -> void:
	"""Accept a normalized direction from touch controls without replacing keyboard input."""
	_virtual_move = move_direction.normalized() if move_direction.length_squared() > 0.001 else Vector2.ZERO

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
	_update_world_tag()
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
	_build_world_tag()
	queue_redraw()

func _build_world_tag() -> void:
	_world_tag = Control.new()
	_world_tag.name = "WorldPlayerTag"
	_world_tag.position = Vector2(-75.0, -120.0)
	_world_tag.size = Vector2(150.0, 34.0)
	_world_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_tag.z_index = 30
	add_child(_world_tag)

	_world_name_label = Label.new()
	_world_name_label.position = Vector2.ZERO
	_world_name_label.size = Vector2(150.0, 21.0)
	_world_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_name_label.add_theme_font_size_override("font_size", 14)
	_world_name_label.add_theme_color_override("font_color", Color("#6fe6ff"))
	_world_name_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_world_name_label.add_theme_constant_override("outline_size", 3)
	_world_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_tag.add_child(_world_name_label)

	_world_health_bar = ProgressBar.new()
	_world_health_bar.position = Vector2(37.0, 24.0)
	_world_health_bar.size = Vector2(76.0, 6.0)
	_world_health_bar.show_percentage = false
	_world_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#160b0c")
	background.border_color = Color("#6d4930")
	background.set_border_width_all(1)
	background.set_corner_radius_all(3)
	_world_health_bar.add_theme_stylebox_override("background", background)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#62c84e")
	fill.border_color = Color("#a8ed70")
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(3)
	_world_health_bar.add_theme_stylebox_override("fill", fill)
	_world_tag.add_child(_world_health_bar)
	_update_world_tag()

func _update_world_tag() -> void:
	if not is_instance_valid(_world_tag):
		return
	_world_tag.position.y = -136.0 if character_id == "maid" else -120.0
	_world_name_label.text = "1P  %s" % display_name
	_world_health_bar.max_value = max_health
	_world_health_bar.value = health

func _build_animations() -> void:
	if is_instance_valid(_sprite):
		_sprite.free()
	if is_instance_valid(_hero_sprite):
		_hero_sprite.free()

	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(1.8, 1.8)
	_sprite.centered = true
	add_child(_sprite)

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")
	var animation_rates: Dictionary = {"idle": 6.0, "walk": 10.0, "attack": 12.0, "skill": 10.0, "hurt": 8.0, "dash": 12.0, "death": 5.0, "victory": 6.0}
	var action_rows: Dictionary = {"idle": 0, "walk": 1, "attack": 2, "skill": 2, "hurt": 3}
	var special_rows: Dictionary = {"dash": 0, "skill": 1, "death": 2, "victory": 3}
	var action_sheet_path := String(ACTION_SHEET_PATHS.get(character_id, ""))
	var action_sheet := load(action_sheet_path) as Texture2D if action_sheet_path != "" else null
	_uses_generated_action_sheet = action_sheet != null and action_sheet.get_width() >= 4 and action_sheet.get_height() >= 4
	var special_sheet_path := String(SPECIAL_SHEET_PATHS.get(character_id, ""))
	var special_sheet := load(special_sheet_path) as Texture2D if special_sheet_path != "" else null
	_uses_generated_special_sheet = special_sheet != null and special_sheet.get_width() >= 4 and special_sheet.get_height() >= 4
	var scale_sheet = action_sheet if _uses_generated_action_sheet else special_sheet
	if scale_sheet != null:
		var frame_height := float(scale_sheet.get_height()) / 4.0
		var target_height := 224.0
		match character_id:
			"white":
				target_height = 218.0
			"maid":
				target_height = 242.0
		_action_base_scale = Vector2(target_height / frame_height, target_height / frame_height)
		_sprite.scale = _action_base_scale
		_sprite.position = Vector2(0.0, _action_base_y)
	for animation_name in animation_rates:
		sprite_frames.add_animation(animation_name)
		sprite_frames.set_animation_speed(animation_name, animation_rates[animation_name])
		sprite_frames.set_animation_loop(animation_name, animation_name == "idle" or animation_name == "walk")
		var animation_key := String(animation_name)
		if _uses_generated_special_sheet and special_rows.has(animation_key):
			var frame_width := float(special_sheet.get_width()) / 4.0
			var frame_height := float(special_sheet.get_height()) / 4.0
			var row_index := int(special_rows.get(animation_key, 0))
			for column in range(4):
				var frame := AtlasTexture.new()
				frame.atlas = special_sheet
				frame.region = Rect2(float(column) * frame_width, float(row_index) * frame_height, frame_width, frame_height)
				sprite_frames.add_frame(animation_name, frame)
		elif _uses_generated_action_sheet:
			var frame_width := float(action_sheet.get_width()) / 4.0
			var frame_height := float(action_sheet.get_height()) / 4.0
			var row_index := int(action_rows.get(animation_key, 0))
			for column in range(4):
				var frame := AtlasTexture.new()
				frame.atlas = action_sheet
				frame.region = Rect2(float(column) * frame_width, float(row_index) * frame_height, frame_width, frame_height)
				sprite_frames.add_frame(animation_name, frame)
		else:
			var legacy_animation_name := String(animation_name)
			if legacy_animation_name == "skill":
				legacy_animation_name = "attack"
			elif legacy_animation_name == "hurt":
				legacy_animation_name = "idle"
			elif legacy_animation_name == "dash" or legacy_animation_name == "death" or legacy_animation_name == "victory":
				legacy_animation_name = "idle"
			var path := "res://assets/characters/%s/%s.png" % [character_id, legacy_animation_name]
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
	_build_high_detail_sprite()

func _build_high_detail_sprite() -> void:
	var path := String(HERO_TEXTURE_PATHS.get(character_id, HERO_TEXTURE_PATHS["calico"]))
	var hero_texture := load(path) as Texture2D
	if hero_texture == null:
		push_error("Missing high-detail character texture: %s" % path)
		_sprite.visible = _uses_generated_action_sheet or _uses_generated_special_sheet
		return
	var target_height := 224.0
	_hero_base_y = -25.0
	match character_id:
		"white":
			target_height = 218.0
			_hero_base_y = -22.0
		"maid":
			target_height = 242.0
			_hero_base_y = -34.0
	_hero_sprite = Sprite2D.new()
	_hero_sprite.name = "HighDetailCharacter"
	_hero_sprite.texture = hero_texture
	_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hero_sprite.position = Vector2(0.0, _hero_base_y)
	var uniform_scale := target_height / float(hero_texture.get_height())
	_hero_base_scale = Vector2(uniform_scale, uniform_scale)
	_hero_sprite.scale = _hero_base_scale
	add_child(_hero_sprite)
	# Generated 4x4 sheets are the primary animated layer.  The individually
	# generated production cutout remains underneath as a safe fallback when an
	# action sheet is absent or cannot be imported.
	_sprite.visible = _uses_generated_action_sheet or _uses_generated_special_sheet
	_hero_sprite.visible = not (_uses_generated_action_sheet or _uses_generated_special_sheet)

func _physics_process(delta: float) -> void:
	if not _configured:
		return
	_elapsed += delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_attack_time = maxf(0.0, _attack_time - delta)
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_dash_time = maxf(0.0, _dash_time - delta)
	_action_lock_time = maxf(0.0, _action_lock_time - delta)
	_damage_invulnerability = maxf(0.0, _damage_invulnerability - delta)
	if _damage_invulnerability <= 0.0:
		if is_instance_valid(_sprite):
			_sprite.modulate = Color.WHITE
		if is_instance_valid(_hero_sprite):
			_hero_sprite.modulate = Color.WHITE

	var input_direction := Vector2.ZERO
	if input_enabled:
		input_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if input_direction.length_squared() <= 0.001:
			input_direction = _virtual_move
	if input_direction.length_squared() > 0.0:
		_facing = input_direction.normalized()
	if input_enabled and Input.is_action_just_pressed("dash"):
		perform_dash(input_direction)
	if _dash_time > 0.0:
		velocity = _dash_direction * 720.0
	else:
		velocity = input_direction * speed
	move_and_slide()

	global_position.x = clampf(global_position.x, movement_bounds.position.x + 44.0, movement_bounds.end.x - 44.0)
	global_position.y = clampf(global_position.y, movement_bounds.position.y + 48.0, movement_bounds.end.y - 42.0)

	if input_enabled and Input.is_action_just_pressed("attack"):
		perform_attack()

	var terminal_animation_active := not input_enabled and is_instance_valid(_sprite) and (_sprite.animation == &"death" or _sprite.animation == &"victory")
	if _attack_time <= 0.0 and _action_lock_time <= 0.0 and not terminal_animation_active:
		_set_animation(&"walk" if input_direction.length_squared() > 0.0 else &"idle")
	_update_high_detail_pose(input_direction)
	queue_redraw()

func _update_high_detail_pose(input_direction: Vector2) -> void:
	var moving := input_direction.length_squared() > 0.0
	if (_uses_generated_action_sheet or _uses_generated_special_sheet) and is_instance_valid(_sprite):
		var bob_amplitude := 2.3 if moving else 1.1
		var bob_speed := 10.0 if moving else 3.8
		_sprite.position.y = _action_base_y + sin(_elapsed * bob_speed) * bob_amplitude
		if absf(_facing.x) > 0.08:
			var authored_facing_right := character_id != "white"
			_sprite.flip_h = (_facing.x < 0.0) if authored_facing_right else (_facing.x > 0.0)
		if _dash_time > 0.0:
			_sprite.rotation = lerpf(_sprite.rotation, _dash_direction.angle() + PI * 0.5, 0.35)
			_sprite.scale = _action_base_scale * Vector2(1.14, 0.88)
		elif _attack_time > 0.0:
			var attack_progress := 1.0 - _attack_time / 0.44
			var direction_sign := -1.0 if _facing.x < 0.0 else 1.0
			_sprite.rotation = sin(attack_progress * PI) * 0.08 * direction_sign
			_sprite.scale = _action_base_scale * Vector2(1.06, 0.96)
		else:
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, 0.22)
			_sprite.scale = _sprite.scale.lerp(_action_base_scale, 0.22)
		return
	if not is_instance_valid(_hero_sprite):
		return
	var bob_amplitude := 2.3 if moving else 1.1
	var bob_speed := 10.0 if moving else 3.8
	_hero_sprite.position.y = _hero_base_y + sin(_elapsed * bob_speed) * bob_amplitude
	if absf(_facing.x) > 0.08:
		# White faces left; calico and maid face right in their production renders.
		var authored_facing_right := character_id != "white"
		_hero_sprite.flip_h = (_facing.x < 0.0) if authored_facing_right else (_facing.x > 0.0)
	if _dash_time > 0.0:
		_hero_sprite.rotation = lerpf(_hero_sprite.rotation, _dash_direction.angle() + PI * 0.5, 0.35)
		_hero_sprite.scale = _hero_base_scale * Vector2(1.16, 0.86)
	elif _attack_time > 0.0:
		var attack_progress := 1.0 - _attack_time / 0.44
		var direction_sign := -1.0 if _facing.x < 0.0 else 1.0
		_hero_sprite.rotation = sin(attack_progress * PI) * 0.12 * direction_sign
		_hero_sprite.scale = _hero_base_scale * Vector2(1.08, 0.94)
	else:
		_hero_sprite.rotation = lerpf(_hero_sprite.rotation, 0.0, 0.22)
		_hero_sprite.scale = _hero_sprite.scale.lerp(_hero_base_scale, 0.22)

func perform_attack() -> void:
	if _attack_cooldown > 0.0 or _attack_time > 0.0 or _dash_time > 0.0:
		return
	_attack_cooldown = 0.55
	_attack_time = 0.44
	_action_lock_time = _attack_time
	_set_animation(&"attack")
	attack_started.emit(global_position + _facing * 18.0, _facing, attack_damage, attack_reach)

func perform_dash(input_direction: Vector2 = Vector2.ZERO) -> void:
	if not input_enabled or _dash_cooldown > 0.0 or _dash_time > 0.0 or _attack_time > 0.0:
		return
	var direction := input_direction.normalized() if input_direction.length_squared() > 0.001 else _facing.normalized()
	if direction.length_squared() <= 0.001:
		direction = Vector2.DOWN
	_facing = direction
	_dash_direction = direction
	_dash_cooldown = 1.1
	_dash_time = 0.22
	_action_lock_time = maxf(_action_lock_time, 0.36)
	_set_animation(&"dash")

func play_action(animation_name: StringName, duration: float = 0.62) -> void:
	if not is_instance_valid(_sprite) or not _sprite.sprite_frames.has_animation(animation_name):
		return
	_action_lock_time = maxf(_action_lock_time, duration)
	_set_animation(animation_name)

func take_damage(amount: float) -> void:
	if _damage_invulnerability > 0.0 or _dash_time > 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	_update_world_tag()
	_damage_invulnerability = 0.35
	if health <= 0.0:
		_action_lock_time = maxf(_action_lock_time, 1.2)
		_set_animation(&"death")
	else:
		_action_lock_time = maxf(_action_lock_time, _damage_invulnerability)
		_set_animation(&"hurt")
	if is_instance_valid(_sprite):
		_sprite.modulate = Color("#ff9eae")
	if is_instance_valid(_hero_sprite):
		_hero_sprite.modulate = Color("#ff9eae")
	health_changed.emit(health, max_health)
	if health <= 0.0:
		died.emit()

func restore_full_health() -> void:
	health = max_health
	_dash_cooldown = 0.0
	_dash_time = 0.0
	_update_world_tag()
	health_changed.emit(health, max_health)

func restore_health(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	health = minf(max_health, health + amount)
	_update_world_tag()
	health_changed.emit(health, max_health)

func _set_animation(animation_name: StringName) -> void:
	if not is_instance_valid(_sprite):
		return
	if not _sprite.sprite_frames.has_animation(animation_name):
		return
	if _sprite.animation != animation_name:
		_sprite.play(animation_name)
	elif not _sprite.is_playing():
		_sprite.play()

func _draw() -> void:
	var accent := Color("#a24cff")
	if character_id == "white":
		accent = Color("#f0b64b")
	elif character_id == "maid":
		accent = Color("#55d9ff")
	var pulse := 1.0 + sin(_elapsed * 4.0) * 0.05
	draw_circle(Vector2(0.0, 27.0), 34.0 * pulse, Color(accent.r, accent.g, accent.b, 0.08))
	draw_arc(Vector2(0.0, 27.0), 29.0 * pulse, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.50), 2.0)
	# Elliptical shadow under the character.
	draw_set_transform(Vector2(0.0, 34.0), 0.0, Vector2(1.65, 0.48))
	draw_circle(Vector2.ZERO, 25.0, Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
