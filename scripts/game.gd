extends Node2D

const Arena = preload("res://scripts/arena.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const ConceptGallery = preload("res://scripts/concept_gallery.gd")
const SHOW_LATEST_ART_ON_START := true

var characters: Array[Dictionary] = [
	{
		"id": "calico",
		"display_name": "三花貓",
		"archetype": "敏捷近戰",
		"speed": 255.0,
		"max_health": 92.0,
		"attack_damage": 24.0,
		"attack_reach": 94.0
	},
	{
		"id": "white",
		"display_name": "白貓",
		"archetype": "坦克／輔助",
		"speed": 190.0,
		"max_health": 142.0,
		"attack_damage": 31.0,
		"attack_reach": 88.0
	},
	{
		"id": "maid",
		"display_name": "藍髮女僕",
		"archetype": "遠程／冰系",
		"speed": 220.0,
		"max_health": 108.0,
		"attack_damage": 19.0,
		"attack_reach": 156.0
	}
]

var arena: RoguelikeArena
var player: RoguelikePlayer
var enemy_container: Node2D
var rng := RandomNumberGenerator.new()
var selected_index := 0
var wave := 1
var kills := 0
var wave_timer := 0.0
var toast_timer := 0.0
var game_over := false
var concept_gallery: RoguelikeConceptGallery

var health_bar: ProgressBar
var health_text: Label
var character_text: Label
var wave_text: Label
var score_text: Label
var status_text: Label
var toast_text: Label
var selection_buttons: Array[Button] = []

func _ready() -> void:
	_ensure_input_actions()
	rng.seed = 19880830

	arena = Arena.new()
	add_child(arena)

	enemy_container = Node2D.new()
	enemy_container.name = "Enemies"
	enemy_container.z_index = 4
	add_child(enemy_container)

	player = Player.new()
	player.name = "Player"
	player.position = get_viewport_rect().size * 0.5
	player.configure(characters[selected_index])
	player.attack_started.connect(_on_player_attack)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	add_child(player)

	_build_hud()
	_build_concept_gallery()
	_spawn_wave(6)
	_update_hud()
	_show_toast("選擇角色，穿過房間並擊退敵人")
	if SHOW_LATEST_ART_ON_START:
		# Let the first frame finish building before pausing on the latest visual
		# target. Esc closes it and returns to the playable prototype.
		call_deferred("_open_concept_gallery")

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if is_instance_valid(toast_text):
			toast_text.modulate.a = clampf(toast_timer * 2.0, 0.0, 1.0)

	if game_over:
		_update_hud()
		return

	# Contact damage is intentionally forgiving; the player's brief invulnerability
	# window prevents a whole group from draining health in one frame.
	for enemy in enemy_container.get_children():
		if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) < 34.0:
			player.take_damage(12.0 * delta)

	if enemy_container.get_child_count() == 0:
		if wave_timer <= 0.0:
			wave_timer = 1.25
		else:
			wave_timer -= delta
			if wave_timer <= 0.0:
				wave += 1
				_spawn_wave(5 + wave * 2)
				_show_toast("第 %d 波來襲" % wave)
	else:
		wave_timer = 0.0

	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(concept_gallery) and concept_gallery.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G:
			_open_concept_gallery()
		elif event.keycode == KEY_1:
			_select_character(0)
		elif event.keycode == KEY_2:
			_select_character(1)
		elif event.keycode == KEY_3:
			_select_character(2)
		elif event.keycode == KEY_R and game_over:
			_restart_run()

func _build_concept_gallery() -> void:
	concept_gallery = ConceptGallery.new()
	concept_gallery.name = "ConceptGallery"
	concept_gallery.opened.connect(_on_concept_gallery_opened)
	concept_gallery.closed.connect(_on_concept_gallery_closed)
	add_child(concept_gallery)

func _open_concept_gallery() -> void:
	if not is_instance_valid(concept_gallery):
		return
	concept_gallery.open_gallery()

func _on_concept_gallery_opened() -> void:
	get_tree().paused = true

func _on_concept_gallery_closed() -> void:
	get_tree().paused = false

func _ensure_input_actions() -> void:
	var action_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"attack": [KEY_SPACE, KEY_ENTER]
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
	player.global_position = old_position
	_update_button_states()
	_show_toast("已切換：%s" % characters[selected_index]["display_name"])

func _spawn_wave(amount: int) -> void:
	for child in enemy_container.get_children():
		child.queue_free()
	for slot in range(amount):
		var enemy := Enemy.new()
		enemy.setup(slot + wave, player)
		enemy.position = _find_spawn_position(slot, amount)
		enemy.defeated.connect(_on_enemy_defeated)
		enemy_container.add_child(enemy)

func _find_spawn_position(slot: int, amount: int) -> Vector2:
	var viewport_size := get_viewport_rect().size
	var center := viewport_size * 0.5
	var angle := (TAU * float(slot) / float(maxi(1, amount))) + rng.randf_range(-0.22, 0.22)
	var distance := rng.randf_range(250.0, 330.0)
	var position := center + Vector2(cos(angle), sin(angle)) * distance
	position.x = clampf(position.x, 70.0, viewport_size.x - 70.0)
	position.y = clampf(position.y, 126.0, viewport_size.y - 70.0)
	return position

func _on_player_attack(origin: Vector2, direction: Vector2, damage: float, reach: float) -> void:
	if game_over:
		return
	var hit_count := 0
	for enemy in enemy_container.get_children():
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - origin
		if offset.length() <= reach and (offset.length_squared() == 0.0 or direction.dot(offset.normalized()) > -0.2):
			enemy.hit(damage, direction)
			hit_count += 1
	if hit_count > 0:
		_show_toast("命中 %d" % hit_count)

func _on_enemy_defeated(_enemy: RoguelikeEnemy) -> void:
	kills += 1

func _on_player_health_changed(_current: float, _maximum: float) -> void:
	_update_hud()

func _on_player_died() -> void:
	game_over = true
	status_text.text = "倒下了 — 按 R 重新開始"
	status_text.modulate = Color("#ff9eae")
	_show_toast("冒險暫停")

func _restart_run() -> void:
	game_over = false
	wave = 1
	kills = 0
	wave_timer = 0.0
	player.global_position = get_viewport_rect().size * 0.5
	player.restore_full_health()
	_spawn_wave(6)
	status_text.text = "WASD／方向鍵移動 · Space 攻擊\nG 開啟美術概念圖鑑"
	status_text.modulate = Color("#b9c8e8")
	_show_toast("新的冒險開始")

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var header := Panel.new()
	header.position = Vector2(24.0, 20.0)
	header.size = Vector2(430.0, 142.0)
	header.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.065, 0.13, 0.94), Color("#385584")))
	root.add_child(header)

	var title := Label.new()
	title.text = "ROGUELIKE  //  PLAYER LAB"
	title.position = Vector2(18.0, 12.0)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#eaf3ff"))
	header.add_child(title)

	character_text = Label.new()
	character_text.position = Vector2(19.0, 43.0)
	character_text.add_theme_font_size_override("font_size", 17)
	character_text.add_theme_color_override("font_color", Color("#65e1ee"))
	header.add_child(character_text)

	health_bar = ProgressBar.new()
	health_bar.position = Vector2(19.0, 75.0)
	health_bar.size = Vector2(270.0, 18.0)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("background", _panel_style(Color("#1d2540"), Color("#344a76")))
	health_bar.add_theme_stylebox_override("fill", _panel_style(Color("#e05b79"), Color("#ff9eae")))
	header.add_child(health_bar)

	health_text = Label.new()
	health_text.position = Vector2(300.0, 73.0)
	health_text.add_theme_font_size_override("font_size", 14)
	health_text.add_theme_color_override("font_color", Color("#ffd9df"))
	header.add_child(health_text)

	wave_text = Label.new()
	wave_text.position = Vector2(19.0, 105.0)
	wave_text.add_theme_font_size_override("font_size", 14)
	wave_text.add_theme_color_override("font_color", Color("#b9c8e8"))
	header.add_child(wave_text)

	score_text = Label.new()
	score_text.position = Vector2(180.0, 105.0)
	score_text.add_theme_font_size_override("font_size", 14)
	score_text.add_theme_color_override("font_color", Color("#ffd27e"))
	header.add_child(score_text)

	var help_panel := Panel.new()
	help_panel.position = Vector2(840.0, 20.0)
	help_panel.size = Vector2(288.0, 92.0)
	help_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.065, 0.13, 0.9), Color("#385584")))
	root.add_child(help_panel)
	status_text = Label.new()
	status_text.text = "WASD／方向鍵移動 · Space 攻擊\nG 開啟美術概念圖鑑"
	status_text.position = Vector2(14.0, 14.0)
	status_text.add_theme_font_size_override("font_size", 14)
	status_text.add_theme_color_override("font_color", Color("#b9c8e8"))
	status_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_text.size = Vector2(260.0, 62.0)
	help_panel.add_child(status_text)

	var select_panel := Panel.new()
	select_panel.position = Vector2(24.0, 620.0)
	select_panel.size = Vector2(760.0, 76.0)
	select_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.065, 0.13, 0.94), Color("#385584")))
	root.add_child(select_panel)
	var select_label := Label.new()
	select_label.text = "PLAYERS"
	select_label.position = Vector2(16.0, 8.0)
	select_label.add_theme_font_size_override("font_size", 12)
	select_label.add_theme_color_override("font_color", Color("#758bb7"))
	select_panel.add_child(select_label)
	var buttons := HBoxContainer.new()
	buttons.position = Vector2(14.0, 28.0)
	buttons.size = Vector2(730.0, 42.0)
	buttons.add_theme_constant_override("separation", 10)
	select_panel.add_child(buttons)
	for index in range(characters.size()):
		var button := Button.new()
		button.text = "%d  %s" % [index + 1, characters[index]["display_name"]]
		button.custom_minimum_size = Vector2(220.0, 38.0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_color_override("font_color", Color("#c9d8f5"))
		button.add_theme_color_override("font_hover_color", Color("#ffffff"))
		button.add_theme_color_override("font_pressed_color", Color("#ffffff"))
		button.add_theme_stylebox_override("normal", _panel_style(Color("#121a31"), Color("#273b65")))
		button.add_theme_stylebox_override("hover", _panel_style(Color("#1a2b4d"), Color("#56c9e1")))
		button.add_theme_stylebox_override("pressed", _panel_style(Color("#21415f"), Color("#65e1ee")))
		button.pressed.connect(_select_character.bind(index))
		buttons.add_child(button)
		selection_buttons.append(button)

	toast_text = Label.new()
	toast_text.position = Vector2(380.0, 126.0)
	toast_text.size = Vector2(392.0, 36.0)
	toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_text.add_theme_font_size_override("font_size", 16)
	toast_text.add_theme_color_override("font_color", Color("#d9faff"))
	root.add_child(toast_text)
	_update_button_states()

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	return style

func _update_hud() -> void:
	if not is_instance_valid(player) or not is_instance_valid(health_bar):
		return
	character_text.text = "%s  ·  %s" % [player.display_name, player.archetype]
	health_bar.max_value = player.max_health
	health_bar.value = player.health
	health_text.text = "%d / %d" % [int(player.health), int(player.max_health)]
	wave_text.text = "WAVE %02d   ENEMIES %02d" % [wave, enemy_container.get_child_count()]
	score_text.text = "SHARDS %04d" % kills
	_update_button_states()

func _update_button_states() -> void:
	for index in range(selection_buttons.size()):
		var button := selection_buttons[index]
		button.modulate = Color("#ffffff") if index == selected_index else Color("#9eacc9")

func _show_toast(message: String) -> void:
	if not is_instance_valid(toast_text):
		return
	toast_text.text = message
	toast_text.modulate.a = 1.0
	toast_timer = 2.0
