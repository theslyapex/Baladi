extends Control

signal closed

const DATA_PATH := "res://data/proverbs/proverbs.json"
const GOLD := Color("#efcb78")
const CREAM := Color("#fff4df")
const MUTED := Color("#a9c3b8")
const TEAL := Color("#55c6b5")
const PANEL := Color("#153a34")
const PANEL_ALT := Color("#1d4b41")
const CHAPTER_NAMES := [
	"آغاز دانایی", "گنجینه سخن", "راه و رسم زندگی", "تجربه و خرد", "زبان و رفتار",
	"کار و کوشش", "آدم‌ها و روابط", "فرصت و انتخاب", "رازهای زندگی", "استاد ضرب‌المثل‌ها"
]

var proverbs: Array = []
var completed_levels: Array[int] = []
var current_level := 1
var selected_letters: Array[String] = []
var selected_tile_indices: Array[int] = []
var selected_answer_positions: Array[int] = []
var proverb_revealed_positions: Dictionary = {}
var letter_buttons: Array[Button] = []
var body_box: VBoxContainer
var answer_label: Label
var clue_label: Label
var extra_hint_label: Label
var status_label: Label
var check_button: Button
var next_button: Button
var hint_button: Button
var undo_button: Button
var clear_answer_button: Button
var current_answer_panel: PanelContainer
var current_proverb: Dictionary = {}
var current_letter_pool: Array[String] = []
var hint_visible := false
var showing_level_map := true
var cloud_sync_in_progress := false
var cloud_sync_pending := false
var coin_balance_label: Label
var proverb_hint_button: Button
var proverb_hint_in_progress := false
var proverb_coin_balance := -1
var proverb_revealed_tiles: Array[int] = []
var level_map_scroll: ScrollContainer
var map_touch_active := false
var map_touch_scrolling := false
var map_touch_start := Vector2.ZERO
var map_touch_scroll_start := 0
var map_touch_scroll: ScrollContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	theme = preload("res://assets/theme/baladi_theme.tres")
	_load_proverbs()
	_load_progress()
	_build_shell()
	_show_level_map()
	_sync_progress_from_cloud()

func _load_proverbs() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("Proverb puzzle data is missing.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary and parsed.get("proverbs") is Array:
		proverbs = parsed["proverbs"]
	if proverbs.size() != 100:
		push_error("Proverb puzzle pack must contain exactly 100 levels.")

func _save_path() -> String:
	var player_key := str(CloudAccount.user_id) if CloudAccount.is_authenticated() else "guest"
	return "user://baladi_proverbs_%s.cfg" % player_key

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_save_path()) != OK:
		return
	var saved = cfg.get_value("proverbs", "completed_levels", [])
	if saved is Array:
		for item in saved:
			var level_id := int(item)
			if level_id >= 1 and level_id <= 100 and not completed_levels.has(level_id):
				completed_levels.append(level_id)
	completed_levels.sort()

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("proverbs", "completed_levels", completed_levels)
	cfg.set_value("proverbs", "updated_at", Time.get_unix_time_from_system())
	cfg.save(_save_path())

func _merge_completed_levels(values: Array) -> bool:
	var changed := false
	for item in values:
		var level_id := int(item)
		if level_id >= 1 and level_id <= 100 and not completed_levels.has(level_id):
			completed_levels.append(level_id)
			changed = true
	if changed:
		completed_levels.sort()
	return changed

func _sync_progress_from_cloud() -> void:
	if not CloudAccount.is_authenticated():
		return
	var result: Dictionary = await CloudAccount.get_proverb_progress()
	if not result.get("ok", false):
		push_warning("Proverb cloud progress could not be loaded: " + str(result.get("error", "unknown error")))
		return
	var changed := _merge_completed_levels(result.get("completed_levels", []))
	if changed:
		_save_progress()
	if showing_level_map:
		_show_level_map()
	_sync_progress_to_cloud()

func _sync_progress_to_cloud() -> void:
	if not CloudAccount.is_authenticated():
		return
	cloud_sync_pending = true
	if cloud_sync_in_progress:
		return
	cloud_sync_in_progress = true
	while cloud_sync_pending:
		cloud_sync_pending = false
		var result: Dictionary = await CloudAccount.save_proverb_progress(completed_levels.duplicate())
		if not result.get("ok", false):
			push_warning("Proverb cloud progress could not be saved: " + str(result.get("error", "unknown error")))
			break
		var server_levels: Array = result.get("completed_levels", [])
		if _merge_completed_levels(server_levels):
			_save_progress()
	cloud_sync_in_progress = false

func _unlocked_level() -> int:
	# All 100 proverb puzzles are available from the beginning.
	return 100

func _build_shell() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#081b19")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var ambient := TextureRect.new()
	ambient.texture = load("res://assets/backgrounds/ambient.svg")
	ambient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ambient.stretch_mode = TextureRect.STRETCH_SCALE
	ambient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ambient.modulate = Color(0.65, 0.85, 0.78, 0.22)
	ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ambient)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 13)
	margin.add_theme_constant_override("margin_right", 13)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 10)
	margin.add_child(shell)

	var header := _panel(Color("#a9823f"))
	header.custom_minimum_size.y = 68
	shell.add_child(header)
	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 9)
	header.add_child(header_row)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	header_row.add_child(title_box)
	var title := Label.new()
	title.text = "گنجینه ضرب‌المثل‌ها"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", GOLD)
	title_box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "۱۰۰ مرحله برای ساخت ضرب‌المثل‌های فارسی"
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", MUTED)
	title_box.add_child(subtitle)

	var close_button := _make_icon_button("", "icons8_proverb_close", "https://img.icons8.com/3d-fluency/96/close-window.png", Color("#5b3935"))
	close_button.custom_minimum_size = Vector2(54, 50)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.text = ""
	close_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.pressed.connect(func(): closed.emit())
	header_row.add_child(close_button)

	level_map_scroll = ScrollContainer.new()
	level_map_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	level_map_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_map_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	level_map_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	level_map_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	level_map_scroll.follow_focus = false
	shell.add_child(level_map_scroll)
	body_box = VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 12)
	level_map_scroll.add_child(body_box)

func _panel(border_color: Color = TEAL) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0, 0, 0, 0.24)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 11
	style.content_margin_bottom = 11
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_button(label_text: String, color: Color, min_height: float = 48.0) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_pressed_color", CREAM)
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.border_color = color.lightened(0.18)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(14)
	normal.shadow_color = Color(0, 0, 0, 0.2)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 2)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.12)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.12)
	button.add_theme_stylebox_override("pressed", pressed)
	return button

func _make_icon_button(label_text: String, cache_name: String, icon_url: String, color: Color) -> Button:
	var button := _make_button(label_text, color, 48)
	_set_icon(button, cache_name, icon_url, 30)
	return button

func _set_icon(button: Button, cache_name: String, icon_url: String, max_width: int = 30) -> void:
	if not is_instance_valid(button):
		return
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", max_width)
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached := Image.new()
		if cached.load(cache_path) == OK:
			button.icon = ImageTexture.create_from_image(cached)
			return
	var request := HTTPRequest.new()
	request.timeout = 12.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, bytes: PackedByteArray):
		if response_code == 200 and is_instance_valid(button):
			var image := Image.new()
			if image.load_png_from_buffer(bytes) == OK:
				button.icon = ImageTexture.create_from_image(image)
				var cache := FileAccess.open(cache_path, FileAccess.WRITE)
				if cache != null:
					cache.store_buffer(bytes)
		request.queue_free()
	)
	if request.request(icon_url) != OK:
		request.queue_free()

func _clear_body() -> void:
	for child in body_box.get_children():
		child.queue_free()

func _show_level_map() -> void:
	showing_level_map = true
	_clear_body()
	var done_count := completed_levels.size()
	var unlocked := _unlocked_level()
	var summary := _panel(GOLD)
	body_box.add_child(summary)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 7)
	summary.add_child(summary_box)
	var summary_title := Label.new()
	summary_title.text = "مسیر حکمت"
	summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_title.add_theme_font_size_override("font_size", 22)
	summary_title.add_theme_color_override("font_color", GOLD)
	summary_box.add_child(summary_title)
	var summary_text := Label.new()
	summary_text.text = "%d از ۱۰۰ ضرب‌المثل کشف شده" % done_count
	summary_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_text.add_theme_color_override("font_color", CREAM)
	summary_box.add_child(summary_text)
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = 100
	progress.value = done_count
	progress.show_percentage = false
	progress.custom_minimum_size.y = 12
	summary_box.add_child(progress)
	var intro := Label.new()
	intro.text = "هر کدام از ۱۰۰ ضرب‌المثل را به انتخاب خودت حل کن و برای هر پاسخ درست ۳۵۰ امتیاز تجربه بگیر."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", MUTED)
	summary_box.add_child(intro)

	for chapter in range(10):
		var first_level := chapter * 10 + 1
		var chapter_panel := _panel(Color("#947b4a"))
		body_box.add_child(chapter_panel)
		var chapter_box := VBoxContainer.new()
		chapter_box.add_theme_constant_override("separation", 8)
		chapter_panel.add_child(chapter_box)
		var chapter_title := Label.new()
		chapter_title.text = "فصل %02d  ·  %s" % [chapter + 1, CHAPTER_NAMES[chapter]]
		chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chapter_title.add_theme_font_size_override("font_size", 16)
		chapter_title.add_theme_color_override("font_color", GOLD)
		chapter_box.add_child(chapter_title)
		var chapter_done := 0
		for level_id in range(first_level, first_level + 10):
			if completed_levels.has(level_id):
				chapter_done += 1
		var chapter_progress := ProgressBar.new()
		chapter_progress.min_value = 0
		chapter_progress.max_value = 10
		chapter_progress.value = chapter_done
		chapter_progress.show_percentage = false
		chapter_progress.custom_minimum_size.y = 7
		chapter_box.add_child(chapter_progress)
		var chapter_grid := GridContainer.new()
		chapter_grid.columns = 5
		chapter_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chapter_grid.add_theme_constant_override("h_separation", 7)
		chapter_grid.add_theme_constant_override("v_separation", 7)
		chapter_box.add_child(chapter_grid)
		for level_id in range(first_level, first_level + 10):
			var is_done := completed_levels.has(level_id)
			var stage := Button.new()
			stage.custom_minimum_size = Vector2(0, 52)
			stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stage.text = "%02d" % level_id
			stage.add_theme_font_size_override("font_size", 14)
			stage.add_theme_color_override("font_color", GOLD if is_done else CREAM)
			stage.disabled = is_done
			if is_done:
				stage.tooltip_text = "این ضرب‌المثل را قبلاً پیدا کرده‌ای"
				_set_icon(stage, "icons8_proverb_completed_medal", "https://img.icons8.com/3d-fluency/96/medal.png", 25)
				stage.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				stage.add_theme_constant_override("h_separation", 3)
			var stage_style := StyleBoxFlat.new()
			stage_style.bg_color = Color("#285e4d") if is_done else Color("#1b5146")
			stage_style.border_color = GOLD if is_done else TEAL
			stage_style.set_border_width_all(2)
			stage_style.set_corner_radius_all(13)
			stage.add_theme_stylebox_override("normal", stage_style)
			stage.add_theme_stylebox_override("disabled", stage_style)
			var stage_hover := stage_style.duplicate()
			stage_hover.bg_color = stage_style.bg_color.lightened(0.12)
			stage.add_theme_stylebox_override("hover", stage_hover)
			if not is_done:
				stage.pressed.connect(_show_puzzle.bind(level_id))
			chapter_grid.add_child(stage)

	var back := _make_icon_button("بازگشت به نقشه مراحل", "icons8_proverb_back_map", "https://img.icons8.com/3d-fluency/96/home.png", Color("#28564a"))
	back.pressed.connect(func(): closed.emit())
	body_box.add_child(back)

func _find_scroll_container_at(node: Node, point: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	if node is ScrollContainer:
		var candidate := node as ScrollContainer
		if candidate.is_visible_in_tree() and candidate.get_global_rect().has_point(point):
			best = candidate
	for child in node.get_children():
		var found := _find_scroll_container_at(child, point)
		if found != null:
			if best == null or found.get_global_rect().get_area() < best.get_global_rect().get_area():
				best = found
	return best

func _input(event: InputEvent) -> void:
	# لمس و کشیدن انگشت را در نقشه و صفحه هر مرحله به اسکرول محتوای ضرب‌المثل متصل کن.
	if level_map_scroll == null or not is_instance_valid(level_map_scroll):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			map_touch_active = level_map_scroll.get_global_rect().has_point(event.position)
			map_touch_scrolling = false
			map_touch_start = event.position
			map_touch_scroll_start = level_map_scroll.scroll_vertical if map_touch_active else 0
		else:
			if map_touch_scrolling:
				get_viewport().set_input_as_handled()
			map_touch_active = false
			map_touch_scrolling = false
	elif event is InputEventScreenDrag and map_touch_active:
		var drag: Vector2 = event.position - map_touch_start
		if not map_touch_scrolling and absf(drag.y) >= 4.0 and absf(drag.y) > absf(drag.x) * 1.05:
			map_touch_scrolling = true
		if map_touch_scrolling:
			var scroll_bar := level_map_scroll.get_v_scroll_bar()
			var max_scroll := maxi(0, int(round(scroll_bar.max_value - scroll_bar.page)))
			var scroll_distance := int(round(drag.y * 1.8))
			level_map_scroll.scroll_vertical = clampi(map_touch_scroll_start - scroll_distance, 0, max_scroll)
			get_viewport().set_input_as_handled()
			return

func _clean_proverb(text_value: String) -> String:
	return text_value.replace("‌", "").strip_edges()

func _show_puzzle(level_id: int) -> void:
	if level_id < 1 or level_id > proverbs.size() or completed_levels.has(level_id):
		return
	showing_level_map = false
	current_level = level_id
	current_proverb = proverbs[level_id - 1]
	selected_letters.clear()
	selected_tile_indices.clear()
	selected_answer_positions.clear()
	letter_buttons.clear()
	proverb_revealed_tiles.clear()
	proverb_revealed_positions.clear()
	hint_visible = false
	_clear_body()

	var progress_panel := _panel(GOLD)
	body_box.add_child(progress_panel)
	var progress_box := VBoxContainer.new()
	progress_box.add_theme_constant_override("separation", 6)
	progress_panel.add_child(progress_box)
	var level_title := Label.new()
	level_title.text = "مرحله %d از ۱۰۰" % level_id
	level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_title.add_theme_font_size_override("font_size", 20)
	level_title.add_theme_color_override("font_color", GOLD)
	progress_box.add_child(level_title)
	var level_progress := ProgressBar.new()
	level_progress.min_value = 0
	level_progress.max_value = 100
	level_progress.value = completed_levels.size()
	level_progress.show_percentage = false
	level_progress.custom_minimum_size.y = 9
	progress_box.add_child(level_progress)
	var clue_title := Label.new()
	clue_title.text = "ضرب‌المثل را از روی حروف بساز"
	clue_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clue_title.add_theme_font_size_override("font_size", 15)
	clue_title.add_theme_color_override("font_color", CREAM)
	body_box.add_child(clue_title)

	current_answer_panel = _panel(TEAL)
	body_box.add_child(current_answer_panel)
	var answer_box := VBoxContainer.new()
	answer_box.add_theme_constant_override("separation", 8)
	current_answer_panel.add_child(answer_box)
	var answer_caption := Label.new()
	answer_caption.text = "پاسخ تو"
	answer_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer_caption.add_theme_font_size_override("font_size", 12)
	answer_caption.add_theme_color_override("font_color", MUTED)
	answer_box.add_child(answer_caption)
	answer_label = Label.new()
	answer_label.text = _answer_preview()
	answer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	answer_label.add_theme_font_size_override("font_size", 22)
	answer_label.add_theme_color_override("font_color", GOLD)
	answer_label.custom_minimum_size.y = 64
	answer_box.add_child(answer_label)

	var meaning_panel := _panel(Color("#68a98c"))
	body_box.add_child(meaning_panel)
	var meaning_box := VBoxContainer.new()
	meaning_box.add_theme_constant_override("separation", 6)
	meaning_panel.add_child(meaning_box)
	var meaning_title := Label.new()
	meaning_title.text = "معنی و کاربرد ضرب‌المثل"
	meaning_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning_title.add_theme_font_size_override("font_size", 15)
	meaning_title.add_theme_color_override("font_color", GOLD)
	meaning_box.add_child(meaning_title)
	clue_label = Label.new()
	clue_label.text = str(current_proverb.get("hint", ""))
	clue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clue_label.add_theme_font_size_override("font_size", 14)
	clue_label.add_theme_color_override("font_color", CREAM)
	clue_label.visible = true
	meaning_box.add_child(clue_label)
	var meaning_note := Label.new()
	meaning_note.text = "به موقعیت‌های واقعی زندگی فکر کن که این مفهوم در آن‌ها دیده می‌شود؛ پاسخ را از روی معنی حدس بزن."
	meaning_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meaning_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning_note.add_theme_font_size_override("font_size", 11)
	meaning_note.add_theme_color_override("font_color", MUTED)
	meaning_box.add_child(meaning_note)
	extra_hint_label = Label.new()
	extra_hint_label.text = ""
	extra_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	extra_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	extra_hint_label.add_theme_font_size_override("font_size", 13)
	extra_hint_label.add_theme_color_override("font_color", GOLD)
	extra_hint_label.visible = false
	meaning_box.add_child(extra_hint_label)

	status_label = Label.new()
	status_label.text = "حروف را به ترتیب انتخاب کن."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", MUTED)
	body_box.add_child(status_label)

	var clean_text := _clean_proverb(str(current_proverb.get("text", ""))).replace(" ", "")
	current_letter_pool.clear()
	for i in range(clean_text.length()):
		current_letter_pool.append(clean_text.substr(i, 1))
	var shuffled := current_letter_pool.duplicate()
	shuffled.shuffle()
	var letters_panel := _panel(Color("#6d8d79"))
	body_box.add_child(letters_panel)
	var letters_box := VBoxContainer.new()
	letters_box.add_theme_constant_override("separation", 8)
	letters_panel.add_child(letters_box)
	var letters_title := Label.new()
	letters_title.text = "حروف درهم‌ریخته"
	letters_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters_title.add_theme_color_override("font_color", GOLD)
	letters_title.add_theme_font_size_override("font_size", 14)
	letters_box.add_child(letters_title)
	var letters_grid := GridContainer.new()
	letters_grid.columns = 7
	letters_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	letters_grid.add_theme_constant_override("h_separation", 5)
	letters_grid.add_theme_constant_override("v_separation", 6)
	letters_box.add_child(letters_grid)
	for i in range(shuffled.size()):
		var letter_button := Button.new()
		letter_button.text = shuffled[i]
		letter_button.custom_minimum_size = Vector2(0, 43)
		letter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		letter_button.add_theme_font_size_override("font_size", 20)
		letter_button.add_theme_color_override("font_color", CREAM)
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color("#27634f")
		tile_style.border_color = Color("#76b89a")
		tile_style.set_border_width_all(1)
		tile_style.set_corner_radius_all(10)
		letter_button.add_theme_stylebox_override("normal", tile_style)
		var tile_hover := tile_style.duplicate()
		tile_hover.bg_color = Color("#347b61")
		letter_button.add_theme_stylebox_override("hover", tile_hover)
		var tile_disabled := tile_style.duplicate()
		tile_disabled.bg_color = Color("#142d28")
		tile_disabled.border_color = Color("#29443d")
		letter_button.add_theme_stylebox_override("disabled", tile_disabled)
		letter_button.pressed.connect(_on_letter_pressed.bind(i, shuffled[i]))
		letter_buttons.append(letter_button)
		letters_grid.add_child(letter_button)

	var purchase_panel := _panel(GOLD)
	body_box.add_child(purchase_panel)
	var purchase_box := VBoxContainer.new()
	purchase_box.add_theme_constant_override("separation", 7)
	purchase_panel.add_child(purchase_box)
	var purchase_title := Label.new()
	purchase_title.text = "راهنمای ویژه"
	purchase_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	purchase_title.add_theme_font_size_override("font_size", 15)
	purchase_title.add_theme_color_override("font_color", GOLD)
	purchase_box.add_child(purchase_title)
	var purchase_note := Label.new()
	purchase_note.text = "با پرداخت ۱۹۵ سکه، یک حرف تصادفی از حروف پاسخ برایت مشخص می‌شود."
	purchase_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	purchase_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	purchase_note.add_theme_font_size_override("font_size", 12)
	purchase_note.add_theme_color_override("font_color", MUTED)
	purchase_box.add_child(purchase_note)
	proverb_hint_button = _make_icon_button("کشف یک حرف تصادفی · ۱۹۵ سکه", "icons8_proverb_coin_hint", "https://img.icons8.com/3d-fluency/96/coins.png", Color("#725a2d"))
	proverb_hint_button.pressed.connect(_buy_proverb_letter_hint)
	purchase_box.add_child(proverb_hint_button)
	coin_balance_label = Label.new()
	coin_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_balance_label.add_theme_font_size_override("font_size", 12)
	coin_balance_label.add_theme_color_override("font_color", GOLD)
	purchase_box.add_child(coin_balance_label)
	_refresh_proverb_coin_balance()

	var actions := GridContainer.new()
	actions.columns = 2
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	body_box.add_child(actions)
	hint_button = _make_icon_button("راهنما", "icons8_proverb_hint", "https://img.icons8.com/3d-fluency/96/idea.png", Color("#725a2d"))
	hint_button.pressed.connect(_toggle_hint)
	actions.add_child(hint_button)
	undo_button = _make_icon_button("حذف حرف آخر", "icons8_proverb_undo", "https://img.icons8.com/3d-fluency/96/undo.png", Color("#38566b"))
	undo_button.pressed.connect(_undo_letter)
	actions.add_child(undo_button)
	clear_answer_button = _make_icon_button("پاک‌کردن پاسخ", "icons8_proverb_clear", "https://img.icons8.com/3d-fluency/96/eraser.png", Color("#65413c"))
	clear_answer_button.pressed.connect(_clear_answer)
	actions.add_child(clear_answer_button)
	check_button = _make_icon_button("بررسی پاسخ", "icons8_proverb_check", "https://img.icons8.com/3d-fluency/96/checkmark.png", Color("#1c765d"))
	check_button.disabled = true
	check_button.pressed.connect(_check_answer)
	actions.add_child(check_button)

	next_button = _make_icon_button("مرحله بعد", "icons8_proverb_next", "https://img.icons8.com/3d-fluency/96/fast-forward.png", Color("#1c765d"))
	next_button.visible = false
	next_button.pressed.connect(func():
		if current_level < 100:
			_show_puzzle(current_level + 1)
		else:
			_show_level_map()
	)
	body_box.add_child(next_button)

	var map_back := _make_icon_button("فهرست ۱۰۰ مرحله", "icons8_proverb_level_map", "https://img.icons8.com/3d-fluency/96/list.png", Color("#28564a"))
	map_back.pressed.connect(_show_level_map)
	body_box.add_child(map_back)

func _answer_preview() -> String:
	var text_value := _clean_proverb(str(current_proverb.get("text", "")))
	var words := text_value.split(" ", false)
	var parts: Array[String] = []
	var answer_position := 0
	for word in words:
		var piece := ""
		for _i in range(word.length()):
			if proverb_revealed_positions.has(answer_position):
				piece += str(proverb_revealed_positions[answer_position])
			else:
				var selected_index := selected_answer_positions.find(answer_position)
				piece += selected_letters[selected_index] if selected_index >= 0 else "◦"
			answer_position += 1
		parts.append(piece)
	return "   ".join(parts)

func _filled_answer_count() -> int:
	return selected_letters.size() + proverb_revealed_positions.size()

func _answer_is_complete() -> bool:
	return _filled_answer_count() >= current_letter_pool.size()

func _next_empty_answer_position() -> int:
	for position in range(current_letter_pool.size()):
		if not proverb_revealed_positions.has(position) and not selected_answer_positions.has(position):
			return position
	return -1

func _on_letter_pressed(tile_index: int, letter: String) -> void:
	if _answer_is_complete() or tile_index < 0 or tile_index >= letter_buttons.size():
		return
	var answer_position := _next_empty_answer_position()
	if answer_position < 0:
		return
	selected_letters.append(letter)
	selected_tile_indices.append(tile_index)
	selected_answer_positions.append(answer_position)
	letter_buttons[tile_index].disabled = true
	answer_label.text = _answer_preview()
	check_button.disabled = not _answer_is_complete()
	status_label.text = "ادامه بده، حروف را به ترتیب بچین."
	status_label.add_theme_color_override("font_color", MUTED)

func _undo_letter() -> void:
	if selected_tile_indices.is_empty():
		return
	var last_index: int = selected_tile_indices.pop_back()
	selected_letters.pop_back()
	selected_answer_positions.pop_back()
	letter_buttons[last_index].disabled = false
	answer_label.text = _answer_preview()
	check_button.disabled = not _answer_is_complete()
	status_label.text = "آخرین حرف برداشته شد."
	status_label.add_theme_color_override("font_color", MUTED)

func _clear_answer() -> void:
	for tile_index in selected_tile_indices:
		if tile_index >= 0 and tile_index < letter_buttons.size():
			letter_buttons[tile_index].disabled = false
	selected_tile_indices.clear()
	selected_letters.clear()
	selected_answer_positions.clear()
	answer_label.text = _answer_preview()
	check_button.disabled = not _answer_is_complete()
	status_label.text = "پاسخ پاک شد. دوباره تلاش کن."
	status_label.add_theme_color_override("font_color", MUTED)

func _toggle_hint() -> void:
	hint_visible = not hint_visible
	extra_hint_label.visible = hint_visible
	if hint_visible:
		extra_hint_label.text = _build_extra_hint()
		status_label.text = "راهنمای تکمیلی باز شد؛ به مثال و مفهوم آن دقت کن."
	else:
		status_label.text = "راهنمای تکمیلی بسته شد."

func _build_extra_hint() -> String:
	var meaning := str(current_proverb.get("hint", "")).strip_edges()
	var example := "مثال: موقعیتی را در نظر بگیر که این مفهوم در آن اتفاق می‌افتد؛ ببین کدام عبارت، همین پیام را کوتاه و کنایه‌آمیز بیان می‌کند."
	if meaning.contains("ظاهر") or meaning.contains("قضاوت"):
		example = "مثال: ممکن است چیزی در نگاه اول ارزشمند یا درست به نظر برسد، اما وقتی آن را دقیق بررسی می‌کنی واقعیت متفاوتی ببینی."
	elif meaning.contains("فرصت") or meaning.contains("زمان") or meaning.contains("دیر"):
		example = "مثال: وقتی شرایط برای انجام کاری مناسب است، عقب انداختن آن ممکن است باعث از دست رفتن فرصت شود."
	elif meaning.contains("حرف") or meaning.contains("گفتار") or meaning.contains("سکوت"):
		example = "مثال: در یک گفت‌وگو، گاهی یک جمله نسنجیده دردسر درست می‌کند و گاهی سکوت یا انتخاب واژه درست بهترین واکنش است."
	elif meaning.contains("تلاش") or meaning.contains("تمرین") or meaning.contains("کار"):
		example = "مثال: کسی که بدون تمرین و اقدام فقط درباره موفقیت حرف می‌زند، به نتیجه نمی‌رسد؛ پیشرفت به عمل پیوسته نیاز دارد."
	elif meaning.contains("مشکل") or meaning.contains("گرفتار") or meaning.contains("ضرر"):
		example = "مثال: وقتی با یک تصمیم عجولانه می‌خواهی از دردسر بیرون بیایی اما مسئله بزرگ‌تری می‌سازی، مفهوم این ضرب‌المثل به کار می‌آید."
	elif meaning.contains("دیگران") or meaning.contains("آدم‌ها") or meaning.contains("مردم"):
		example = "مثال: در رابطه با دیگران، رفتار و انتخاب هر فرد می‌تواند پیامدهایی داشته باشد که دوباره به خودش یا اطرافیانش برمی‌گردد."
	return "راهنمای تکمیلی:\n%s\n\n%s\n\nبه جای حدس زدن از روی یک حرف، مفهوم مثال را با پیام اصلی ضرب‌المثل تطبیق بده." % [meaning, example]


func _refresh_proverb_coin_balance() -> void:
	var target_label := coin_balance_label
	var target_button := proverb_hint_button
	if not CloudAccount.is_authenticated():
		proverb_coin_balance = -1
		if is_instance_valid(target_label):
			target_label.text = "برای خرید راهنما وارد حساب کاربری شو."
		if is_instance_valid(target_button):
			target_button.disabled = true
		return
	if is_instance_valid(target_label):
		target_label.text = "در حال دریافت موجودی سکه..."
	var result: Dictionary = await CloudAccount.api("summary")
	if not is_instance_valid(target_label) or not is_instance_valid(target_button):
		return
	if not result.get("ok", false):
		target_label.text = "موجودی سکه دریافت نشد؛ اتصال را بررسی کن."
		target_button.disabled = true
		return
	proverb_coin_balance = int(result.get("profile", {}).get("coins", 0))
	target_label.text = "موجودی فعلی: %d سکه" % proverb_coin_balance
	target_button.disabled = proverb_coin_balance < 195 or proverb_hint_in_progress

func _buy_proverb_letter_hint() -> void:
	if proverb_hint_in_progress:
		return
	if not CloudAccount.is_authenticated():
		status_label.text = "برای خرید راهنما ابتدا وارد حساب کاربری شو."
		status_label.add_theme_color_override("font_color", Color("#f08c80"))
		return
	var available_positions: Array[int] = []
	for position in range(current_letter_pool.size()):
		if not proverb_revealed_positions.has(position) and not selected_answer_positions.has(position):
			available_positions.append(position)
	if available_positions.is_empty():
		status_label.text = "همه حروف این مرحله قبلاً با راهنما مشخص شده‌اند."
		status_label.add_theme_color_override("font_color", GOLD)
		proverb_hint_button.disabled = true
		return
	var requested_level := current_level
	var chosen_position: int = available_positions.pick_random()
	var chosen_letter := current_letter_pool[chosen_position]
	var chosen_index := -1
	for i in range(letter_buttons.size()):
		if not letter_buttons[i].disabled and letter_buttons[i].text == chosen_letter:
			chosen_index = i
			break
	if chosen_index < 0:
		status_label.text = "حرف مناسب برای این جایگاه پیدا نشد؛ دوباره تلاش کن."
		status_label.add_theme_color_override("font_color", Color("#f08c80"))
		return
	var requested_button: Button = letter_buttons[chosen_index]
	var requested_status: Label = status_label
	var requested_coin_label: Label = coin_balance_label
	var requested_hint_button: Button = proverb_hint_button
	proverb_hint_in_progress = true
	requested_hint_button.disabled = true
	requested_hint_button.text = "در حال خرید راهنما..."
	var result: Dictionary = await CloudAccount.buy_proverb_letter_hint(requested_level, chosen_letter)
	proverb_hint_in_progress = false
	if current_level != requested_level or not is_instance_valid(requested_button) or not is_instance_valid(requested_status):
		return
	if not result.get("ok", false):
		requested_status.text = str(result.get("error", "خرید راهنما انجام نشد."))
		requested_status.add_theme_color_override("font_color", Color("#f08c80"))
		if is_instance_valid(requested_hint_button):
			requested_hint_button.text = "کشف یک حرف تصادفی · ۱۹۵ سکه"
		await _refresh_proverb_coin_balance()
		return
	proverb_coin_balance = int(result.get("coins", proverb_coin_balance - 195))
	if is_instance_valid(requested_coin_label):
		requested_coin_label.text = "موجودی فعلی: %d سکه" % proverb_coin_balance
	proverb_revealed_tiles.append(chosen_index)
	proverb_revealed_positions[chosen_position] = chosen_letter
	requested_button.disabled = true
	requested_button.modulate = Color("#ffe08a")
	answer_label.text = _answer_preview()
	check_button.disabled = not _answer_is_complete()
	var reveal_tween := create_tween()
	reveal_tween.tween_property(requested_button, "scale", Vector2(1.25, 1.25), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal_tween.tween_property(requested_button, "scale", Vector2.ONE, 0.22)
	requested_status.text = "حرف «%s» در جایگاه %d پاسخ قرار دارد · ۱۹۵ سکه کسر شد." % [chosen_letter, chosen_position + 1]
	requested_status.add_theme_color_override("font_color", GOLD)
	if is_instance_valid(requested_hint_button):
		requested_hint_button.text = "کشف یک حرف تصادفی · ۱۹۵ سکه"
		requested_hint_button.disabled = proverb_coin_balance < 195 or _answer_is_complete()

func _check_answer() -> void:
	if not _answer_is_complete():
		return
	var answer := ""
	for position in range(current_letter_pool.size()):
		if proverb_revealed_positions.has(position):
			answer += str(proverb_revealed_positions[position])
		else:
			var selected_index := selected_answer_positions.find(position)
			if selected_index < 0:
				return
			answer += selected_letters[selected_index]
	var target := _clean_proverb(str(current_proverb.get("text", ""))).replace(" ", "")
	if answer == target:
		var game_root := get_parent()
		var reward_xp := 0
		if not completed_levels.has(current_level):
			if CloudAccount.is_authenticated():
				var reward_result: Dictionary = await CloudAccount.complete_proverb(current_level)
				if not reward_result.get("ok", false):
					status_label.text = "پاسخ درست است، اما ثبت پاداش انجام نشد. اتصال اینترنت را بررسی کن و دوباره بزن."
					status_label.add_theme_color_override("font_color", Color("#f08c80"))
					return
				reward_xp = int(reward_result.get("xp_awarded", 0))
				var cloud_profile: Dictionary = reward_result.get("profile", {})
				if game_root != null and game_root.has_method("_apply_cloud_profile") and not cloud_profile.is_empty():
					game_root.call("_apply_cloud_profile", cloud_profile)
			else:
				reward_xp = 350
				if game_root != null and game_root.has_method("_add_local_experience"):
					game_root.call("_add_local_experience", reward_xp)
			completed_levels.append(current_level)
			completed_levels.sort()
			_save_progress()
			_sync_progress_to_cloud()
			status_label.text = "آفرین! ضرب‌المثل را درست ساختی.  +%d XP" % reward_xp
		else:
			status_label.text = "این ضرب‌المثل قبلاً تکمیل شده است."
		status_label.add_theme_color_override("font_color", GOLD)
		if game_root != null and game_root.has_method("_play_praise_voice"):
			game_root.call("_play_praise_voice")
		for button in letter_buttons:
			button.disabled = true
		check_button.disabled = true
		hint_button.disabled = true
		undo_button.disabled = true
		clear_answer_button.disabled = true
		next_button.visible = true
		if current_level == 100:
			next_button.text = "پایان گنجینه · مشاهده نتیجه"
		else:
			next_button.text = "مرحله بعد · بازگشت به فهرست"
		_play_success_effect()
	else:
		status_label.text = "هنوز درست نیست. حروف را بررسی کن یا از حذف حرف آخر کمک بگیر."
		status_label.add_theme_color_override("font_color", Color("#f08c80"))

func _play_success_effect() -> void:
	if not is_instance_valid(current_answer_panel):
		return
	var tween := create_tween()
	tween.tween_property(current_answer_panel, "scale", Vector2(1.025, 1.025), 0.12)
	tween.tween_property(current_answer_panel, "scale", Vector2.ONE, 0.18)
