extends SceneTree

func _initialize() -> void:
	var scripts := [
		"res://scripts/game.gd",
		"res://scripts/cloud_account.gd",
		"res://scripts/validate_levels.gd"
	]
	for path in scripts:
		var resource = ResourceLoader.load(path)
		if resource == null:
			push_error("GDScript failed to load: " + path)
			quit(1)
			return
	var safe_icon := Image.new()
	var safe_icon_error := safe_icon.load("res://assets/icons/app_icon_safe.png")
	if safe_icon_error != OK or safe_icon.get_width() != 512 or safe_icon.get_height() != 512:
		push_error("Adaptive-safe Android launcher icon is missing or invalid.")
		quit(1)
		return

	var bundle_file := FileAccess.open("res://assets/stickers/premium_stickers.json", FileAccess.READ)
	if bundle_file == null:
		push_error("Premium sticker catalog is missing.")
		quit(1)
		return
	var bundle: Variant = JSON.parse_string(bundle_file.get_as_text())
	if typeof(bundle) != TYPE_DICTIONARY or bundle.size() != 50:
		push_error("Expected exactly 50 premium stickers in the catalog.")
		quit(1)
		return

	var animated_script := ResourceLoader.load("res://scripts/animated_sticker.gd") as Script
	if animated_script == null:
		push_error("Animated sticker controller failed to load.")
		quit(1)
		return
	for sticker_key in bundle.keys():
		var metadata_path := "res://assets/stickers/animated/%s.json" % str(sticker_key)
		var metadata_file := FileAccess.open(metadata_path, FileAccess.READ)
		if metadata_file == null:
			push_error("Sticker metadata missing: " + str(sticker_key))
			quit(1)
			return
		var metadata: Variant = JSON.parse_string(metadata_file.get_as_text())
		if typeof(metadata) != TYPE_DICTIONARY:
			push_error("Invalid sticker metadata: " + str(sticker_key))
			quit(1)
			return
		var animated := animated_script.new() as TextureRect
		animated.call("setup_sticker", str(sticker_key), null)
		var frames: Array = animated.get("_frames")
		var expected_frames := int(metadata.get("frame_count", 0))
		if frames.size() != expected_frames or frames.size() < 2:
			push_error("Animated sticker failed to load frames: " + str(sticker_key))
			quit(1)
			return
		var first_frame := animated.texture as AtlasTexture
		var first_region := first_frame.region
		animated.call("_process", 1.0 / maxf(float(metadata.get("fps", 12.0)), 1.0) + 0.02)
		var next_frame := animated.texture as AtlasTexture
		if next_frame == null or next_frame.region == first_region:
			push_error("Animated sticker frame did not advance: " + str(sticker_key))
			quit(1)
			return
		animated.free()

	print("Baladi scripts passed; all 50 premium stickers loaded and advanced to a second frame.")
	quit(0)
