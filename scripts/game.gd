extends Node2D

const Arena = preload("res://scripts/arena.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const ConceptGallery = preload("res://scripts/concept_gallery.gd")
const CombatFX = preload("res://scripts/combat_fx.gd")
const FloatingNumber = preload("res://scripts/floating_number.gd")
const EnemyProjectile = preload("res://scripts/enemy_projectile.gd")
const Dungeon = preload("res://scripts/dungeon.gd")

var characters: Array[Dictionary] = RoguelikeCatalog.default_characters()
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
var hud: RoguelikeHUD
var rng := RandomNumberGenerator.new()

var selected_index := 0
var wave := 1
var kills := 0
var coins := RoguelikeCatalog.STARTING_COINS
var crystals := RoguelikeCatalog.STARTING_CRYSTALS
var run_time := 0.0
var wave_timer := 0.0
var game_over := false
var run_won := false
var awaiting_upgrade := false
var paused_by_user := false
var upgrade_claimed := false
var upgrades_picked := 0
var dungeon
var fade_rect: ColorRect
var transition_busy := false
var door_cooldown := 0.0
var locked_door_toast_timer := 0.0
var companion_attack_timer := 0.8
var loot_collected := 0
var skill_cooldown := 0.0
var shield_points := 0.0
var inventory_charges: Array[int] = RoguelikeCatalog.starting_inventory_charges()
var touch_layer: CanvasLayer
var touch_gameplay_controls: Control
var touch_pause_button: Button
var touch_skill_button: Button
var touch_dash_button: Button
var virtual_move_state := {"up": false, "down": false, "left": false, "right": false}
var companion_action_character_id := ""
var companion_action_lock_time := 0.0
var _hud_dirty := true
var _hud_second := -1
var _skill_was_cooling := false


func _ready() -> void:
	_ensure_input_actions()
	rng.seed = 19880830

	dungeon = Dungeon.new()
	arena = Arena.new()
	add_child(arena)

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
	_build_fade_overlay()

	hud = RoguelikeHUD.new()
	hud.character_selected.connect(_select_character)
	hud.skill_pressed.connect(_on_skill_button_pressed)
	hud.inventory_used.connect(_use_inventory_item)
	hud.upgrade_chosen.connect(_apply_upgrade)
	add_child(hud)
	hud.build(characters)
	_build_concept_gallery()
	_load_room("start", "")
	hud.set_upgrade_enabled(false)
	player.set_input_enabled(true)
	hud.set_default_status()
	_mark_hud_dirty()
	_refresh_hud()
	hud.show_toast("擊退守衛後，走進發光的門探索地牢")
	_build_mobile_controls()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-frame="):
			_capture_runtime_frame.call_deferred(argument.trim_prefix("--capture-frame="))
			break


func _capture_runtime_frame(output_path: String) -> void:
	await get_tree().create_timer(0.45).timeout
	_on_player_attack(player.global_position, Vector2.LEFT, player.attack_damage, player.attack_reach)
	await get_tree().create_timer(0.12).timeout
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
	door_cooldown = maxf(0.0, door_cooldown - delta)
	locked_door_toast_timer = maxf(0.0, locked_door_toast_timer - delta)
	player.set_movement_bounds(arena.get_play_area())
	_update_companion(delta)
	_update_world_loot()
	if not game_over and not paused_by_user and not transition_busy:
		if Input.is_action_just_pressed("skill"):
			_cast_skill()
		companion_attack_timer -= delta
		if companion_attack_timer <= 0.0:
			companion_attack_timer = RoguelikeCatalog.COMPANION_ATTACK_INTERVAL
			_companion_attack()

	if game_over or paused_by_user or transition_busy:
		_refresh_hud()
		return

	_apply_contact_damage(delta)
	if is_instance_valid(dungeon) and not dungeon.is_cleared(dungeon.current_id) and enemy_container.get_child_count() == 0:
		_on_room_cleared()
	_check_room_doors()
	_refresh_hud()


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


func _mark_hud_dirty() -> void:
	_hud_dirty = true


func _hud_state() -> Dictionary:
	return {
		"run_time": run_time,
		"wave": wave,
		"run_won": run_won,
		"game_over": game_over,
		"paused_by_user": paused_by_user,
		"awaiting_upgrade": awaiting_upgrade,
		"upgrade_claimed": upgrade_claimed,
		"upgrades_picked": upgrades_picked,
		"coins": coins,
		"crystals": crystals,
		"kills": kills,
		"loot_collected": loot_collected,
		"loot_total": dungeon.loot_total() if is_instance_valid(dungeon) else RoguelikeCatalog.WORLD_LOOT.size(),
		"room_name": String(dungeon.current().get("name", "地牢")) if is_instance_valid(dungeon) else "地牢",
		"room_kind": String(dungeon.current().get("kind", "combat")) if is_instance_valid(dungeon) else "combat",
		"room_cleared": dungeon.is_cleared(dungeon.current_id) if is_instance_valid(dungeon) else false,
		"rooms_visited": dungeon.visited_count() if is_instance_valid(dungeon) else 1,
		"rooms_total": dungeon.room_count() if is_instance_valid(dungeon) else 1,
		"enemy_count": enemy_container.get_child_count() if is_instance_valid(enemy_container) else 0,
		"skill_cooldown": skill_cooldown,
		"shield_points": shield_points,
		"inventory_charges": inventory_charges,
		"selected_index": selected_index,
		"characters": characters,
		"player": player,
		"play_area": arena.get_play_area() if is_instance_valid(arena) else Rect2()
	}


func _refresh_hud() -> void:
	if not is_instance_valid(hud):
		return
	var second := int(run_time)
	var cooling := skill_cooldown > 0.0
	if not _hud_dirty and second == _hud_second and not cooling and not _skill_was_cooling:
		return
	_hud_second = second
	_skill_was_cooling = cooling
	_hud_dirty = false
	hud.refresh(_hud_state())
	_sync_touch_visibility()


func _sync_touch_visibility() -> void:
	if is_instance_valid(touch_gameplay_controls):
		touch_gameplay_controls.visible = not game_over and not paused_by_user and not transition_busy
	if is_instance_valid(touch_pause_button):
		touch_pause_button.visible = not game_over


func _apply_contact_damage(delta: float) -> void:
	var contact_radius_sq := RoguelikeCatalog.CONTACT_RADIUS * RoguelikeCatalog.CONTACT_RADIUS
	for enemy in enemy_container.get_children():
		if is_instance_valid(enemy) and enemy.global_position.distance_squared_to(player.global_position) < contact_radius_sq:
			player.take_damage(RoguelikeCatalog.CONTACT_DAMAGE_PER_SECOND * delta)


func _select_character(index: int) -> void:
	if index < 0 or index >= characters.size() or index == selected_index or game_over:
		return
	selected_index = index
	var old_position := player.global_position
	player.configure(characters[selected_index])
	player.set_movement_bounds(arena.get_play_area())
	if dungeon != null:
		player.set_open_exits(dungeon.open_directions())
	player.global_position = old_position
	_refresh_companion()
	hud.show_toast("切換角色：%s" % characters[selected_index]["display_name"])
	_mark_hud_dirty()
	_refresh_hud()


func _on_skill_button_pressed(index: int) -> void:
	if game_over or paused_by_user or transition_busy:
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
	companion_health_bar.add_theme_stylebox_override("background", RoguelikeUIStyle.panel_style(Color("#160b0c"), Color("#6d4930"), 3, 1))
	companion_health_bar.add_theme_stylebox_override("fill", RoguelikeUIStyle.panel_style(Color("#62c84e"), Color("#a8ed70"), 3, 1))
	companion_anchor.add_child(companion_health_bar)
	_refresh_companion()
	companion_anchor.global_position = player.global_position + RoguelikeCatalog.companion_offset(selected_index)


func _refresh_companion() -> void:
	if not is_instance_valid(companion_sprite):
		return
	var companion_idx := RoguelikeCatalog.companion_index(selected_index)
	var companion_data: Dictionary = characters[companion_idx]
	var companion_id := String(companion_data["id"])
	var texture := RoguelikeCatalog.hero_texture(companion_id)
	companion_sprite.texture = texture
	if texture != null:
		var uniform_scale := RoguelikeCatalog.display_height(companion_id) / float(texture.get_height())
		companion_sprite.scale = Vector2(uniform_scale, uniform_scale)
	if companion_action_character_id != companion_id:
		_configure_companion_action(companion_id)
	companion_name_label.text = "%dP  %s" % [companion_idx + 1, companion_data["display_name"]]
	companion_name_label.position.y = -136.0 if companion_id == "maid" else -120.0
	companion_health_bar.position.y = -112.0 if companion_id == "maid" else -96.0
	companion_health_bar.max_value = float(companion_data["max_health"])
	companion_health_bar.value = companion_health_bar.max_value


func _configure_companion_action(character_id: String) -> void:
	companion_action_character_id = character_id
	companion_action_lock_time = 0.0
	if not is_instance_valid(companion_action_sprite):
		return
	var sheet := RoguelikeCatalog.action_sheet(character_id)
	if not RoguelikeSheetFrames.is_usable_sheet(sheet):
		companion_action_sprite.visible = false
		companion_sprite.visible = true
		return
	companion_action_sprite.sprite_frames = RoguelikeSheetFrames.from_action_sheet(sheet)
	companion_action_sprite.animation = &"idle"
	companion_action_sprite.play()
	var frame_height := float(sheet.get_height()) / 4.0
	var uniform_scale := RoguelikeCatalog.display_height(character_id) / frame_height
	companion_action_sprite.scale = Vector2(uniform_scale, uniform_scale)
	companion_action_sprite.position = Vector2(0.0, -58.0)
	companion_action_sprite.visible = true
	companion_sprite.visible = false


func _update_companion(delta: float) -> void:
	if not is_instance_valid(companion_anchor) or not is_instance_valid(player):
		return
	companion_action_lock_time = maxf(0.0, companion_action_lock_time - delta)
	var desired := player.global_position + RoguelikeCatalog.companion_offset(selected_index)
	var bounds := arena.get_play_area()
	desired.x = clampf(desired.x, bounds.position.x + 70.0, bounds.end.x - 70.0)
	desired.y = clampf(desired.y, bounds.position.y + 76.0, bounds.end.y - 48.0)
	desired.y += sin(run_time * 3.2) * 2.0
	companion_anchor.global_position = companion_anchor.global_position.lerp(desired, clampf(delta * 4.2, 0.0, 1.0))
	var companion_id := String(characters[RoguelikeCatalog.companion_index(selected_index)]["id"])
	var authored_facing_right := RoguelikeCatalog.authored_facing_right(companion_id)
	var faces_right := player.global_position.x > companion_anchor.global_position.x
	companion_sprite.flip_h = (not faces_right) if authored_facing_right else faces_right
	if is_instance_valid(companion_action_sprite):
		companion_action_sprite.flip_h = (not faces_right) if authored_facing_right else faces_right
		if companion_action_lock_time <= 0.0 and companion_action_sprite.sprite_frames != null:
			companion_action_sprite.play(&"idle")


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
	var companion_data: Dictionary = characters[RoguelikeCatalog.companion_index(selected_index)]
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


func _build_fade_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RoomFade"
	layer.layer = 45
	add_child(layer)
	fade_rect = ColorRect.new()
	fade_rect.name = "FadeRect"
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.02, 0.01, 0.03, 1.0)
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade_rect)


func _clear_world_loot() -> void:
	for sprite in world_loot_sprites:
		if is_instance_valid(sprite):
			if sprite.get_parent() != null:
				sprite.get_parent().remove_child(sprite)
			sprite.queue_free()
	world_loot_sprites.clear()


func _spawn_room_loot() -> void:
	_clear_world_loot()
	if not is_instance_valid(dungeon):
		return
	var loot_items: Array = dungeon.current().get("loot", [])
	var bounds := arena.get_play_area()
	for index in range(loot_items.size()):
		if dungeon.is_loot_collected(dungeon.current_id, index):
			continue
		var item: Dictionary = loot_items[index]
		var kind := String(item.get("kind", "gold"))
		var texture := RoguelikeCatalog.loot_texture(kind)
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.name = "RoomLoot%d" % index
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var normalized: Vector2 = item.get("pos", Vector2(0.5, 0.5))
		sprite.position = bounds.position + bounds.size * normalized
		sprite.z_index = 6
		var uniform_scale := RoguelikeCatalog.loot_height(kind) / float(texture.get_height())
		sprite.scale = Vector2(uniform_scale, uniform_scale)
		sprite.set_meta("base_y", sprite.position.y)
		sprite.set_meta("phase", float(index) * 2.1)
		sprite.set_meta("kind", kind)
		sprite.set_meta("loot_index", index)
		sprite.set_meta("room_id", dungeon.current_id)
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
		dungeon.mark_loot_collected(String(sprite.get_meta("room_id", dungeon.current_id)), int(sprite.get_meta("loot_index", 0)))
		loot_collected += 1
		var reward: Dictionary = RoguelikeCatalog.loot_reward(kind)
		coins += int(reward["coins"])
		crystals += int(reward["crystals"])
		_spawn_floating_number(sprite.global_position, String(reward["label"]), reward["color"])
		hud.show_toast(String(reward["toast"]))
		_mark_hud_dirty()


func _spawn_room_enemies(amount: int, boss_room: bool, threat: int) -> void:
	if not is_instance_valid(enemy_container):
		return
	_free_node_children(enemy_container)
	for slot in range(amount):
		var enemy := Enemy.new()
		enemy.setup(slot + threat, player, arena.get_play_area(), boss_room and slot == 0)
		enemy.position = _find_spawn_position(slot, amount)
		enemy.defeated.connect(_on_enemy_defeated)
		enemy.attack_requested.connect(_on_enemy_attack_requested)
		enemy_container.add_child(enemy)
	_mark_hud_dirty()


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
	if game_over or paused_by_user or transition_busy:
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
		hud.show_toast("連擊命中 × %d" % hit_count)


func _cast_skill() -> void:
	if game_over or paused_by_user or transition_busy:
		return
	if skill_cooldown > 0.0:
		hud.show_toast("技能冷卻中 %.1f 秒" % skill_cooldown)
		return
	skill_cooldown = RoguelikeCatalog.SKILL_COOLDOWN
	player.play_action(&"skill", 0.72)
	var character_id := String(characters[selected_index]["id"])
	var skill: Dictionary = RoguelikeCatalog.skill_definition(character_id)
	var skill_reach := float(skill["reach"])
	var directions: Array = skill["directions"]
	for direction in directions:
		_spawn_attack_effect_for_character(character_id, player.global_position, direction.normalized(), skill_reach)
	var hit_count := 0
	var skill_damage := float(characters[selected_index]["attack_damage"]) * float(skill["damage_multiplier"])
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
	hud.show_toast("%s！命中 × %d" % [String(skill["name"]), hit_count])
	_mark_hud_dirty()


func _spawn_attack_effect_for_character(character_id: String, origin: Vector2, direction: Vector2, reach: float) -> void:
	var effect := CombatFX.new()
	effect.setup(RoguelikeCatalog.effect_kind_for(character_id), direction, reach)
	effect.position = origin
	effect_container.add_child(effect)


func _on_enemy_attack_requested(origin: Vector2, _direction: Vector2, damage: float, variant: int) -> void:
	if game_over or paused_by_user or transition_busy or not is_instance_valid(projectile_container):
		return
	var projectile := EnemyProjectile.new()
	projectile.setup(origin, player, variant, damage)
	projectile.hit_target.connect(_on_enemy_projectile_hit)
	projectile_container.add_child(projectile)


func _on_enemy_projectile_hit(damage: float, impact_position: Vector2, variant: int) -> void:
	if game_over or paused_by_user or transition_busy:
		return
	var absorbed := minf(shield_points, damage)
	shield_points -= absorbed
	var remaining_damage := damage - absorbed
	if absorbed > 0.0:
		_spawn_floating_number(impact_position + Vector2(0.0, -42.0), "護盾 -%d" % int(round(absorbed)), Color("#8ae9ff"))
		hud.show_toast("護盾吸收 %d 傷害" % int(round(absorbed)))
		_mark_hud_dirty()
	if remaining_damage > 0.0:
		player.take_damage(remaining_damage)
	var impact_character := "white" if variant == 0 else ("calico" if variant == 1 else "maid")
	_spawn_attack_effect_for_character(impact_character, impact_position, Vector2.RIGHT, 48.0)
	if remaining_damage > 0.0:
		_spawn_floating_number(impact_position + Vector2(0.0, -22.0), "-%d" % int(round(remaining_damage)), Color("#ffb1b6"))


func _clear_enemy_projectiles() -> void:
	_free_node_children(projectile_container)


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
		hud.show_toast("Boss 暗影巨獸已擊破！金幣 +%d" % reward)
	else:
		_spawn_floating_number(enemy.global_position, "+%d" % reward, Color("#ffd76b"))
	coins += reward
	if kills % 4 == 0:
		crystals += 1
	_mark_hud_dirty()


func _on_player_health_changed(_current: float, _maximum: float) -> void:
	_mark_hud_dirty()


func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	awaiting_upgrade = false
	paused_by_user = false
	_clear_enemy_projectiles()
	player.play_action(&"death", 1.25)
	player.set_input_enabled(false)
	hud.set_upgrade_enabled(false)
	hud.set_run_state_emblem(false, true)
	hud.set_status("冒險者倒下了\n按 R 重新開始", Color("#ff9eae"))
	hud.show_toast("地牢吞噬了這次冒險")
	_mark_hud_dirty()


func _restart_run() -> void:
	_clear_enemy_projectiles()
	game_over = false
	run_won = false
	awaiting_upgrade = false
	paused_by_user = false
	wave = 1
	kills = 0
	coins = RoguelikeCatalog.STARTING_COINS
	crystals = RoguelikeCatalog.STARTING_CRYSTALS
	run_time = 0.0
	wave_timer = 0.0
	companion_attack_timer = 0.8
	skill_cooldown = 0.0
	shield_points = 0.0
	inventory_charges = RoguelikeCatalog.starting_inventory_charges()
	upgrade_claimed = false
	upgrades_picked = 0
	hud.set_upgrade_enabled(false)
	hud.set_run_state_emblem(false, false)
	dungeon.reset()
	player.set_input_enabled(true)
	player.restore_full_health()
	_load_room("start", "")
	hud.set_default_status()
	hud.show_toast("新的冒險開始 — 走進大門探索地牢")
	_mark_hud_dirty()


func _apply_upgrade(kind: String) -> void:
	if not awaiting_upgrade or game_over or upgrades_picked >= Dungeon.MAX_UPGRADES:
		return
	var data: Dictionary = characters[selected_index].duplicate()
	match kind:
		"power":
			data["attack_damage"] = float(data["attack_damage"]) * 1.15
			hud.show_toast("爪擊強化：攻擊力 +15%")
		"vitality":
			data["max_health"] = float(data["max_health"]) + 22.0
			hud.show_toast("九命祝福：最大生命 +22")
		"speed":
			data["speed"] = float(data["speed"]) + 18.0
			hud.show_toast("疾風肉球：移動速度 +18")
	characters[selected_index] = data
	var current_position := player.global_position
	player.configure(data)
	player.set_movement_bounds(arena.get_play_area())
	if dungeon != null:
		player.set_open_exits(dungeon.open_directions())
	player.global_position = current_position
	upgrades_picked += 1
	upgrade_claimed = true
	awaiting_upgrade = false
	companion_attack_timer = 0.8
	hud.set_upgrade_enabled(false)
	hud.set_default_status()
	_mark_hud_dirty()


func _offer_upgrade(reason: String) -> void:
	if game_over or run_won or awaiting_upgrade:
		return
	if upgrades_picked >= Dungeon.MAX_UPGRADES:
		return
	awaiting_upgrade = true
	upgrade_claimed = false
	hud.set_upgrade_enabled(true)
	hud.set_status("選擇下方強化，或走進大門繼續", Color("#f0c878"))
	hud.show_toast(reason)
	_mark_hud_dirty()


func _on_room_cleared() -> void:
	if not is_instance_valid(dungeon) or dungeon.is_cleared(dungeon.current_id):
		return
	dungeon.mark_cleared()
	_clear_enemy_projectiles()
	_refresh_room_presentation()
	var room: Dictionary = dungeon.current()
	var kind := String(room.get("kind", "combat"))
	if kind == "boss":
		_finish_run()
		return
	wave = maxi(wave, upgrades_picked + 1)
	hud.show_toast("大門開啟 — 走進門廊前往下一間")
	if bool(room.get("upgrade", false)):
		_offer_upgrade("房間已清除 — 可選強化，或走進大門")
	_mark_hud_dirty()


func _load_room(room_id: String, from_direction: String) -> void:
	if not is_instance_valid(dungeon):
		return
	dungeon.visit(room_id)
	var room: Dictionary = dungeon.current()
	_clear_enemy_projectiles()
	_clear_combat_effects()
	player.set_movement_bounds(arena.get_play_area())
	player.global_position = arena.get_entry_position(from_direction)
	if is_instance_valid(companion_anchor):
		companion_anchor.global_position = player.global_position + RoguelikeCatalog.companion_offset(selected_index)
	var already_cleared: bool = dungeon.is_cleared(room_id)
	var enemy_count := int(room.get("enemies", 0))
	if already_cleared or enemy_count <= 0:
		_free_node_children(enemy_container)
		if enemy_count <= 0:
			dungeon.mark_cleared()
	else:
		_spawn_room_enemies(enemy_count, bool(room.get("boss", false)), int(room.get("threat", 1)))
	_spawn_room_loot()
	_refresh_room_presentation()
	door_cooldown = 0.55
	arena.set_highlighted_door("")
	if String(room.get("kind", "")) == "shrine" and upgrades_picked < Dungeon.MAX_UPGRADES:
		_offer_upgrade("月光神龕：選擇一項強化")
	elif String(room.get("kind", "")) == "treasure":
		hud.show_toast("藏寶庫 — 拾取散落的地牢寶物")
	elif String(room.get("kind", "")) == "boss":
		hud.show_toast("暗影君王佔據了王座之間")
	else:
		hud.show_toast("進入%s" % String(room.get("name", "地牢")))
	_mark_hud_dirty()
	_refresh_hud()


func _refresh_room_presentation() -> void:
	if not is_instance_valid(dungeon) or not is_instance_valid(arena):
		return
	var states: Dictionary = dungeon.door_states()
	arena.present(dungeon.current(), states)
	player.set_open_exits(dungeon.open_directions())
	if is_instance_valid(hud):
		hud.configure_minimap(player, arena.get_play_area(), dungeon)


func _check_room_doors() -> void:
	if not is_instance_valid(dungeon) or not is_instance_valid(player) or not is_instance_valid(arena):
		return
	if door_cooldown > 0.0:
		return
	var states: Dictionary = dungeon.door_states()
	var nearest_dir := ""
	for direction in states.keys():
		var door_rect := arena.get_door_rect(String(direction))
		if door_rect.has_point(player.global_position):
			nearest_dir = String(direction)
			break
	arena.set_highlighted_door(nearest_dir)
	if nearest_dir.is_empty():
		return
	var state: Dictionary = states[nearest_dir]
	if bool(state.get("open", false)):
		_request_room_transition(String(state.get("dest", "")), nearest_dir)
	elif locked_door_toast_timer <= 0.0:
		locked_door_toast_timer = 1.6
		hud.show_toast("大門上鎖 — 先擊敗此房敵人")


func _request_room_transition(dest_id: String, used_direction: String) -> void:
	if dest_id.is_empty() or transition_busy or game_over:
		return
	transition_busy = true
	awaiting_upgrade = false
	hud.set_upgrade_enabled(false)
	hud.set_default_status()
	_transition_to_room(dest_id, used_direction)


func _transition_to_room(dest_id: String, used_direction: String) -> void:
	player.set_input_enabled(false)
	if is_instance_valid(fade_rect):
		var fade_out := create_tween()
		fade_out.tween_property(fade_rect, "modulate:a", 1.0, 0.16)
		await fade_out.finished
	_load_room(dest_id, Dungeon.opposite(used_direction))
	if is_instance_valid(fade_rect):
		var fade_in := create_tween()
		fade_in.tween_property(fade_rect, "modulate:a", 0.0, 0.20)
		await fade_in.finished
	if not game_over:
		player.set_input_enabled(not paused_by_user)
	transition_busy = false


func _clear_combat_effects() -> void:
	_free_node_children(effect_container)


func _free_node_children(node: Node) -> void:
	if not is_instance_valid(node):
		return
	for child in node.get_children():
		if not is_instance_valid(child):
			continue
		node.remove_child(child)
		child.queue_free()


func _finish_run() -> void:
	if game_over:
		return
	run_won = true
	game_over = true
	awaiting_upgrade = false
	_clear_enemy_projectiles()
	player.play_action(&"victory", 1.1)
	player.set_input_enabled(false)
	hud.set_upgrade_enabled(false)
	hud.set_run_state_emblem(true, false)
	hud.set_status("地牢攻略成功！\n按 R 再來一局", Color("#ffe29a"))
	hud.show_toast("喵國遠征隊征服了地牢！")
	_mark_hud_dirty()


func _toggle_pause() -> void:
	if game_over or transition_busy:
		return
	paused_by_user = not paused_by_user
	if paused_by_user:
		_clear_enemy_projectiles()
	player.set_input_enabled(not paused_by_user)
	if paused_by_user:
		hud.set_status("遊戲暫停\n按 Esc 繼續", Color("#f0c878"))
		hud.show_toast("遊戲已暫停")
	else:
		hud.set_default_status()
		hud.show_toast("繼續冒險")
	_mark_hud_dirty()


func _use_inventory_item(index: int) -> void:
	if index < 0 or index >= inventory_charges.size() or game_over or paused_by_user or transition_busy:
		return
	if inventory_charges[index] <= 0:
		hud.show_toast("這個道具已用完")
		return
	inventory_charges[index] -= 1
	match index:
		0:
			coins += 35
			hud.show_toast("拾金袋：金幣 +35")
		1:
			crystals += 18
			hud.show_toast("青晶碎片：紫晶 +18")
		2:
			skill_cooldown = 0.0
			hud.show_toast("紫晶核心：技能立即就緒")
		3:
			player.speed += 26.0
			characters[selected_index]["speed"] = player.speed
			hud.show_toast("月桂葉：移動速度 +26")
		4:
			player.restore_health(45.0)
			hud.show_toast("治療藥水：恢復生命")
		5:
			player.attack_damage += 8.0
			characters[selected_index]["attack_damage"] = player.attack_damage
			hud.show_toast("肉球徽章：攻擊力 +8")
		6:
			player.attack_damage += 12.0
			characters[selected_index]["attack_damage"] = player.attack_damage
			hud.show_toast("銀刃：攻擊力 +12")
		7:
			shield_points += 60.0
			hud.show_toast("守護盾牌：護盾 +60")
	_mark_hud_dirty()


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
	dpad.add_theme_stylebox_override("panel", RoguelikeUIStyle.panel_style(Color(0.02, 0.018, 0.014, 0.40), Color(0.62, 0.43, 0.20, 0.55), 18, 1))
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

	var dpad_hint := RoguelikeUIStyle.make_label(dpad, "觸控移動", Vector2(66.0, 191.0), Vector2(88.0, 17.0), 10, Color("#c8b58e"))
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
	button.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.04, 0.03, 0.02, 0.70), Color(0.70, 0.49, 0.22, 0.82), 10, 2))
	button.add_theme_stylebox_override("hover", RoguelikeUIStyle.panel_style(Color(0.20, 0.13, 0.06, 0.82), Color("#efbe5d"), 10, 2))
	button.add_theme_stylebox_override("pressed", RoguelikeUIStyle.panel_style(Color(0.38, 0.24, 0.08, 0.94), Color("#ffe09b"), 10, 3))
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
	if is_instance_valid(player) and not game_over and not paused_by_user and not transition_busy:
		player.perform_attack()


func _touch_skill() -> void:
	if is_instance_valid(player) and not game_over and not paused_by_user and not transition_busy:
		_cast_skill()


func _touch_dash() -> void:
	if is_instance_valid(player) and not game_over and not paused_by_user and not transition_busy:
		player.perform_dash()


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
