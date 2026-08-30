extends CanvasLayer
class_name RoguelikeConceptGallery

## A pauseable in-game viewer for the high-resolution art-direction boards.
## The boards are deliberately kept separate from runtime sprites: this viewer
## makes the generated visual target available inside the Godot prototype while
## leaving the playable vertical slice lightweight.

signal opened
signal closed

const BOARD_DATA := [
	{
		"title": "戰鬥主畫面",
		"path": "res://assets/concepts/gameplay-screen-v1.png",
		"description": "16:9 戰鬥構圖、光源、角色層級與資訊密度的視覺錨點。"
	},
	{
		"title": "地牢與道具",
		"path": "res://assets/concepts/environment-props-board-v1.png",
		"description": "地板、牆體、房間模組、寶箱、祭壇、陷阱與拾取物方向。"
	},
	{
		"title": "UI 元件",
		"path": "res://assets/concepts/ui-kit-board-v1.png",
		"description": "派對狀態、地圖、任務、背包、技能、強化卡與血條框體。"
	},
	{
		"title": "特效與拾取物",
		"path": "res://assets/concepts/combat-effects-items-board-v1.png",
		"description": "金色爪擊、紫色法術、冰晶、受擊回饋、武器與能力圖示。"
	},
	{
		"title": "敵人與 Boss",
		"path": "res://assets/concepts/enemy-roster-board-v1.png",
		"description": "敵人輪廓、動作姿態、尺寸層級與 Boss 戰視覺方向。"
	}
]

var _root: Control
var _preview: TextureRect
var _title_label: Label
var _description_label: Label
var _close_button: Button
var _board_buttons: Array[Button] = []
var _selected_index := 0
var _is_open := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_viewer()
	_root.visible = false

func is_open() -> bool:
	return _is_open

func open_gallery(index := 0) -> void:
	_is_open = true
	_root.visible = true
	_select_board(index)
	opened.emit()
	_close_button.grab_focus()

func close_gallery() -> void:
	if not _is_open:
		return
	_is_open = false
	_root.visible = false
	closed.emit()

func toggle_gallery() -> void:
	if _is_open:
		close_gallery()
	else:
		open_gallery()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_G:
				close_gallery()
			KEY_LEFT:
				_select_board(_selected_index - 1)
			KEY_RIGHT:
				_select_board(_selected_index + 1)
			_:
				return
		get_viewport().set_input_as_handled()

func _build_viewer() -> void:
	_root = Control.new()
	_root.name = "ConceptGallery"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.008, 0.012, 0.024, 0.97)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(backdrop)

	var window := PanelContainer.new()
	window.name = "Window"
	window.anchor_left = 0.035
	window.anchor_top = 0.035
	window.anchor_right = 0.965
	window.anchor_bottom = 0.965
	window.add_theme_stylebox_override("panel", _panel_style(Color("#101827"), Color("#5272a8"), 2, 12))
	_root.add_child(window)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	window.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0.0, 34.0)
	column.add_child(header)
	_title_label = Label.new()
	_title_label.text = "美術概念圖鑑"
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color("#f6d58b"))
	header.add_child(_title_label)
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	var hint := Label.new()
	hint.text = "← → 切換素材板"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("#91a9cf"))
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(hint)
	_close_button = Button.new()
	_close_button.text = "進入可玩模式  [Esc]"
	_close_button.custom_minimum_size = Vector2(158.0, 30.0)
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.add_theme_font_size_override("font_size", 13)
	_close_button.add_theme_stylebox_override("normal", _panel_style(Color("#182642"), Color("#46658f"), 1, 6))
	_close_button.add_theme_stylebox_override("hover", _panel_style(Color("#234267"), Color("#65e1ee"), 1, 6))
	_close_button.pressed.connect(close_gallery)
	header.add_child(_close_button)

	var preview_frame := PanelContainer.new()
	preview_frame.name = "PreviewFrame"
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.add_theme_stylebox_override("panel", _panel_style(Color("#050912"), Color("#304b79"), 1, 8))
	column.add_child(preview_frame)
	_preview = TextureRect.new()
	_preview.name = "Preview"
	_preview.custom_minimum_size = Vector2(0.0, 360.0)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_child(_preview)

	_description_label = Label.new()
	_description_label.custom_minimum_size = Vector2(0.0, 26.0)
	_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_description_label.add_theme_font_size_override("font_size", 14)
	_description_label.add_theme_color_override("font_color", Color("#c4d4ee"))
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_description_label)

	var tabs := HBoxContainer.new()
	tabs.name = "BoardTabs"
	tabs.add_theme_constant_override("separation", 7)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	for index in range(BOARD_DATA.size()):
		var board_button := Button.new()
		board_button.text = String(BOARD_DATA[index]["title"])
		board_button.custom_minimum_size = Vector2(0.0, 34.0)
		board_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		board_button.focus_mode = Control.FOCUS_ALL
		board_button.add_theme_font_size_override("font_size", 13)
		board_button.add_theme_stylebox_override("normal", _panel_style(Color("#121d31"), Color("#344e7c"), 1, 5))
		board_button.add_theme_stylebox_override("hover", _panel_style(Color("#203b5e"), Color("#65e1ee"), 1, 5))
		board_button.add_theme_stylebox_override("pressed", _panel_style(Color("#3a2f1b"), Color("#f0b94b"), 1, 5))
		board_button.pressed.connect(_select_board.bind(index))
		tabs.add_child(board_button)
		_board_buttons.append(board_button)

	var footer := Label.new()
	footer.text = "概念板為高解析度方向參考；正式使用前請拆成透明 PNG 並在 Godot 調整 pivot／filter。"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("#6f86ab"))
	column.add_child(footer)

func _select_board(index: int) -> void:
	_selected_index = posmod(index, BOARD_DATA.size())
	var data: Dictionary = BOARD_DATA[_selected_index]
	var texture := load(String(data["path"])) as Texture2D
	if texture == null:
		_preview.texture = null
		_description_label.text = "找不到素材：%s" % data["path"]
		return
	_preview.texture = texture
	_title_label.text = "美術概念圖鑑  ·  %s" % data["title"]
	_description_label.text = String(data["description"])
	for button_index in range(_board_buttons.size()):
		_board_buttons[button_index].modulate = Color.WHITE if button_index == _selected_index else Color("#8fa4c6")

func _panel_style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	return style
