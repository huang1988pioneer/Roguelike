class_name RoguelikeSheetFrames
extends RefCounted

## Builds SpriteFrames from the generated 4×4 action / special sheets.

const ACTION_RATES := {
	"idle": 6.0,
	"walk": 10.0,
	"attack": 12.0,
	"skill": 10.0,
	"hurt": 8.0
}
const ACTION_ROWS := {
	"idle": 0,
	"walk": 1,
	"attack": 2,
	"skill": 2,
	"hurt": 3
}
const SPECIAL_RATES := {
	"dash": 12.0,
	"skill": 10.0,
	"death": 5.0,
	"victory": 6.0
}
const SPECIAL_ROWS := {
	"dash": 0,
	"skill": 1,
	"death": 2,
	"victory": 3
}


static func is_usable_sheet(sheet: Texture2D) -> bool:
	return sheet != null and sheet.get_width() >= 4 and sheet.get_height() >= 4


static func from_action_sheet(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	if not is_usable_sheet(sheet):
		return frames
	for animation_name in ACTION_RATES:
		add_grid_row(
			frames,
			String(animation_name),
			sheet,
			int(ACTION_ROWS[animation_name]),
			float(ACTION_RATES[animation_name]),
			animation_name == "idle" or animation_name == "walk"
		)
	return frames


static func add_grid_row(
		frames: SpriteFrames,
		animation_name: String,
		sheet: Texture2D,
		row_index: int,
		speed: float,
		looping: bool
	) -> void:
	if not frames.has_animation(animation_name):
		frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, looping)
	var frame_width := float(sheet.get_width()) / 4.0
	var frame_height := float(sheet.get_height()) / 4.0
	for column in range(4):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(float(column) * frame_width, float(row_index) * frame_height, frame_width, frame_height)
		frames.add_frame(animation_name, frame)
