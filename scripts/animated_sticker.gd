extends TextureRect
## Plays a generated sprite sheet using imported Godot textures.

var _frames: Array[AtlasTexture] = []
var _fps := 12.0
var _elapsed := 0.0
var _frame_index := 0

func setup_sticker(sticker_key: String, fallback: Texture2D = null) -> void:
	texture = fallback
	_frames.clear()
	set_process(false)
	if sticker_key.is_empty():
		return
	var metadata_path := "res://assets/stickers/animated/%s.json" % sticker_key
	var sheet_path := "res://assets/stickers/animated/%s.png" % sticker_key
	if not FileAccess.file_exists(metadata_path):
		return
	var file := FileAccess.open(metadata_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var frame_width := int(parsed.get("frame_width", 256))
	var frame_height := int(parsed.get("frame_height", 256))
	var columns := int(parsed.get("columns", 1))
	var frame_count := int(parsed.get("frame_count", 1))
	if frame_width <= 0 or frame_height <= 0 or columns <= 0 or frame_count <= 1:
		return
	_fps = clampf(float(parsed.get("fps", 12.0)), 1.0, 30.0)
	var sheet := load(sheet_path) as Texture2D
	if sheet == null:
		return
	var sheet_size := sheet.get_size()
	var rows := int(ceil(float(frame_count) / float(columns)))
	if sheet_size.x < columns * frame_width or sheet_size.y < rows * frame_height:
		return
	for index in range(frame_count):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2((index % columns) * frame_width, int(index / columns) * frame_height, frame_width, frame_height)
		_frames.append(frame)
	_frame_index = 0
	_elapsed = 0.0
	texture = _frames[0]
	set_process(true)

func _process(delta: float) -> void:
	if _frames.size() < 2:
		set_process(false)
		return
	_elapsed += delta
	var frame_duration := 1.0 / _fps
	if _elapsed >= frame_duration:
		var steps := int(_elapsed / frame_duration)
		_elapsed = fmod(_elapsed, frame_duration)
		_frame_index = (_frame_index + steps) % _frames.size()
		texture = _frames[_frame_index]
