extends Node2D

const Arena = preload("res://scripts/arena.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const ConceptGallery = preload("res://scripts/concept_gallery.gd")
const Minimap = preload("res://scripts/minimap.gd")
const CombatFX = preload("res://scripts/combat_fx.gd")
const FloatingNumber = preload("res://scripts/floating_number.gd")
const EnemyProjectile = preload("res://scripts/enemy_projectile.gd")
const HUD_FRAME: Texture2D = preload("res://assets/runtime/ui/hud-frame-v2-transparent.png")
const GENERATED_HUD_FRAME: Texture2D = preload("res://assets/runtime/ui/hud-frame-v3-generated.png")
const GENERATED_PANEL_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-panel-frame-portrait-v1-generated.png")
const GENERATED_UPGRADE_CARD_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-upgrade-card-frame-v1-generated.png")
const GENERATED_SKILL_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-skill-button-frame-v1-generated.png")
const EFFECT_BOARD: Texture2D = preload("res://assets/concepts/combat-effects-items-board-v1.png")
const PLAYER_ANCHOR: Texture2D = preload("res://assets/characters/reference/players-anchor-sheet.png")
const ITEM_ICON_PATHS := [
	"res://assets/runtime/icons/items/coins.png",
	"res://assets/runtime/icons/items/cyan-crystal.png",
	"res://assets/runtime/icons/items/violet-crystal.png",
	"res://assets/runtime/icons/items/leaves.png",
	"res://assets/runtime/icons/items/potion.png",
	"res://assets/runtime/icons/items/paw-token.png",
	"res://assets/runtime/icons/items/sword.png",
	"res://assets/runtime/icons/items/shield.png"
]
const SKILL_ICON_PATHS := [
	"res://assets/runtime/icons/skills/gold-claw.png",
	"res://assets/runtime/icons/skills/violet-vortex.png",
	"res://assets/runtime/icons/skills/ice-crystal.png"
]
const UPGRADE_ICON_PATHS := [
	"res://assets/runtime/upgrades/rapid-paw-tight.png",
	"res://assets/runtime/upgrades/nine-lives-tight.png",
	"res://assets/runtime/upgrades/cat-food-tight.png"
]
const HERO_TEXTURE_PATHS := {
	"white": "res://assets/runtime/characters/white-hero.png",
	"calico": "res://assets/runtime/characters/calico-hero.png",
	"maid": "res://assets/runtime/characters/maid-hero.png"
}
const PORTRAIT_PATHS := {
	"white": "res://assets/runtime/portraits/white-v2-generated.png",
	"calico": "res://assets/runtime/portraits/calico-v2-generated.png",
	"maid": "res://assets/runtime/portraits/maid-v2-generated.png"
}
const ACTION_SHEET_PATHS := {
	"white": "res://assets/runtime/characters/white-action-sheet-v1.png",
	"calico": "res://assets/runtime/characters/calico-action-sheet-v1.png",
	"maid": "res://assets/runtime/characters/maid-action-sheet-v1.png"
}
const WORLD_LOOT := [
	["res://assets/runtime/world/gold-loot.png", Vector2(965.0, 500.0), 78.0],
	["res://assets/runtime/world/violet-orb.png", Vector2(1080.0, 540.0), 92.0],
	["res://assets/runtime/world/blue-soul.png", Vector2(710.0, 585.0), 88.0],
	["res://assets/runtime/world/treasure-chest-v1.png", Vector2(860.0, 575.0), 126.0]
]
const WORLD_LOOT_KINDS := ["gold", "crystal", "soul", "chest"]
const MAX_WAVE := 5
const COMPANION_ATTACK_INTERVAL := 1.2
const SKILL_COOLDOWN := 5.0

var characters: Array[Dictionary] = [
	{
		"id": "white",
		"display_name": "喵白白",
		"archetype": "坦克／金色爪擊",
		"speed": 190.0,
		"max_health": 142.0,
		"attack_damage": 31.0,
		"attack_reach": 92.0,
		"resource": 120.0,
		"accent": Color("#f0b64b")
	},
	{
		"id": "calico",
		"display_name": "喵布布",
		"archetype": "敏捷／紫晶魔爪",
		"speed": 255.0,
		"max_health": 92.0,
		"attack_damage": 24.0,
		"attack_reach": 118.0,
		"resource": 140.0,
		"accent": Color("#a24cff")
	},
	{
		"id": "maid",
		"display_name": "藍髮女僕",
		"archetype": "遠程／冰晶術式",
		"speed": 220.0,
		"max_health": 108.0,
		"attack_damage": 19.0,
		"attack_reach": 168.0,
		"resource": 160.0,
		"accent": Color("#55d9ff")
	}
]

var arena: RoguelikeArena
var player: RoguelikePlayer
var enemy_container: Node2D
var effect_container: Node2D
var projectile_container: Node2D
var companion_anchor: Node2D
var companion_sprite: Sprite2D
var companion_action_sprite: AnimatedSprite2D
var companion_name_label: Label
var companion_health_bar: ProgressBar
var world_loot_sprites: Array[Sprite2D] = []
var concept_gallery: RoguelikeConceptGallery
var minimap: Control
var rng := RandomNumberGenerator.new()

var selected_index := 0
var wave := 1
var kills := 0
var coins := 356
var crystals := 128
var run_time := 0.0
var wave_timer := 0.0
var toast_timer := 0.0
var game_over := false
var run_won := false
var awaiting_upgrade := false
var paused_by_user := false
var upgrade_claimed := false
var companion_attack_timer := 0.8
var loot_collected := 0
var skill_cooldown := 0.0
var shield_points := 0.0
var inventory_charges: Array[int] = [3, 2, 2, 1, 2, 1, 1, 1]

var health_bar: ProgressBar
var health_text: Label
var character_text: Label
var wave_text: Label
var score_text: Label
var status_text: Label
var toast_text: Label
var mission_text: Label
var stat_summary: Label
var skill_cooldown_text: Label
var state_backdrop: ColorRect
var victory_emblem: TextureRect
var defeat_emblem: TextureRect
var party_cards: Array[Panel] = []
var party_health_bars: Array[ProgressBar] = []
var party_resource_bars: Array[ProgressBar] = []
var upgrade_buttons: Array[Button] = []
var skill_buttons: Array[Button] = []
var inventory_buttons: Array[Button] = []
var inventory_count_labels: Array[Label] = []
var touch_layer: CanvasLayer
var touch_gameplay_controls: Control
var touch_pause_button: Button
var touch_skill_button: Button
var touch_dash_button: Button
var virtual_move_state := {"up": false, "down": false, "left": false, "right": false}
var companion_action_character_id := ""
var companion_action_lock_time := 0.0

func _ready() -> void:
	_ensure_input_actions()
	rng.seed = 19880830

	arena = Arena.new()
	add_child(arena)
	_build_world_loot()

	enemy_container = Node2D.new()
	enemy_container.name = "Enemies"
	enemy_container.z_index = 7
	add_child(enemy_container)

	effect_container = Node2D.new()
	effect_container.name = "CombatEffects"
	effect_container.z_index = 18
	add_child(effect_container)

	projectile_container = Node2D.new()
	projectile_container.name = "EnemyProjectiles"
	projectile_container.z_index = 16
	add_child(projectile_container)

	player = Player.new()
	player.name = "Player"
	player.set_movement_bounds(arena.get_play_area())
	player.position = arena.get_play_area().get_center()
	player.configure(characters[selected_index])
	player.attack_started.connect(_on_player_attack)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	add_child(player)
	_build_companion()

	_build_hud()
	_build_concept_gallery()
	_spawn_wave(6)
	_set_upgrade_buttons_enabled(false)
	player.set_input_enabled(true)
	_set_default_status_text()
	_update_hud()
	_show_toast("地牢甦醒 — 擊退暗影守衛")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-frame="):
			_capture_runtime_frame.call_deferred(argument.trim_prefix("--capture-frame="))
			break

func _capture_runtime_frame(output_path: String) -> void:
	# A deterministic in-engine capture is more reliable than photographing a
	# window that may be covered by another macOS app during automated QA.
	await get_tree().create_timer(0.45).timeout
	_on_player_attack(player.global_position, Vector2.LEFT, player.attack_damage, player.attack_reach)
	await get_tree().create_timer(0.12).timeout
	# The headless renderer does not always emit frame_post_draw.  Waiting for
	# that signal there would leave deterministic captures hanging indefinitely.
	if DisplayServer.get_name() == "headless":
		push_warning("Runtime capture skipped: the headless renderer has no viewport texture")
		get_tree().quit()
		return
	await RenderingServer.frame_post_draw
	var viewport_texture := get_viewport().get_texture()
	if viewport_texture == null:
		push_warning("Runtime capture skipped: viewport texture is unavailable")
		get_tree().quit()
		return
	var captured_image := viewport_texture.get_image()
	if captured_image == null:
		push_warning("Runtime capture skipped: viewport image is unavailable")
		get_tree().quit()
		return
	var error := captured_image.save_png(output_path)
	if error != OK:
		push_error("Unable to save runtime capture to %s (error %d)" % [output_path, error])
	get_tree().quit()

func _process(delta: float) -> void:
	if not get_tree().paused:
		run_time += delta
	skill_cooldown = maxf(0.0, skill_cooldown - delta)
	player.set_movement_bounds(arena.get_play_area())
	_update_companion(delta)
	_update_world_loot()
	if not game_over and not paused_by_user and not awaiting_upgrade:
		if Input.is_action_just_pressed("skill"):
			_cast_skill()
		companion_attack_timer -= delta
		if companion_attack_timer <= 0.0:
			companion_attack_timer = COMPANION_ATTACK_INTERVAL
			_companion_attack()
	if is_instance_valid(minimap):
		minimap.world_bounds = arena.get_play_area()

	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if is_instance_valid(toast_text):
			toast_text.modulate.a = clampf(toast_timer * 2.0, 0.0, 1.0)

	if game_over or paused_by_user:
		_update_hud()
		return

	if awaiting_upgrade:
		_update_hud()
		return

	for enemy in enemy_container.get_children():
		if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) < 38.0:
			player.take_damage(14.0 * delta)

	if enemy_container.get_child_count() == 0:
		if wave >= MAX_WAVE:
			_finish_run()
		else:
			_begin_upgrade_break()
	else:
		wave_timer = 0.0

	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(concept_gallery) and concept_gallery.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_G:
				_open_concept_gallery()
			KEY_1:
				_select_character(0)
			KEY_2:
				_select_character(1)
			KEY_3:
				_select_character(2)
			KEY_R:
				if game_over:
					_restart_run()
			KEY_ESCAPE:
				_toggle_pause()

func _ensure_input_actions() -> void:
	var action_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"attack": [KEY_SPACE, KEY_ENTER],
		"skill": [KEY_Q],
		"dash": [KEY_SHIFT]
	}
	for action_name in action_keys:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for key_code in action_keys[action_name]:
			var already_bound := false
			for existing_event in InputMap.action_get_events(action_name):
				if existing_event is InputEventKey and existing_event.physical_keycode == key_code:
					already_bound = true
					break
			if not already_bound:
				var key_event := InputEventKey.new()
				key_event.physical_keycode = key_code
				InputMap.action_add_event(action_name, key_event)

func _select_character(index: int) -> void:
	if index < 0 or index >= characters.size() or index == selected_index or game_over:
		return
	selected_index = index
	var old_position := player.global_position
	player.configure(characters[selected_index])
	player.set_movement_bounds(arena.get_play_area())
	player.global_position = old_position
	_refresh_companion()
	_show_toast("切換角色：%s" % characters[selected_index]["display_name"])
	_update_hud()

func _on_skill_button_pressed(index: int) -> void:
	if game_over or awaiting_upgrade or paused_by_user:
		return
	if index != selected_index:
		_select_character(index)
	_cast_skill()

func _build_companion() -> void:
	companion_anchor = Node2D.new()
	companion_anchor.name = "PartyCompanion"
	companion_anchor.z_index = 9
	add_child(companion_anchor)

	companion_sprite = Sprite2D.new()
	companion_sprite.name = "GeneratedCompanionArt"
	companion_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	companion_sprite.position = Vector2(0.0, -24.0)
	companion_anchor.add_child(companion_sprite)

	companion_action_sprite = AnimatedSprite2D.new()
	companion_action_sprite.name = "GeneratedCompanionAction"
	companion_action_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	companion_action_sprite.position = Vector2(0.0, -58.0)
	companion_action_sprite.centered = true
	companion_anchor.add_child(companion_action_sprite)

	companion_name_label = Label.new()
	companion_name_label.position = Vector2(-75.0, -120.0)
	companion_name_label.size = Vector2(150.0, 21.0)
	companion_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	companion_name_label.add_theme_font_size_override("font_size", 14)
	companion_name_label.add_theme_color_override("font_color", Color("#6fe6ff"))
	companion_name_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	companion_name_label.add_theme_constant_override("outline_size", 3)
	companion_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	companion_anchor.add_child(companion_name_label)

	companion_health_bar = ProgressBar.new()
	companion_health_bar.position = Vector2(-38.0, -96.0)
	companion_health_bar.size = Vector2(76.0, 6.0)
	companion_health_bar.show_percentage = false
	companion_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	companion_health_bar.add_theme_stylebox_override("background", _panel_style(Color("#160b0c"), Color("#6d4930"), 3, 1))
	companion_health_bar.add_theme_stylebox_override("fill", _panel_style(Color("#62c84e"), Color("#a8ed70"), 3, 1))
	companion_anchor.add_child(companion_health_bar)
	_refresh_companion()
	companion_anchor.global_position = player.global_position + _companion_offset()

func _refresh_companion() -> void:
	if not is_instance_valid(companion_sprite):
		return
	var companion_index := 1 if selected_index == 0 else 0
	if selected_index == 2:
		companion_index = 1
	var companion_data: Dictionary = characters[companion_index]
	var companion_id := String(companion_data["id"])
	var texture := load(String(HERO_TEXTURE_PATHS[companion_id])) as Texture2D
	companion_sprite.texture = texture
	var target_height := 224.0
	if companion_id == "white":
		target_height = 218.0
	elif companion_id == "maid":
		target_height = 242.0
	if texture != null:
		var uniform_scale := target_height / float(texture.get_height())
		companion_sprite.scale = Vector2(uniform_scale, uniform_scale)
	if companion_action_character_id != companion_id:
		_configure_companion_action(companion_id)
	companion_name_label.text = "%dP  %s" % [companion_index + 1, companion_data["display_name"]]
	companion_name_label.position.y = -136.0 if companion_id == "maid" else -120.0
	companion_health_bar.position.y = -112.0 if companion_id == "maid" else -96.0
	companion_health_bar.max_value = float(companion_data["max_health"])
	companion_health_bar.value = companion_health_bar.max_value

func _configure_companion_action(character_id: String) -> void:
	companion_action_character_id = character_id
	companion_action_lock_time = 0.0
	if not is_instance_valid(companion_action_sprite):
		return
	var path := String(ACTION_SHEET_PATHS.get(character_id, ""))
	var sheet := load(path) as Texture2D if path != "" else null
	if sheet == null or sheet.get_width() < 4 or sheet.get_height() < 4:
		companion_action_sprite.visible = false
		companion_sprite.visible = true
		return
	companion_action_sprite.sprite_frames = _build_character_action_frames(sheet)
	companion_action_sprite.animation = &"idle"
	companion_action_sprite.play()
	var target_height := 224.0
	if character_id == "white":
		target_height = 218.0
	elif character_id == "maid":
		target_height = 242.0
	var frame_height := float(sheet.get_height()) / 4.0
	var uniform_scale := target_height / frame_height
	companion_action_sprite.scale = Vector2(uniform_scale, uniform_scale)
	companion_action_sprite.position = Vector2(0.0, -58.0)
	companion_action_sprite.visible = true
	companion_sprite.visible = false

func _build_character_action_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var animation_rates: Dictionary = {"idle": 6.0, "walk": 10.0, "attack": 12.0, "skill": 10.0, "hurt": 8.0}
	var action_rows: Dictionary = {"idle": 0, "walk": 1, "attack": 2, "skill": 2, "hurt": 3}
	var frame_width := float(sheet.get_width()) / 4.0
	var frame_height := float(sheet.get_height()) / 4.0
	for animation_name in animation_rates:
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, animation_rates[animation_name])
		frames.set_animation_loop(animation_name, animation_name == "idle" or animation_name == "walk")
		var row_index := int(action_rows.get(animation_name, 0))
		for column in range(4):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(float(column) * frame_width, float(row_index) * frame_height, frame_width, frame_height)
			frames.add_frame(animation_name, frame)
	return frames

func _companion_offset() -> Vector2:
	if selected_index == 0:
		return Vector2(132.0, 28.0)
	if selected_index == 1:
		return Vector2(-132.0, 28.0)
	return Vector2(-124.0, 30.0)

func _update_companion(delta: float) -> void:
	if not is_instance_valid(companion_anchor) or not is_instance_valid(player):
		return
	companion_action_lock_time = maxf(0.0, companion_action_lock_time - delta)
	var desired := player.global_position + _companion_offset()
	var bounds := arena.get_play_area()
	desired.x = clampf(desired.x, bounds.position.x + 70.0, bounds.end.x - 70.0)
	desired.y = clampf(desired.y, bounds.position.y + 76.0, bounds.end.y - 48.0)
	desired.y += sin(run_time * 3.2) * 2.0
	companion_anchor.global_position = companion_anchor.global_position.lerp(desired, clampf(delta * 4.2, 0.0, 1.0))
	var companion_id := String(characters[1 if selected_index == 0 or selected_index == 2 else 0]["id"])
	var authored_facing_right := companion_id != "white"
	var faces_right := player.global_position.x > companion_anchor.global_position.x
	companion_sprite.flip_h = (not faces_right) if authored_facing_right else faces_right
	if is_instance_valid(companion_action_sprite):
		companion_action_sprite.flip_h = (not faces_right) if authored_facing_right else faces_right
		if companion_action_lock_time <= 0.0 and companion_action_sprite.sprite_frames != null:
			companion_action_sprite.play(&"idle")

func _companion_index() -> int:
	return 1 if selected_index == 0 or selected_index == 2 else 0

func _companion_attack() -> void:
	if not is_instance_valid(companion_anchor) or enemy_container.get_child_count() == 0:
		return
	var nearest: RoguelikeEnemy
	var nearest_distance := 360.0
	for candidate in enemy_container.get_children():
		if not is_instance_valid(candidate):
			continue
		var distance := companion_anchor.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if not is_instance_valid(nearest):
		return
	var companion_data: Dictionary = characters[_companion_index()]
	var companion_id := String(companion_data["id"])
	var direction := (nearest.global_position - companion_anchor.global_position).normalized()
	var reach := maxf(82.0, float(companion_data["attack_reach"]) * 0.78)
	var damage := float(companion_data["attack_damage"]) * 0.48
	if is_instance_valid(companion_action_sprite) and companion_action_sprite.sprite_frames != null:
		companion_action_lock_time = 0.44
		companion_action_sprite.play(&"attack")
	_spawn_attack_effect_for_character(companion_id, companion_anchor.global_position - direction * 14.0, direction, reach)
	if nearest.hit(damage, direction):
		_spawn_floating_number(nearest.global_position + Vector2(0.0, -30.0), "-%d" % int(round(damage)), Color("#b8e5ff"))

func _build_world_loot() -> void:
	for index in range(WORLD_LOOT.size()):
		var data: Array = WORLD_LOOT[index]
		var texture := load(String(data[0])) as Texture2D
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "GeneratedWorldLoot%d" % index
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.position = data[1]
		sprite.z_index = 6
		var uniform_scale := float(data[2]) / float(texture.get_height())
		sprite.scale = Vector2(uniform_scale, uniform_scale)
		sprite.set_meta("base_y", sprite.position.y)
		sprite.set_meta("phase", float(index) * 2.1)
		sprite.set_meta("kind", String(WORLD_LOOT_KINDS[clampi(index, 0, WORLD_LOOT_KINDS.size() - 1)]))
		sprite.set_meta("collected", false)
		add_child(sprite)
		world_loot_sprites.append(sprite)

func _update_world_loot() -> void:
	for sprite in world_loot_sprites:
		if not is_instance_valid(sprite) or not sprite.visible:
			continue
		var phase := float(sprite.get_meta("phase", 0.0))
		sprite.position.y = float(sprite.get_meta("base_y", sprite.position.y)) + sin(run_time * 2.6 + phase) * 3.0
		sprite.rotation = sin(run_time * 1.3 + phase) * 0.025
		if not is_instance_valid(player) or game_over or paused_by_user:
			continue
		if player.global_position.distance_to(sprite.global_position) > 70.0:
			continue
		var kind := String(sprite.get_meta("kind", "gold"))
		sprite.visible = false
		sprite.set_meta("collected", true)
		loot_collected += 1
		if kind == "gold":
			coins += 25
			_spawn_floating_number(sprite.global_position, "+25", Color("#ffd76b"))
			_show_toast("拾取金幣 +25")
		elif kind == "crystal":
			crystals += 12
			_spawn_floating_number(sprite.global_position, "+12 ◆", Color("#dca1ff"))
			_show_toast("拾取紫晶 +12")
		elif kind == "chest":
			coins += 60
			crystals += 20
			_spawn_floating_number(sprite.global_position, "+60  +20 ◆", Color("#ffe49b"))
			_show_toast("開啟寶箱：金幣 +60／紫晶 +20")
		else:
			crystals += 8
			_spawn_floating_number(sprite.global_position, "+8 ◆", Color("#8ae9ff"))
			_show_toast("拾取靈魂晶核 +8")
		_update_hud()

func _reset_world_loot() -> void:
	loot_collected = 0
	for sprite in world_loot_sprites:
		if not is_instance_valid(sprite):
			continue
		sprite.visible = true
		sprite.set_meta("collected", false)

func _spawn_wave(amount: int) -> void:
	for child in enemy_container.get_children():
		child.queue_free()
	for slot in range(amount):
		var enemy := Enemy.new()
		var boss_wave := wave >= MAX_WAVE
		enemy.setup(slot + wave, player, arena.get_play_area(), boss_wave and slot == 0)
		enemy.position = _find_spawn_position(slot, amount)
		enemy.defeated.connect(_on_enemy_defeated)
		enemy.attack_requested.connect(_on_enemy_attack_requested)
		enemy_container.add_child(enemy)

func _find_spawn_position(slot: int, amount: int) -> Vector2:
	var bounds := arena.get_play_area()
	var center := bounds.get_center()
	var angle := (TAU * float(slot) / float(maxi(1, amount))) + rng.randf_range(-0.18, 0.18)
	var distance := rng.randf_range(190.0, minf(310.0, bounds.size.x * 0.42))
	var spawn_position := center + Vector2(cos(angle), sin(angle)) * distance
	spawn_position.x = clampf(spawn_position.x, bounds.position.x + 56.0, bounds.end.x - 56.0)
	spawn_position.y = clampf(spawn_position.y, bounds.position.y + 62.0, bounds.end.y - 54.0)
	return spawn_position

func _on_player_attack(origin: Vector2, direction: Vector2, damage: float, reach: float) -> void:
	if game_over or paused_by_user or awaiting_upgrade:
		return
	_spawn_attack_effect_for_character(String(characters[selected_index]["id"]), origin - direction * 18.0, direction, reach)
	var hit_count := 0
	for enemy in enemy_container.get_children():
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - origin
		if offset.length() <= reach and (offset.length_squared() == 0.0 or direction.dot(offset.normalized()) > -0.15):
			if enemy.hit(damage, direction):
				hit_count += 1
				_spawn_floating_number(enemy.global_position + Vector2(0.0, -26.0), "-%d" % int(round(damage)), Color("#ffe4b0"))
	if hit_count > 0:
		_show_toast("連擊命中 × %d" % hit_count)

func _cast_skill() -> void:
	if game_over or paused_by_user or awaiting_upgrade:
		return
	if skill_cooldown > 0.0:
		_show_toast("技能冷卻中 %.1f 秒" % skill_cooldown)
		return
	skill_cooldown = SKILL_COOLDOWN
	player.play_action(&"skill", 0.72)
	var character_id := String(characters[selected_index]["id"])
	var skill_reach := 178.0
	var damage_multiplier := 1.55
	var directions: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var skill_name := "黃金裂爪"
	match character_id:
		"calico":
			skill_reach = 204.0
			damage_multiplier = 1.78
			skill_name = "紫晶風暴"
			directions = [Vector2.RIGHT, Vector2(0.7, 0.7), Vector2.DOWN, Vector2(-0.7, 0.7), Vector2.LEFT, Vector2(-0.7, -0.7), Vector2.UP, Vector2(0.7, -0.7)]
		"maid":
			skill_reach = 220.0
			damage_multiplier = 1.48
			skill_name = "冰晶結界"
	for direction in directions:
		_spawn_attack_effect_for_character(character_id, player.global_position, direction.normalized(), skill_reach)
	var hit_count := 0
	var skill_damage := float(characters[selected_index]["attack_damage"]) * damage_multiplier
	for enemy in enemy_container.get_children():
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		if offset.length() > skill_reach:
			continue
		var knock_direction := offset.normalized() if offset.length_squared() > 0.01 else Vector2.RIGHT
		if enemy.hit(skill_damage, knock_direction):
			hit_count += 1
			_spawn_floating_number(enemy.global_position + Vector2(0.0, -34.0), "-%d" % int(round(skill_damage)), Color("#fff0bd"))
	_show_toast("%s！命中 × %d" % [skill_name, hit_count])

func _spawn_attack_effect(origin: Vector2, direction: Vector2, reach: float) -> void:
	_spawn_attack_effect_for_character(String(characters[selected_index]["id"]), origin, direction, reach)

func _spawn_attack_effect_for_character(character_id: String, origin: Vector2, direction: Vector2, reach: float) -> void:
	var effect := CombatFX.new()
	var effect_kind := "gold"
	if character_id == "calico":
		effect_kind = "violet"
	elif character_id == "maid":
		effect_kind = "ice"
	effect.setup(effect_kind, direction, reach)
	effect.position = origin
	effect_container.add_child(effect)

func _on_enemy_attack_requested(origin: Vector2, direction: Vector2, damage: float, variant: int) -> void:
	if game_over or paused_by_user or awaiting_upgrade or not is_instance_valid(projectile_container):
		return
	var projectile := EnemyProjectile.new()
	projectile.setup(origin, player, variant, damage)
	projectile.hit_target.connect(_on_enemy_projectile_hit)
	projectile_container.add_child(projectile)

func _on_enemy_projectile_hit(damage: float, impact_position: Vector2, variant: int) -> void:
	if game_over or paused_by_user or awaiting_upgrade:
		return
	var absorbed := minf(shield_points, damage)
	shield_points -= absorbed
	var remaining_damage := damage - absorbed
	if absorbed > 0.0:
		_spawn_floating_number(impact_position + Vector2(0.0, -42.0), "護盾 -%d" % int(round(absorbed)), Color("#8ae9ff"))
		_show_toast("護盾吸收 %d 傷害" % int(round(absorbed)))
	if remaining_damage > 0.0:
		player.take_damage(remaining_damage)
	var impact_character := "white" if variant == 0 else ("calico" if variant == 1 else "maid")
	_spawn_attack_effect_for_character(impact_character, impact_position, Vector2.RIGHT, 48.0)
	if remaining_damage > 0.0:
		_spawn_floating_number(impact_position + Vector2(0.0, -22.0), "-%d" % int(round(remaining_damage)), Color("#ffb1b6"))

func _clear_enemy_projectiles() -> void:
	if not is_instance_valid(projectile_container):
		return
	for projectile in projectile_container.get_children():
		if is_instance_valid(projectile):
			projectile.queue_free()

func _spawn_floating_number(world_position: Vector2, message: String, color: Color) -> void:
	if not is_instance_valid(effect_container):
		return
	var floating := FloatingNumber.new()
	floating.setup(message, color, world_position)
	effect_container.add_child(floating)

func _on_enemy_defeated(enemy: RoguelikeEnemy) -> void:
	kills += 1
	var reward := 7 + wave
	if enemy.is_boss:
		reward += 80
		_show_toast("Boss 暗影巨獸已擊破！金幣 +%d" % reward)
	else:
		_spawn_floating_number(enemy.global_position, "+%d" % reward, Color("#ffd76b"))
	coins += reward
	if kills % 4 == 0:
		crystals += 1
	_update_hud()

func _on_player_health_changed(_current: float, _maximum: float) -> void:
	_update_hud()

func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	awaiting_upgrade = false
	paused_by_user = false
	_clear_enemy_projectiles()
	player.play_action(&"death", 1.25)
	player.set_input_enabled(false)
	_set_upgrade_buttons_enabled(false)
	_set_run_state_emblem(false, true)
	status_text.text = "冒險者倒下了\n按 R 重新開始"
	status_text.modulate = Color("#ff9eae")
	_show_toast("地牢吞噬了這次冒險")

func _restart_run() -> void:
	_clear_enemy_projectiles()
	game_over = false
	run_won = false
	awaiting_upgrade = false
	paused_by_user = false
	wave = 1
	kills = 0
	coins = 356
	crystals = 128
	run_time = 0.0
	wave_timer = 0.0
	companion_attack_timer = 0.8
	skill_cooldown = 0.0
	shield_points = 0.0
	inventory_charges = [3, 2, 2, 1, 2, 1, 1, 1]
	upgrade_claimed = false
	_set_upgrade_buttons_enabled(false)
	_set_run_state_emblem(false, false)
	_reset_world_loot()
	player.set_input_enabled(true)
	player.global_position = arena.get_play_area().get_center()
	player.restore_full_health()
	_spawn_wave(6)
	_set_default_status_text()
	_show_toast("新的冒險開始")

func _apply_upgrade(kind: String) -> void:
	if upgrade_claimed or game_over or not awaiting_upgrade:
		return
	var data: Dictionary = characters[selected_index].duplicate()
	match kind:
		"power":
			data["attack_damage"] = float(data["attack_damage"]) * 1.15
			_show_toast("爪擊強化：攻擊力 +15%")
		"vitality":
			data["max_health"] = float(data["max_health"]) + 22.0
			_show_toast("九命祝福：最大生命 +22")
		"speed":
			data["speed"] = float(data["speed"]) + 18.0
			_show_toast("疾風肉球：移動速度 +18")
	characters[selected_index] = data
	var current_position := player.global_position
	player.configure(data)
	player.set_movement_bounds(arena.get_play_area())
	player.global_position = current_position
	upgrade_claimed = true
	awaiting_upgrade = false
	wave += 1
	companion_attack_timer = 0.8
	player.set_input_enabled(true)
	_set_upgrade_buttons_enabled(false)
	_spawn_wave(5 if wave >= MAX_WAVE else 4 + wave * 2)
	_set_default_status_text()
	_show_toast("第 %d 波暗影來襲" % wave)
	_update_hud()

func _begin_upgrade_break() -> void:
	if awaiting_upgrade or game_over or run_won:
		return
	awaiting_upgrade = true
	upgrade_claimed = false
	wave_timer = 0.0
	_clear_enemy_projectiles()
	player.set_input_enabled(false)
	_set_upgrade_buttons_enabled(true)
	status_text.text = "房間已清除\n選擇下方強化後繼續"
	status_text.modulate = Color("#f0c878")
	_show_toast("房間已清除 — 選擇本波強化")

func _finish_run() -> void:
	if game_over:
		return
	run_won = true
	game_over = true
	awaiting_upgrade = false
	_clear_enemy_projectiles()
	player.play_action(&"victory", 1.1)
	player.set_input_enabled(false)
	_set_upgrade_buttons_enabled(false)
	_set_run_state_emblem(true, false)
	status_text.text = "地牢攻略成功！\n按 R 再來一局"
	status_text.modulate = Color("#ffe29a")
	_show_toast("喵國遠征隊征服了地牢！")

func _toggle_pause() -> void:
	if game_over or awaiting_upgrade:
		return
	paused_by_user = not paused_by_user
	if paused_by_user:
		_clear_enemy_projectiles()
	player.set_input_enabled(not paused_by_user)
	if paused_by_user:
		status_text.text = "遊戲暫停\n按 Esc 繼續"
		status_text.modulate = Color("#f0c878")
		_show_toast("遊戲已暫停")
	else:
		_set_default_status_text()
		_show_toast("繼續冒險")

func _use_inventory_item(index: int) -> void:
	if index < 0 or index >= inventory_charges.size() or game_over or awaiting_upgrade or paused_by_user:
		return
	if inventory_charges[index] <= 0:
		_show_toast("這個道具已用完")
		return
	inventory_charges[index] -= 1
	match index:
		0:
			coins += 35
			_show_toast("拾金袋：金幣 +35")
		1:
			crystals += 18
			_show_toast("青晶碎片：紫晶 +18")
		2:
			skill_cooldown = 0.0
			_show_toast("紫晶核心：技能立即就緒")
		3:
			player.speed += 26.0
			characters[selected_index]["speed"] = player.speed
			_show_toast("月桂葉：移動速度 +26")
		4:
			player.restore_health(45.0)
			_show_toast("治療藥水：恢復生命")
		5:
			player.attack_damage += 8.0
			characters[selected_index]["attack_damage"] = player.attack_damage
			_show_toast("肉球徽章：攻擊力 +8")
		6:
			player.attack_damage += 12.0
			characters[selected_index]["attack_damage"] = player.attack_damage
			_show_toast("銀刃：攻擊力 +12")
		7:
			shield_points += 60.0
			_show_toast("守護盾牌：護盾 +60")
	_update_hud()

func _set_default_status_text() -> void:
	if not is_instance_valid(status_text):
		return
	status_text.text = "WASD 移動 · Space 攻擊 · Q 技能\n點擊道具使用 · 1 / 2 / 3 切換角色 · Esc 暫停"
	status_text.modulate = Color("#c8d6e7")

func _set_upgrade_buttons_enabled(enabled: bool) -> void:
	for button in upgrade_buttons:
		button.disabled = not enabled
		button.modulate = Color.WHITE if enabled else Color("#6b675e")

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DungeonHUD"
	layer.layer = 20
	add_child(layer)
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var ornament := TextureRect.new()
	ornament.name = "RenderedHUDFrame"
	ornament.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The generated frame is a transparent overlay.  Keep the hand-authored
	# frame constant above as a fallback for older imported asset caches.
	ornament.texture = GENERATED_HUD_FRAME if GENERATED_HUD_FRAME != null else HUD_FRAME
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ornament.stretch_mode = TextureRect.STRETCH_SCALE
	ornament.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ornament)

	# Generated panel borders add the fine metal/crystal detail visible in the
	# concept art while keeping all existing labels and buttons procedural.
	_add_generated_panel_frame(root, "GeneratedLeftPanelFrame", Vector2(8.0, 8.0), Vector2(282.0, 1008.0), 0.48)
	_add_generated_panel_frame(root, "GeneratedMapPanelFrame", Vector2(1195.0, 12.0), Vector2(326.0, 326.0), 0.46)
	_add_generated_panel_frame(root, "GeneratedInventoryPanelFrame", Vector2(1195.0, 500.0), Vector2(326.0, 260.0), 0.42)
	_add_generated_panel_frame(root, "GeneratedSkillPanelFrame", Vector2(1180.0, 780.0), Vector2(341.0, 217.0), 0.44)

	var logo := TextureRect.new()
	logo.name = "GeneratedRogueliteLogo"
	logo.position = Vector2(4.0, 0.0)
	logo.size = Vector2(292.0, 122.0)
	logo.texture = load("res://assets/runtime/ui/roguelite-logo.png") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)

	_build_left_panel(root)
	_build_right_panel(root)
	_build_upgrade_panel(root)
	_build_run_state_emblems(root)
	_build_mobile_controls()

	toast_text = _make_label(root, "", Vector2(518.0, 22.0), Vector2(500.0, 38.0), 19, Color("#fff1bd"))
	toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_text.add_theme_stylebox_override("normal", _panel_style(Color(0.03, 0.025, 0.018, 0.72), Color(0.72, 0.48, 0.18, 0.55), 8, 1))

func _add_generated_panel_frame(parent: Control, node_name: String, position: Vector2, size: Vector2, alpha: float) -> NinePatchRect:
	var frame := NinePatchRect.new()
	frame.name = node_name
	frame.position = position
	frame.size = size
	frame.texture = GENERATED_PANEL_FRAME
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Keep the generated ornament narrow enough that its dark iron sides do not
	# dim the live text when a portrait frame is reused at a smaller width.
	frame.patch_margin_left = 52
	frame.patch_margin_top = 64
	frame.patch_margin_right = 52
	frame.patch_margin_bottom = 64
	frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	frame.draw_center = false
	frame.modulate = Color(1.0, 1.0, 1.0, alpha)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	return frame

func _build_run_state_emblems(root: Control) -> void:
	state_backdrop = ColorRect.new()
	state_backdrop.name = "RunStateBackdrop"
	state_backdrop.position = Vector2(294.0, 54.0)
	state_backdrop.size = Vector2(900.0, 612.0)
	state_backdrop.color = Color(0.03, 0.015, 0.05, 0.64)
	state_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_backdrop.z_index = 25
	state_backdrop.visible = false
	root.add_child(state_backdrop)

	victory_emblem = _make_state_emblem(root, "VictoryEmblem", "res://assets/runtime/ui/victory-emblem-v1.png", Vector2(653.0, 176.0), Color("#ffe8a3"))
	defeat_emblem = _make_state_emblem(root, "DefeatEmblem", "res://assets/runtime/ui/defeat-emblem-v1.png", Vector2(653.0, 176.0), Color("#dcb1ff"))

func _make_state_emblem(root: Control, node_name: String, texture_path: String, emblem_position: Vector2, tint: Color) -> TextureRect:
	var emblem := TextureRect.new()
	emblem.name = node_name
	emblem.position = emblem_position
	emblem.size = Vector2(230.0, 230.0)
	emblem.texture = load(texture_path) as Texture2D
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	emblem.modulate = tint
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.z_index = 26
	emblem.visible = false
	root.add_child(emblem)
	return emblem

func _set_run_state_emblem(victory: bool, defeat: bool) -> void:
	if is_instance_valid(state_backdrop):
		state_backdrop.visible = victory or defeat
	if is_instance_valid(victory_emblem):
		victory_emblem.visible = victory
	if is_instance_valid(defeat_emblem):
		defeat_emblem.visible = defeat

func _build_left_panel(root: Control) -> void:
	var panel := _make_panel(root, Vector2(8.0, 8.0), Vector2(282.0, 1008.0), Color.TRANSPARENT, Color.TRANSPARENT, 10, 0)
	var subtitle := _make_label(panel, "三人遠征隊", Vector2(14.0, 108.0), Vector2(254.0, 18.0), 12, Color("#d8c18b"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for index in range(characters.size()):
		var card := _make_panel(panel, Vector2(14.0, 128.0 + index * 88.0), Vector2(254.0, 82.0), Color(0.02, 0.018, 0.014, 0.18), Color(0.64, 0.43, 0.19, 0.24), 7, 1)
		party_cards.append(card)
		var portrait := TextureRect.new()
		portrait.position = Vector2(7.0, 5.0)
		portrait.size = Vector2(68.0, 68.0)
		portrait.texture = _get_portrait_texture(String(characters[index]["id"]))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait)
		_make_label(card, "%dP" % (index + 1), Vector2(11.0, 69.0), Vector2(58.0, 15.0), 11, Color("#f0b64b")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_make_label(card, String(characters[index]["display_name"]), Vector2(82.0, 6.0), Vector2(160.0, 21.0), 15, Color("#f4e6c7"))
		var hp := _make_progress_bar(card, Vector2(82.0, 31.0), Vector2(158.0, 12.0), Color("#d95652"), Color("#261514"))
		hp.max_value = float(characters[index]["max_health"])
		hp.value = hp.max_value
		party_health_bars.append(hp)
		var resource := _make_progress_bar(card, Vector2(82.0, 49.0), Vector2(158.0, 10.0), Color("#287fc1"), Color("#101b27"))
		resource.max_value = float(characters[index]["resource"])
		resource.value = resource.max_value
		party_resource_bars.append(resource)
		_make_label(card, String(characters[index]["archetype"]), Vector2(82.0, 64.0), Vector2(158.0, 17.0), 10, Color("#b0a68f"))
		var character_button := Button.new()
		character_button.name = "SelectCharacter%d" % index
		character_button.position = Vector2.ZERO
		character_button.size = card.size
		character_button.text = ""
		character_button.focus_mode = Control.FOCUS_NONE
		character_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		character_button.add_theme_stylebox_override("normal", _panel_style(Color(0.0, 0.0, 0.0, 0.0), Color.TRANSPARENT, 7, 0))
		character_button.add_theme_stylebox_override("hover", _panel_style(Color(1.0, 1.0, 1.0, 0.035), Color.TRANSPARENT, 7, 0))
		character_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.8, 0.55, 0.16, 0.10), Color.TRANSPARENT, 7, 0))
		character_button.pressed.connect(_select_character.bind(index))
		card.add_child(character_button)

	var currency_panel := _make_panel(panel, Vector2(14.0, 397.0), Vector2(254.0, 61.0), Color.TRANSPARENT, Color.TRANSPARENT, 7, 0)
	score_text = _make_label(currency_panel, "", Vector2(8.0, 8.0), Vector2(238.0, 44.0), 17, Color("#f1c35e"))
	score_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var upgrade_panel := _make_panel(panel, Vector2(14.0, 465.0), Vector2(254.0, 315.0), Color.TRANSPARENT, Color.TRANSPARENT, 7, 0)
	var upgrade_title := _make_label(upgrade_panel, "永久強化", Vector2(8.0, 10.0), Vector2(238.0, 25.0), 17, Color("#f0c878"))
	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var permanent_rows := [
		["♥", "生命值", "+10%", Color("#e45d58")],
		["†", "攻擊力", "+15%", Color("#d9d5c8")],
		["✦", "暴擊率", "+5%", Color("#f0a83f")],
		["●", "拾取範圍", "+20%", Color("#c48d57")],
		["✿", "復活次數", "+1", Color("#d8c18b")]
	]
	for row_index in range(permanent_rows.size()):
		var row_data: Array = permanent_rows[row_index]
		var y := 48.0 + row_index * 47.0
		_make_label(upgrade_panel, String(row_data[0]), Vector2(20.0, y), Vector2(30.0, 28.0), 20, row_data[3])
		_make_label(upgrade_panel, String(row_data[1]), Vector2(55.0, y + 1.0), Vector2(110.0, 26.0), 15, Color("#ded5c0"))
		_make_label(upgrade_panel, String(row_data[2]), Vector2(170.0, y + 1.0), Vector2(62.0, 26.0), 14, Color("#f0b64b")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		draw_separator(upgrade_panel, y + 34.0)
	stat_summary = _make_label(upgrade_panel, "", Vector2(20.0, 273.0), Vector2(214.0, 38.0), 12, Color("#8fa5b4"))
	stat_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var base_medallion := TextureRect.new()
	base_medallion.name = "GeneratedCatKingdomBase"
	base_medallion.position = Vector2(31.0, 782.0)
	base_medallion.size = Vector2(220.0, 220.0)
	base_medallion.texture = load("res://assets/runtime/base/cat-kingdom-medallion.png") as Texture2D
	base_medallion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_medallion.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	base_medallion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	base_medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(base_medallion)
	var base_label := _make_label(panel, "喵國基地", Vector2(45.0, 955.0), Vector2(192.0, 37.0), 23, Color("#f3c664"))
	base_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	base_label.add_theme_constant_override("shadow_offset_x", 2)
	base_label.add_theme_constant_override("shadow_offset_y", 2)

func _build_right_panel(root: Control) -> void:
	var right_x := 1195.0
	var map_panel := _make_panel(root, Vector2(right_x, 12.0), Vector2(326.0, 326.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	wave_text = _make_label(map_panel, "", Vector2(12.0, 9.0), Vector2(302.0, 29.0), 17, Color("#f0c878"))
	wave_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	minimap = Minimap.new()
	minimap.position = Vector2(17.0, 47.0)
	minimap.size = Vector2(292.0, 257.0)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_panel.add_child(minimap)
	minimap.configure(player, arena.get_play_area())

	var quest_panel := _make_panel(root, Vector2(right_x, 350.0), Vector2(326.0, 140.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var quest_title := _make_label(quest_panel, "任務", Vector2(12.0, 8.0), Vector2(302.0, 26.0), 18, Color("#f0c878"))
	quest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_text = _make_label(quest_panel, "", Vector2(21.0, 39.0), Vector2(286.0, 91.0), 15, Color("#e2d7ba"))
	mission_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var inventory_panel := _make_panel(root, Vector2(right_x, 500.0), Vector2(326.0, 260.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var inventory_title := _make_label(inventory_panel, "道具與技能", Vector2(12.0, 8.0), Vector2(302.0, 27.0), 17, Color("#f0c878"))
	inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for index in range(8):
		var slot := Button.new()
		slot.name = "InventorySlot%d" % index
		slot.text = ""
		slot.icon = _get_inventory_icon_texture(index)
		slot.expand_icon = true
		slot.position = Vector2(22.0 + float(index % 4) * 72.0, 48.0 + float(index / 4) * 89.0)
		slot.size = Vector2(64.0, 74.0)
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = _inventory_item_description(index)
		slot.add_theme_stylebox_override("normal", _panel_style(Color(0.02, 0.018, 0.014, 0.28), Color(0.52, 0.37, 0.17, 0.38), 5, 1))
		slot.add_theme_stylebox_override("hover", _panel_style(Color(0.16, 0.13, 0.08, 0.58), Color("#d6a34a"), 5, 2))
		slot.pressed.connect(_use_inventory_item.bind(index))
		inventory_panel.add_child(slot)
		inventory_buttons.append(slot)
		var count_label := _make_label(slot, "", Vector2(42.0, 52.0), Vector2(18.0, 19.0), 11, Color("#fff0b8"))
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count_label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
		count_label.add_theme_constant_override("outline_size", 3)
		inventory_count_labels.append(count_label)

	var skill_panel := _make_panel(root, Vector2(1180.0, 780.0), Vector2(341.0, 217.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var skill_title := _make_label(skill_panel, "戰鬥技能", Vector2(12.0, 8.0), Vector2(317.0, 27.0), 18, Color("#f0c878"))
	skill_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skill_data := [
		[Color("#f0b64b"), "Space"],
		[Color("#b85dff"), "Q"],
		[Color("#55d9ff"), "Q"]
	]
	for index in range(skill_data.size()):
		var skill_position := Vector2(21.0 + index * 103.0, 43.0)
		var skill_frame := TextureRect.new()
		skill_frame.name = "GeneratedSkillButtonFrame%d" % index
		skill_frame.position = skill_position - Vector2(5.0, 5.0)
		skill_frame.size = Vector2(96.0, 96.0)
		skill_frame.texture = GENERATED_SKILL_FRAME
		skill_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		skill_frame.stretch_mode = TextureRect.STRETCH_SCALE
		skill_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		skill_frame.modulate = Color(1.0, 1.0, 1.0, 0.86)
		skill_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skill_panel.add_child(skill_frame)
		var skill := Button.new()
		skill.text = ""
		skill.icon = _get_skill_icon_texture(index)
		skill.expand_icon = true
		skill.position = skill_position
		skill.size = Vector2(86.0, 86.0)
		skill.focus_mode = Control.FOCUS_NONE
		skill.add_theme_stylebox_override("normal", _panel_style(Color(0.03, 0.025, 0.02, 0.10), Color.TRANSPARENT, 43, 0))
		skill.add_theme_stylebox_override("hover", _panel_style(Color(0.25, 0.18, 0.08, 0.30), skill_data[index][0].lightened(0.25), 43, 2))
		skill.pressed.connect(_on_skill_button_pressed.bind(index))
		skill_panel.add_child(skill)
		skill_buttons.append(skill)
		var key_label := _make_label(skill_panel, String(skill_data[index][1]), Vector2(21.0 + index * 103.0, 132.0), Vector2(86.0, 18.0), 11, Color("#c4b695"))
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_cooldown_text = _make_label(skill_panel, "", Vector2(12.0, 151.0), Vector2(317.0, 17.0), 11, Color("#f0c878"))
	skill_cooldown_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_text = _make_label(skill_panel, "WASD 移動 · Space 攻擊 · Q 技能 · Shift 翻滾\n1 / 2 / 3 切換角色 · G 圖鑑 · Esc 暫停", Vector2(12.0, 173.0), Vector2(317.0, 31.0), 10, Color("#c8d6e7"))
	status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_mobile_controls() -> void:
	if not OS.has_feature("mobile"):
		return
	touch_layer = CanvasLayer.new()
	touch_layer.name = "TouchControls"
	touch_layer.layer = 35
	add_child(touch_layer)
	var root := Control.new()
	root.name = "TouchRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	touch_layer.add_child(root)

	touch_pause_button = _make_touch_button(root, "暫停", Vector2(1096.0, 14.0), Vector2(84.0, 34.0), 13)
	touch_pause_button.pressed.connect(_toggle_pause)

	touch_gameplay_controls = Control.new()
	touch_gameplay_controls.name = "GameplayTouchControls"
	touch_gameplay_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_gameplay_controls.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(touch_gameplay_controls)

	var dpad := Panel.new()
	dpad.name = "VirtualDPad"
	dpad.position = Vector2(310.0, 430.0)
	dpad.size = Vector2(220.0, 216.0)
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dpad.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.018, 0.014, 0.40), Color(0.62, 0.43, 0.20, 0.55), 18, 1))
	touch_gameplay_controls.add_child(dpad)
	var direction_data := [
		["up", "▲", Vector2(80.0, 8.0)],
		["left", "◀", Vector2(8.0, 72.0)],
		["right", "▶", Vector2(152.0, 72.0)],
		["down", "▼", Vector2(80.0, 136.0)]
	]
	for data in direction_data:
		var direction_name := String(data[0])
		var direction_button := _make_touch_button(dpad, String(data[1]), data[2], Vector2(60.0, 60.0), 24)
		direction_button.button_down.connect(_set_virtual_direction.bind(direction_name, true))
		direction_button.button_up.connect(_set_virtual_direction.bind(direction_name, false))

	var dpad_hint := _make_label(dpad, "觸控移動", Vector2(66.0, 191.0), Vector2(88.0, 17.0), 10, Color("#c8b58e"))
	dpad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var attack_button := _make_touch_button(touch_gameplay_controls, "爪擊\nSpace", Vector2(1002.0, 566.0), Vector2(142.0, 70.0), 16)
	attack_button.name = "VirtualAttack"
	attack_button.pressed.connect(_touch_attack)
	touch_skill_button = _make_touch_button(touch_gameplay_controls, "技能\nQ", Vector2(1002.0, 646.0), Vector2(142.0, 70.0), 16)
	touch_skill_button.name = "VirtualSkill"
	touch_skill_button.pressed.connect(_touch_skill)
	touch_dash_button = _make_touch_button(touch_gameplay_controls, "翻滾\nShift", Vector2(1002.0, 726.0), Vector2(142.0, 70.0), 16)
	touch_dash_button.name = "VirtualDash"
	touch_dash_button.pressed.connect(_touch_dash)

func _make_touch_button(parent: Node, label_text: String, position: Vector2, size: Vector2, font_size: int) -> Button:
	var button := Button.new()
	button.text = label_text
	button.position = position
	button.size = size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#f3e6c8"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color("#ffe3a0"))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.04, 0.03, 0.02, 0.70), Color(0.70, 0.49, 0.22, 0.82), 10, 2))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.20, 0.13, 0.06, 0.82), Color("#efbe5d"), 10, 2))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.38, 0.24, 0.08, 0.94), Color("#ffe09b"), 10, 3))
	parent.add_child(button)
	return button

func _set_virtual_direction(direction_name: String, pressed: bool) -> void:
	if not virtual_move_state.has(direction_name):
		return
	virtual_move_state[direction_name] = pressed
	if not is_instance_valid(player):
		return
	var virtual_direction := Vector2(
		float(int(virtual_move_state["right"]) - int(virtual_move_state["left"])),
		float(int(virtual_move_state["down"]) - int(virtual_move_state["up"])))
	player.set_virtual_move(virtual_direction)

func _touch_attack() -> void:
	if is_instance_valid(player) and not game_over and not awaiting_upgrade and not paused_by_user:
		player.perform_attack()

func _touch_skill() -> void:
	if is_instance_valid(player) and not game_over and not awaiting_upgrade and not paused_by_user:
		_cast_skill()

func _touch_dash() -> void:
	if is_instance_valid(player) and not game_over and not awaiting_upgrade and not paused_by_user:
		player.perform_dash()

func _build_upgrade_panel(root: Control) -> void:
	var panel := _make_panel(root, Vector2(385.0, 680.0), Vector2(760.0, 332.0), Color.TRANSPARENT, Color.TRANSPARENT, 10, 0)
	var title := _make_label(panel, "選擇本波強化", Vector2(10.0, 10.0), Vector2(740.0, 34.0), 21, Color("#f0c878"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var card_data := [
		["power", "爪擊連星", "攻擊力 +15%", Color("#e8ad42")],
		["vitality", "九命祝福", "最大生命 +22", Color("#e06a5e")],
		["speed", "疾風肉球", "移動速度 +18", Color("#55d9ff")]
	]
	for index in range(card_data.size()):
		var card := Button.new()
		card.text = ""
		card.position = Vector2(17.0 + index * 243.0, 53.0)
		card.size = Vector2(230.0, 262.0)
		card.focus_mode = Control.FOCUS_NONE
		card.add_theme_font_size_override("font_size", 18)
		card.add_theme_color_override("font_color", Color("#f3ead5"))
		card.add_theme_color_override("font_hover_color", Color.WHITE)
		card.add_theme_stylebox_override("normal", _panel_style(Color(0.03, 0.025, 0.018, 0.12), Color(0.55, 0.37, 0.16, 0.22), 7, 1))
		card.add_theme_stylebox_override("hover", _panel_style(Color(0.25, 0.18, 0.08, 0.38), card_data[index][3], 7, 3))
		card.add_theme_stylebox_override("pressed", _panel_style(Color(0.34, 0.25, 0.09, 0.52), card_data[index][3].lightened(0.2), 7, 3))
		card.pressed.connect(_apply_upgrade.bind(String(card_data[index][0])))
		panel.add_child(card)
		var card_frame := TextureRect.new()
		card_frame.name = "GeneratedUpgradeCardFrame"
		card_frame.position = Vector2.ZERO
		card_frame.size = card.size
		card_frame.texture = GENERATED_UPGRADE_CARD_FRAME
		card_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_frame.stretch_mode = TextureRect.STRETCH_SCALE
		card_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		card_frame.modulate = Color(1.0, 1.0, 1.0, 0.82)
		card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_frame)
		var card_icon := TextureRect.new()
		card_icon.position = Vector2(61.0, 26.0)
		card_icon.size = Vector2(108.0, 108.0)
		card_icon.texture = _get_upgrade_icon_texture(index)
		card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		card_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_icon)
		var card_title := _make_label(card, String(card_data[index][1]), Vector2(10.0, 150.0), Vector2(210.0, 30.0), 20, Color("#f3ead5"))
		card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var card_description := _make_label(card, String(card_data[index][2]), Vector2(10.0, 187.0), Vector2(210.0, 27.0), 16, Color("#efe0bd"))
		card_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		upgrade_buttons.append(card)

func _build_concept_gallery() -> void:
	concept_gallery = ConceptGallery.new()
	concept_gallery.name = "ConceptGallery"
	concept_gallery.opened.connect(_on_concept_gallery_opened)
	concept_gallery.closed.connect(_on_concept_gallery_closed)
	add_child(concept_gallery)

func _open_concept_gallery() -> void:
	if is_instance_valid(concept_gallery):
		concept_gallery.open_gallery()

func _on_concept_gallery_opened() -> void:
	get_tree().paused = true

func _on_concept_gallery_closed() -> void:
	get_tree().paused = false

func _update_hud() -> void:
	if not is_instance_valid(player) or party_health_bars.is_empty():
		return
	if is_instance_valid(touch_gameplay_controls):
		touch_gameplay_controls.visible = not game_over and not awaiting_upgrade and not paused_by_user
	if is_instance_valid(touch_pause_button):
		touch_pause_button.visible = not game_over and not awaiting_upgrade
	var minutes := int(run_time / 60.0)
	var seconds := int(run_time) % 60
	var wave_label := "BOSS" if wave >= MAX_WAVE and not run_won else str(wave)
	wave_text.text = "關卡 3-%s    %02d:%02d" % [wave_label, minutes, seconds]
	score_text.text = "●  %d     ◆  %d     🐾  %d" % [coins, crystals, kills]
	var enemy_goal := "擊敗所有敵人　%d 隻" % enemy_container.get_child_count()
	if wave >= MAX_WAVE and not game_over:
		enemy_goal = "最終 Boss 波　%d 隻" % enemy_container.get_child_count()
	var upgrade_state := "完成" if upgrade_claimed else ("選擇中" if awaiting_upgrade else "待解鎖")
	mission_text.text = "%s\n拾取地牢寶物　%d/%d\n本波強化　　　%s" % [enemy_goal, loot_collected, WORLD_LOOT.size(), upgrade_state]
	var shield_summary := ""
	if shield_points > 0.0:
		shield_summary = " · 護盾 %d" % int(round(shield_points))
	stat_summary.text = "HP %d　ATK %d\nSPD %d　RANGE %d%s" % [int(player.max_health), int(player.attack_damage), int(player.speed), int(player.attack_reach), shield_summary]
	for index in range(inventory_buttons.size()):
		if index >= inventory_charges.size():
			break
		var charges: int = inventory_charges[index]
		inventory_count_labels[index].text = "x%d" % charges
		var usable := charges > 0 and not game_over and not awaiting_upgrade and not paused_by_user
		inventory_buttons[index].disabled = not usable
		inventory_buttons[index].modulate = Color("#6b675e") if charges <= 0 else Color.WHITE
	if is_instance_valid(skill_cooldown_text):
		skill_cooldown_text.text = "Q 技能就緒" if skill_cooldown <= 0.0 else "Q 冷卻 %.1f 秒" % skill_cooldown
		skill_cooldown_text.modulate = Color("#f0c878") if skill_cooldown <= 0.0 else Color("#a58d73")
	for index in range(skill_buttons.size()):
		var selected_skill := index == selected_index
		var skill_modulate := Color.WHITE if selected_skill else Color(0.44, 0.42, 0.38, 0.82)
		if selected_skill and skill_cooldown > 0.0:
			skill_modulate = Color("#a58d73")
		skill_buttons[index].modulate = skill_modulate
	for index in range(party_cards.size()):
		var data: Dictionary = characters[index]
		var accent: Color = data["accent"]
		party_health_bars[index].max_value = float(data["max_health"])
		party_health_bars[index].value = player.health if index == selected_index else float(data["max_health"])
		party_cards[index].add_theme_stylebox_override("panel", _panel_style(
			Color(0.28, 0.20, 0.08, 0.28) if index == selected_index else Color(0.02, 0.018, 0.014, 0.10),
			Color(accent.r, accent.g, accent.b, 0.72) if index == selected_index else Color(0.35, 0.26, 0.15, 0.22),
			7,
			2 if index == selected_index else 1
		))

func _get_portrait_texture(character_id: String) -> Texture2D:
	var path := String(PORTRAIT_PATHS.get(character_id, PORTRAIT_PATHS["calico"]))
	var texture := load(path) as Texture2D
	if texture != null:
		return texture
	# Keep the original small portraits as a safe fallback for older exports.
	var fallback_path := "res://assets/runtime/portraits/calico.png"
	if character_id == "white":
		fallback_path = "res://assets/runtime/portraits/white.png"
	elif character_id == "maid":
		fallback_path = "res://assets/runtime/portraits/maid.png"
	return load(fallback_path) as Texture2D

func _get_inventory_icon_texture(index: int) -> Texture2D:
	return load(ITEM_ICON_PATHS[clampi(index, 0, ITEM_ICON_PATHS.size() - 1)]) as Texture2D

func _inventory_item_description(index: int) -> String:
	var descriptions := [
		"拾金袋：獲得 35 金幣",
		"青晶碎片：獲得 18 紫晶",
		"紫晶核心：重置技能冷卻",
		"月桂葉：移動速度 +26",
		"治療藥水：恢復 45 生命",
		"肉球徽章：攻擊力 +8",
		"銀刃：攻擊力 +12",
		"守護盾牌：獲得 60 護盾"
	]
	return String(descriptions[clampi(index, 0, descriptions.size() - 1)])

func _get_skill_icon_texture(index: int) -> Texture2D:
	return load(SKILL_ICON_PATHS[clampi(index, 0, SKILL_ICON_PATHS.size() - 1)]) as Texture2D

func _get_upgrade_icon_texture(index: int) -> Texture2D:
	return load(UPGRADE_ICON_PATHS[clampi(index, 0, UPGRADE_ICON_PATHS.size() - 1)]) as Texture2D

func _make_panel(parent: Node, position: Vector2, size: Vector2, background: Color, border: Color, radius: int, width: int) -> Panel:
	var panel := Panel.new()
	panel.position = position
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(background, border, radius, width))
	parent.add_child(panel)
	return panel

func _make_label(parent: Node, text: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _make_progress_bar(parent: Node, position: Vector2, size: Vector2, fill_color: Color, background_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = position
	bar.size = size
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _panel_style(background_color, Color("#3e3022"), 4, 1))
	bar.add_theme_stylebox_override("fill", _panel_style(fill_color, fill_color.lightened(0.25), 4, 1))
	parent.add_child(bar)
	return bar

func _panel_style(background: Color, border: Color, radius := 8, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0.0, 2.0)
	return style

func draw_separator(parent: Control, y: float) -> void:
	var line := ColorRect.new()
	line.position = Vector2(10.0, y)
	line.size = Vector2(parent.size.x - 20.0, 1.0)
	line.color = Color(0.45, 0.32, 0.17, 0.36)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _show_toast(message: String) -> void:
	if not is_instance_valid(toast_text):
		return
	toast_text.text = message
	toast_text.modulate.a = 1.0
	toast_timer = 2.2
