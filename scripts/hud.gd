extends CanvasLayer
class_name RoguelikeHUD

## Ornate HUD overlay.  All live labels stay procedural; generated frames are
## layered on top so mission text, inventory, skills, and upgrade cards remain
## interactive.

signal character_selected(index: int)
signal skill_pressed(index: int)
signal inventory_used(index: int)
signal upgrade_chosen(kind: String)

const HUD_FRAME: Texture2D = preload("res://assets/runtime/ui/hud-frame-v2-transparent.png")
const GENERATED_HUD_FRAME: Texture2D = preload("res://assets/runtime/ui/hud-frame-v3-generated.png")
const GENERATED_PANEL_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-panel-frame-portrait-v1-generated.png")
const GENERATED_UPGRADE_CARD_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-upgrade-card-frame-v1-generated.png")
const GENERATED_SKILL_FRAME: Texture2D = preload("res://assets/runtime/ui/ui-skill-button-frame-v1-generated.png")

var minimap: RoguelikeMinimap
var toast_text: Label
var mission_text: Label
var stat_summary: Label
var skill_cooldown_text: Label
var status_text: Label
var score_text: Label
var wave_text: Label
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
var _party_selected_styles: Array[StyleBoxFlat] = []
var _party_idle_styles: Array[StyleBoxFlat] = []
var toast_timer := 0.0
var _last_selected_index := -1


func _ready() -> void:
	name = "DungeonHUD"
	layer = 20


func _process(delta: float) -> void:
	if toast_timer <= 0.0 or not is_instance_valid(toast_text):
		return
	toast_timer = maxf(0.0, toast_timer - delta)
	toast_text.modulate.a = clampf(toast_timer * 2.0, 0.0, 1.0)


func build(characters: Array[Dictionary]) -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var ornament := TextureRect.new()
	ornament.name = "RenderedHUDFrame"
	ornament.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ornament.texture = GENERATED_HUD_FRAME if GENERATED_HUD_FRAME != null else HUD_FRAME
	ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ornament.stretch_mode = TextureRect.STRETCH_SCALE
	ornament.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ornament)

	_add_generated_panel_frame(root, "GeneratedLeftPanelFrame", Vector2(8.0, 8.0), Vector2(282.0, 1008.0), 0.48)
	_add_generated_panel_frame(root, "GeneratedMapPanelFrame", Vector2(1195.0, 12.0), Vector2(326.0, 326.0), 0.46)
	_add_generated_panel_frame(root, "GeneratedInventoryPanelFrame", Vector2(1195.0, 500.0), Vector2(326.0, 260.0), 0.42)
	_add_generated_panel_frame(root, "GeneratedSkillPanelFrame", Vector2(1180.0, 780.0), Vector2(341.0, 217.0), 0.44)

	var logo := TextureRect.new()
	logo.name = "GeneratedRogueliteLogo"
	logo.position = Vector2(4.0, 0.0)
	logo.size = Vector2(292.0, 122.0)
	logo.texture = RoguelikeCatalog.load_texture("res://assets/runtime/ui/roguelite-logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)

	_build_left_panel(root, characters)
	_build_right_panel(root)
	_build_upgrade_panel(root)
	_build_run_state_emblems(root)

	toast_text = RoguelikeUIStyle.make_label(root, "", Vector2(518.0, 22.0), Vector2(500.0, 38.0), 19, Color("#fff1bd"))
	toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_text.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.03, 0.025, 0.018, 0.72), Color(0.72, 0.48, 0.18, 0.55), 8, 1))


func configure_minimap(target: Node2D, bounds: Rect2, dungeon = null) -> void:
	if is_instance_valid(minimap) and minimap.has_method("configure"):
		minimap.configure(target, bounds, dungeon)


func set_world_bounds(bounds: Rect2) -> void:
	if is_instance_valid(minimap):
		minimap.world_bounds = bounds


func show_toast(message: String) -> void:
	if not is_instance_valid(toast_text):
		return
	toast_text.text = message
	toast_text.modulate.a = 1.0
	toast_timer = 2.2


func set_status(text: String, color: Color) -> void:
	if not is_instance_valid(status_text):
		return
	status_text.text = text
	status_text.modulate = color


func set_default_status() -> void:
	set_status("WASD 走進大門換房 · Space 攻擊 · Q 技能\n點擊道具使用 · 1 / 2 / 3 切換角色 · Esc 暫停", Color("#c8d6e7"))


func set_upgrade_enabled(enabled: bool) -> void:
	for button in upgrade_buttons:
		button.disabled = not enabled
		button.modulate = Color.WHITE if enabled else Color("#6b675e")


func set_run_state_emblem(victory: bool, defeat: bool) -> void:
	if is_instance_valid(state_backdrop):
		state_backdrop.visible = victory or defeat
	if is_instance_valid(victory_emblem):
		victory_emblem.visible = victory
	if is_instance_valid(defeat_emblem):
		defeat_emblem.visible = defeat


func refresh(state: Dictionary) -> void:
	if party_health_bars.is_empty():
		return
	var player: Node = state.get("player")
	if not is_instance_valid(player):
		return
	var run_time := float(state.get("run_time", 0.0))
	var run_won := bool(state.get("run_won", false))
	var game_over := bool(state.get("game_over", false))
	var paused_by_user := bool(state.get("paused_by_user", false))
	var awaiting_upgrade := bool(state.get("awaiting_upgrade", false))
	var upgrade_claimed := bool(state.get("upgrade_claimed", false))
	var coins := int(state.get("coins", 0))
	var crystals := int(state.get("crystals", 0))
	var kills := int(state.get("kills", 0))
	var loot_collected := int(state.get("loot_collected", 0))
	var loot_total := int(state.get("loot_total", RoguelikeCatalog.WORLD_LOOT.size()))
	var enemy_count := int(state.get("enemy_count", 0))
	var skill_cooldown := float(state.get("skill_cooldown", 0.0))
	var shield_points := float(state.get("shield_points", 0.0))
	var selected_index := int(state.get("selected_index", 0))
	var inventory_charges: Array = state.get("inventory_charges", [])
	var characters: Array = state.get("characters", [])
	var play_area: Rect2 = state.get("play_area", Rect2())
	var room_name := String(state.get("room_name", "地牢"))
	var rooms_visited := int(state.get("rooms_visited", 1))
	var rooms_total := int(state.get("rooms_total", 1))
	var room_kind := String(state.get("room_kind", "combat"))
	var room_cleared := bool(state.get("room_cleared", false))
	var upgrades_picked := int(state.get("upgrades_picked", 0))
	set_world_bounds(play_area)

	var minutes := int(run_time / 60.0)
	var seconds := int(run_time) % 60
	wave_text.text = "%s    %02d:%02d" % [room_name, minutes, seconds]
	score_text.text = "●  %d     ◆  %d     🐾  %d" % [coins, crystals, kills]
	var enemy_goal := "走進發光的門，探索地牢"
	if room_kind == "boss" and not game_over and not run_won:
		enemy_goal = "擊敗暗影君王　剩餘 %d" % enemy_count if enemy_count > 0 else "王座已清空"
	elif not room_cleared and enemy_count > 0:
		enemy_goal = "擊敗此房敵人　剩餘 %d" % enemy_count
	elif room_cleared:
		enemy_goal = "大門已開　走進門廊換房"
	var upgrade_state := "%d/%d" % [upgrades_picked, 3]
	if awaiting_upgrade and not upgrade_claimed:
		upgrade_state = "可選擇"
	mission_text.text = "%s\n探索 %d/%d 房　寶物 %d/%d\n強化 %s" % [enemy_goal, rooms_visited, rooms_total, loot_collected, loot_total, upgrade_state]
	var shield_summary := ""
	if shield_points > 0.0:
		shield_summary = " · 護盾 %d" % int(round(shield_points))
	stat_summary.text = "HP %d　ATK %d\nSPD %d　RANGE %d%s" % [int(player.max_health), int(player.attack_damage), int(player.speed), int(player.attack_reach), shield_summary]
	for index in range(inventory_buttons.size()):
		if index >= inventory_charges.size():
			break
		var charges: int = int(inventory_charges[index])
		inventory_count_labels[index].text = "x%d" % charges
		var usable := charges > 0 and not game_over and not paused_by_user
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
	if selected_index != _last_selected_index:
		_last_selected_index = selected_index
		for index in range(party_cards.size()):
			if index >= _party_selected_styles.size():
				break
			party_cards[index].add_theme_stylebox_override(
				"panel",
				_party_selected_styles[index] if index == selected_index else _party_idle_styles[index]
			)
	for index in range(mini(party_health_bars.size(), characters.size())):
		var data: Dictionary = characters[index]
		party_health_bars[index].max_value = float(data["max_health"])
		party_health_bars[index].value = player.health if index == selected_index else float(data["max_health"])


func _add_generated_panel_frame(parent: Control, node_name: String, position: Vector2, size: Vector2, alpha: float) -> NinePatchRect:
	var frame := NinePatchRect.new()
	frame.name = node_name
	frame.position = position
	frame.size = size
	frame.texture = GENERATED_PANEL_FRAME
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	emblem.texture = RoguelikeCatalog.load_texture(texture_path)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	emblem.modulate = tint
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.z_index = 26
	emblem.visible = false
	root.add_child(emblem)
	return emblem


func _build_left_panel(root: Control, characters: Array[Dictionary]) -> void:
	var panel := RoguelikeUIStyle.make_panel(root, Vector2(8.0, 8.0), Vector2(282.0, 1008.0), Color.TRANSPARENT, Color.TRANSPARENT, 10, 0)
	var subtitle := RoguelikeUIStyle.make_label(panel, "三人遠征隊", Vector2(14.0, 108.0), Vector2(254.0, 18.0), 12, Color("#d8c18b"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for index in range(characters.size()):
		var card := RoguelikeUIStyle.make_panel(panel, Vector2(14.0, 128.0 + index * 88.0), Vector2(254.0, 82.0), Color(0.02, 0.018, 0.014, 0.18), Color(0.64, 0.43, 0.19, 0.24), 7, 1)
		party_cards.append(card)
		var accent: Color = characters[index]["accent"]
		_party_selected_styles.append(RoguelikeUIStyle.panel_style(
			Color(0.28, 0.20, 0.08, 0.28),
			Color(accent.r, accent.g, accent.b, 0.72),
			7,
			2
		))
		_party_idle_styles.append(RoguelikeUIStyle.panel_style(
			Color(0.02, 0.018, 0.014, 0.10),
			Color(0.35, 0.26, 0.15, 0.22),
			7,
			1
		))
		var portrait := TextureRect.new()
		portrait.position = Vector2(7.0, 5.0)
		portrait.size = Vector2(68.0, 68.0)
		portrait.texture = RoguelikeCatalog.portrait_texture(String(characters[index]["id"]))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(portrait)
		RoguelikeUIStyle.make_label(card, "%dP" % (index + 1), Vector2(11.0, 69.0), Vector2(58.0, 15.0), 11, Color("#f0b64b")).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		RoguelikeUIStyle.make_label(card, String(characters[index]["display_name"]), Vector2(82.0, 6.0), Vector2(160.0, 21.0), 15, Color("#f4e6c7"))
		var hp := RoguelikeUIStyle.make_progress_bar(card, Vector2(82.0, 31.0), Vector2(158.0, 12.0), Color("#d95652"), Color("#261514"))
		hp.max_value = float(characters[index]["max_health"])
		hp.value = hp.max_value
		party_health_bars.append(hp)
		var resource := RoguelikeUIStyle.make_progress_bar(card, Vector2(82.0, 49.0), Vector2(158.0, 10.0), Color("#287fc1"), Color("#101b27"))
		resource.max_value = float(characters[index]["resource"])
		resource.value = resource.max_value
		party_resource_bars.append(resource)
		RoguelikeUIStyle.make_label(card, String(characters[index]["archetype"]), Vector2(82.0, 64.0), Vector2(158.0, 17.0), 10, Color("#b0a68f"))
		var character_button := Button.new()
		character_button.name = "SelectCharacter%d" % index
		character_button.position = Vector2.ZERO
		character_button.size = card.size
		character_button.text = ""
		character_button.focus_mode = Control.FOCUS_NONE
		character_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		character_button.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.0, 0.0, 0.0, 0.0), Color.TRANSPARENT, 7, 0))
		character_button.add_theme_stylebox_override("hover", RoguelikeUIStyle.panel_style(Color(1.0, 1.0, 1.0, 0.035), Color.TRANSPARENT, 7, 0))
		character_button.add_theme_stylebox_override("pressed", RoguelikeUIStyle.panel_style(Color(0.8, 0.55, 0.16, 0.10), Color.TRANSPARENT, 7, 0))
		character_button.pressed.connect(character_selected.emit.bind(index))
		card.add_child(character_button)

	var currency_panel := RoguelikeUIStyle.make_panel(panel, Vector2(14.0, 397.0), Vector2(254.0, 61.0), Color.TRANSPARENT, Color.TRANSPARENT, 7, 0)
	score_text = RoguelikeUIStyle.make_label(currency_panel, "", Vector2(8.0, 8.0), Vector2(238.0, 44.0), 17, Color("#f1c35e"))
	score_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var upgrade_panel := RoguelikeUIStyle.make_panel(panel, Vector2(14.0, 465.0), Vector2(254.0, 315.0), Color.TRANSPARENT, Color.TRANSPARENT, 7, 0)
	var upgrade_title := RoguelikeUIStyle.make_label(upgrade_panel, "永久強化", Vector2(8.0, 10.0), Vector2(238.0, 25.0), 17, Color("#f0c878"))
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
		RoguelikeUIStyle.make_label(upgrade_panel, String(row_data[0]), Vector2(20.0, y), Vector2(30.0, 28.0), 20, row_data[3])
		RoguelikeUIStyle.make_label(upgrade_panel, String(row_data[1]), Vector2(55.0, y + 1.0), Vector2(110.0, 26.0), 15, Color("#ded5c0"))
		RoguelikeUIStyle.make_label(upgrade_panel, String(row_data[2]), Vector2(170.0, y + 1.0), Vector2(62.0, 26.0), 14, Color("#f0b64b")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_draw_separator(upgrade_panel, y + 34.0)
	stat_summary = RoguelikeUIStyle.make_label(upgrade_panel, "", Vector2(20.0, 273.0), Vector2(214.0, 38.0), 12, Color("#8fa5b4"))
	stat_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var base_medallion := TextureRect.new()
	base_medallion.name = "GeneratedCatKingdomBase"
	base_medallion.position = Vector2(31.0, 782.0)
	base_medallion.size = Vector2(220.0, 220.0)
	base_medallion.texture = RoguelikeCatalog.load_texture("res://assets/runtime/base/cat-kingdom-medallion.png")
	base_medallion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_medallion.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	base_medallion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	base_medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(base_medallion)
	var base_label := RoguelikeUIStyle.make_label(panel, "喵國基地", Vector2(45.0, 955.0), Vector2(192.0, 37.0), 23, Color("#f3c664"))
	base_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	base_label.add_theme_constant_override("shadow_offset_x", 2)
	base_label.add_theme_constant_override("shadow_offset_y", 2)


func _build_right_panel(root: Control) -> void:
	var right_x := 1195.0
	var map_panel := RoguelikeUIStyle.make_panel(root, Vector2(right_x, 12.0), Vector2(326.0, 326.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	wave_text = RoguelikeUIStyle.make_label(map_panel, "", Vector2(12.0, 9.0), Vector2(302.0, 29.0), 17, Color("#f0c878"))
	wave_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	minimap = RoguelikeMinimap.new()
	minimap.position = Vector2(17.0, 47.0)
	minimap.size = Vector2(292.0, 257.0)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_panel.add_child(minimap)

	var quest_panel := RoguelikeUIStyle.make_panel(root, Vector2(right_x, 350.0), Vector2(326.0, 140.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var quest_title := RoguelikeUIStyle.make_label(quest_panel, "任務", Vector2(12.0, 8.0), Vector2(302.0, 26.0), 18, Color("#f0c878"))
	quest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_text = RoguelikeUIStyle.make_label(quest_panel, "", Vector2(21.0, 39.0), Vector2(286.0, 91.0), 15, Color("#e2d7ba"))
	mission_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var inventory_panel := RoguelikeUIStyle.make_panel(root, Vector2(right_x, 500.0), Vector2(326.0, 260.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var inventory_title := RoguelikeUIStyle.make_label(inventory_panel, "道具與技能", Vector2(12.0, 8.0), Vector2(302.0, 27.0), 17, Color("#f0c878"))
	inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for index in range(8):
		var slot := Button.new()
		slot.name = "InventorySlot%d" % index
		slot.text = ""
		slot.icon = RoguelikeCatalog.item_icon(index)
		slot.expand_icon = true
		slot.position = Vector2(22.0 + float(index % 4) * 72.0, 48.0 + float(index / 4) * 89.0)
		slot.size = Vector2(64.0, 74.0)
		slot.focus_mode = Control.FOCUS_NONE
		slot.tooltip_text = RoguelikeCatalog.inventory_description(index)
		slot.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.02, 0.018, 0.014, 0.28), Color(0.52, 0.37, 0.17, 0.38), 5, 1))
		slot.add_theme_stylebox_override("hover", RoguelikeUIStyle.panel_style(Color(0.16, 0.13, 0.08, 0.58), Color("#d6a34a"), 5, 2))
		slot.pressed.connect(inventory_used.emit.bind(index))
		inventory_panel.add_child(slot)
		inventory_buttons.append(slot)
		var count_label := RoguelikeUIStyle.make_label(slot, "", Vector2(42.0, 52.0), Vector2(18.0, 19.0), 11, Color("#fff0b8"))
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count_label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
		count_label.add_theme_constant_override("outline_size", 3)
		inventory_count_labels.append(count_label)

	var skill_panel := RoguelikeUIStyle.make_panel(root, Vector2(1180.0, 780.0), Vector2(341.0, 217.0), Color.TRANSPARENT, Color.TRANSPARENT, 9, 0)
	var skill_title := RoguelikeUIStyle.make_label(skill_panel, "戰鬥技能", Vector2(12.0, 8.0), Vector2(317.0, 27.0), 18, Color("#f0c878"))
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
		skill.icon = RoguelikeCatalog.skill_icon(index)
		skill.expand_icon = true
		skill.position = skill_position
		skill.size = Vector2(86.0, 86.0)
		skill.focus_mode = Control.FOCUS_NONE
		skill.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.03, 0.025, 0.02, 0.10), Color.TRANSPARENT, 43, 0))
		skill.add_theme_stylebox_override("hover", RoguelikeUIStyle.panel_style(Color(0.25, 0.18, 0.08, 0.30), skill_data[index][0].lightened(0.25), 43, 2))
		skill.pressed.connect(skill_pressed.emit.bind(index))
		skill_panel.add_child(skill)
		skill_buttons.append(skill)
		var key_label := RoguelikeUIStyle.make_label(skill_panel, String(skill_data[index][1]), Vector2(21.0 + index * 103.0, 132.0), Vector2(86.0, 18.0), 11, Color("#c4b695"))
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_cooldown_text = RoguelikeUIStyle.make_label(skill_panel, "", Vector2(12.0, 151.0), Vector2(317.0, 17.0), 11, Color("#f0c878"))
	skill_cooldown_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_text = RoguelikeUIStyle.make_label(skill_panel, "WASD 走進大門換房 · Space 攻擊 · Q 技能\n1 / 2 / 3 切換角色 · G 圖鑑 · Esc 暫停", Vector2(12.0, 173.0), Vector2(317.0, 31.0), 10, Color("#c8d6e7"))
	status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_upgrade_panel(root: Control) -> void:
	var panel := RoguelikeUIStyle.make_panel(root, Vector2(385.0, 680.0), Vector2(760.0, 332.0), Color.TRANSPARENT, Color.TRANSPARENT, 10, 0)
	var title := RoguelikeUIStyle.make_label(panel, "選擇強化", Vector2(10.0, 10.0), Vector2(740.0, 34.0), 21, Color("#f0c878"))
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
		card.add_theme_stylebox_override("normal", RoguelikeUIStyle.panel_style(Color(0.03, 0.025, 0.018, 0.12), Color(0.55, 0.37, 0.16, 0.22), 7, 1))
		card.add_theme_stylebox_override("hover", RoguelikeUIStyle.panel_style(Color(0.25, 0.18, 0.08, 0.38), card_data[index][3], 7, 3))
		card.add_theme_stylebox_override("pressed", RoguelikeUIStyle.panel_style(Color(0.34, 0.25, 0.09, 0.52), card_data[index][3].lightened(0.2), 7, 3))
		card.pressed.connect(upgrade_chosen.emit.bind(String(card_data[index][0])))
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
		card_icon.texture = RoguelikeCatalog.upgrade_icon(index)
		card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		card_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_icon)
		var card_title := RoguelikeUIStyle.make_label(card, String(card_data[index][1]), Vector2(10.0, 150.0), Vector2(210.0, 30.0), 20, Color("#f3ead5"))
		card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var card_description := RoguelikeUIStyle.make_label(card, String(card_data[index][2]), Vector2(10.0, 187.0), Vector2(210.0, 27.0), 16, Color("#efe0bd"))
		card_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		upgrade_buttons.append(card)


func _draw_separator(parent: Control, y: float) -> void:
	var line := ColorRect.new()
	line.position = Vector2(10.0, y)
	line.size = Vector2(parent.size.x - 20.0, 1.0)
	line.color = Color(0.45, 0.32, 0.17, 0.36)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
