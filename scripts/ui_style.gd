class_name RoguelikeUIStyle
extends RefCounted

## Shared Control factories so HUD and the concept gallery keep the same
## dark-bronze panel language without copying StyleBox construction.


static func panel_style(background: Color, border: Color, radius := 8, width := 1, with_shadow := true) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	if with_shadow:
		style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		style.shadow_size = 4
		style.shadow_offset = Vector2(0.0, 2.0)
	return style


static func make_panel(parent: Node, position: Vector2, size: Vector2, background: Color, border: Color, radius: int, width: int) -> Panel:
	var panel := Panel.new()
	panel.position = position
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", panel_style(background, border, radius, width))
	parent.add_child(panel)
	return panel


static func make_label(parent: Node, text: String, position: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func make_progress_bar(parent: Node, position: Vector2, size: Vector2, fill_color: Color, background_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = position
	bar.size = size
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", panel_style(background_color, Color("#3e3022"), 4, 1))
	bar.add_theme_stylebox_override("fill", panel_style(fill_color, fill_color.lightened(0.25), 4, 1))
	parent.add_child(bar)
	return bar
