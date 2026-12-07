extends Control

class LuckyWheelGraphic extends Control:
	const PRIZES: Array[int] = [10, 20, 30, 40, 50, 60, 80, 100]
	const SEGMENT_COLORS: Array[Color] = [
		Color("#286653"), Color("#b17a35"), Color("#244f62"), Color("#9b583d"),
		Color("#3d7556"), Color("#8d7137"), Color("#315b70"), Color("#9a633c")
	]

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.435
		draw_circle(center, radius + 8.0, Color("#d8b15c"))
		for i in range(PRIZES.size()):
			var start_angle := -PI / 2.0 + TAU * float(i) / float(PRIZES.size())
			var end_angle := -PI / 2.0 + TAU * float(i + 1) / float(PRIZES.size())
			var points := PackedVector2Array()
			points.append(center)
			for step in range(17):
				var angle := lerpf(start_angle, end_angle, float(step) / 16.0)
				points.append(center + Vector2(cos(angle), sin(angle)) * radius)
			draw_colored_polygon(points, SEGMENT_COLORS[i])
			draw_arc(center, radius, start_angle, end_angle, 24, Color("#f4dfad"), 2.0, true)
			var middle_angle := (start_angle + end_angle) * 0.5
			var label_position := center + Vector2(cos(middle_angle), sin(middle_angle)) * radius * 0.68
			draw_string(ThemeDB.fallback_font, label_position + Vector2(-14.0, 6.0), str(PRIZES[i]), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 16, Color("#fff8e7"))
		draw_arc(center, radius + 4.0, 0.0, TAU, 96, Color("#f2d58c"), 3.0, true)


const LEVELS_PATH := "res://data/levels/levels.json"
const BONUS_DICTIONARY_PATH := "res://data/dictionary/bonus_words.json"
const SAVE_PATH_PREFIX := "user://baladi_save_"
const PENDING_BAZAAR_PATH := "user://baladi_pending_bazaar.cfg"
const BG := Color("#0b211f")
const PANEL := Color("#153a34")
const PANEL_ALT := Color("#1d4b41")
const GOLD := Color("#edc879")
const CREAM := Color("#fff4df")
const MUTED := Color("#a9c3b8")
const GREEN := Color("#8ed6a5")
const RED := Color("#f08c80")
const TEAL := Color("#55c6b5")

var levels: Array = []
var level_index := 0
var cloud_current_level := 1
var experience_total := 0
var experience_level := 1
var experience_initialized := false
var coins := 100
var level_solved: Dictionary = {}
var completed_levels: Array = []
var levels_completed_count := 0
var bonus_word_set: Dictionary = {}
var level_bonus_found: Dictionary = {}
var hint_history: Dictionary = {}
var guest_mode := false
var word_treasure_busy := false
var sfx_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var praise_player: AudioStreamPlayer
var praise_streams: Array[AudioStream] = []
var last_praise_index := -1
var selected_indices: Array[int] = []
var selected_word := ""
var is_dragging := false
var active_pointer := -1
var pending_word_syncs := 0

var page_box: VBoxContainer
var content_box: VBoxContainer
var bottom_nav_panel: PanelContainer
var bottom_nav_buttons: Dictionary = {}
var coin_label: Label
var coin_panel: PanelContainer
var coin_icon_control: TextureRect
var level_label: Label
var subtitle_label: Label
var board_box: GridContainer
var board_word_animation_target := ""
var selection_label: Label
var letters_grid: Control
var status_label: Label
var hint_button: Button
var submit_button: Button
var letter_buttons: Array[Button] = []
var trace_line: Line2D
var auth_email_input: LineEdit
var auth_password_input: LineEdit
var auth_name_input: LineEdit
var auth_referral_input: LineEdit
var auth_status_label: Label
var session_timer: Timer
var notification_poll_timer: Timer
var notifications_poll_busy := false
var notification_items: Array = []
var notification_unread_count := 0
var notification_filter := "all"
var notification_home_button: Button
var push_notifications_plugin: Object
var bazaar_billing_plugin: Object
var bazaar_connected := false
var bazaar_prices: Dictionary = {}
var coin_shop_buttons: Dictionary = {}
var home_special_offer_button: Button
var coin_shop_status_label: Label
var diamond_shop_balance_label: Label
var coin_shop_return_page := "settings"
var pending_bazaar_processing := false
var pending_bazaar_consuming_tokens: Dictionary = {}
var exit_button: Button
var profile_button: Button
var profile_name_input: LineEdit
var profile_rename_button: Button
var profile_status_label: Label
var display_name := "بازیکن"
var account_player_tag := ""
var is_verified := false
var diamonds := 0
var name_change_count := 0
var sound_enabled := true
var praise_enabled := true
var daily_streak := 0
var last_checkin_date := ""
var avatar_path := ""
var avatar_unlocked := false
var equipped_frame_id := "frame_default"
var equipped_avatar_id := ""
var has_gold_star := false
var wins := 0
var losses := 0
var meaning_wins := 0
var meaning_losses := 0
var chat_unlocked := true
var chat_poll_timer: Timer
var chat_messages_box: VBoxContainer
var chat_scroll_container: ScrollContainer
var chat_scroll_to_bottom := true
var chat_long_press_timer: Timer
var pending_chat_message_id := 0
var pending_chat_player_id := ""
var pending_chat_is_own := false
var pending_chat_message_text := ""
var chat_input: LineEdit
var chat_status_label: Label
var daily_wheel_graphic: LuckyWheelGraphic
var daily_wheel_pointer: Polygon2D
var daily_wheel_spin_button: Button
var daily_wheel_status_label: Label
var daily_wheel_reward_label: Label
var daily_wheel_busy := false
var daily_wheel_claimed_today := false
var chat_poll_busy := false
var friend_chat_poll_timer: Timer
var friend_presence_timer: Timer
var friend_unread_timer: Timer
var friend_unread_poll_busy := false
var friend_unread_badges: Dictionary = {}
var friend_presence_ping_busy := false
var friend_chat_poll_busy := false
var friend_chat_friendship_id := ""
var friend_chat_user_id := ""
var friend_chat_profile: Dictionary = {}
var friend_chat_return_page := "friends"
var friend_chat_scroll: ScrollContainer
var friend_chat_messages_box: VBoxContainer
var friends_active_tab := "friends"
var active_group_chat_id := ""
var active_group_chat_name := ""
var active_group_role := ""
var group_ad_purchase_busy := false
var group_duel_accepting := false
var group_chat_interaction_active := false
var public_profile_return_page := "leaderboard"
var leaderboard_render_id := 0
var premium_sticker_bundle: Dictionary = {}
var premium_sticker_texture_cache: Dictionary = {}
var group_name_input: LineEdit
var group_description_input: TextEdit
var duel_mode := false
var duel_match_id := ""
var duel_opponent_profile: Dictionary = {}
var duel_round_number := 1
var duel_answer_count := 0
var duel_current_letters: Array = []
var duel_found_words: Array = []
var duel_submission_pending := false
var duel_poll_timer: Timer
var duel_poll_busy := false
var duel_waiting_message_label: Label
var duel_remaining_seconds := 600
var duel_personal_timeout := false
var meaning_match_id := ""
var meaning_match_state: Dictionary = {}
var meaning_poll_timer: Timer
var meaning_poll_busy := false
var meaning_answer_busy := false
var meaning_poll_ticks := 0
var meaning_question_remaining := 20
var meaning_last_render_key := ""
var meaning_timer_label: Label
var meaning_list_poll_ticks := 0
var meaning_list_loading := false
var meaning_list_render_key := ""
var meaning_hint_busy := false
var meaning_hint_question_id := 0
var meaning_visible_option_indexes: Array = [0, 1, 2, 3]
var meaning_double_choice_active := false
var meaning_double_first_option := -1
var crop_source_image: Image
var crop_viewport: Control
var crop_texture_rect: TextureRect
var crop_zoom_slider: HSlider
var crop_zoom := 1.0
var crop_offset := Vector2.ZERO
var crop_dragging := false
var auth_signup_mode := false
var legal_return_to_auth := false
var auth_login_button: Button
var auth_mode_toggle_button: Button
var stage_scroll: ScrollContainer
var page_content_scroll: ScrollContainer
var sticker_picker_scroll: ScrollContainer
var current_stage_button: Button
var stage_jump_button: Button
var proverb_floating_button: Button
var proverb_floating_tween: Tween
var proverb_floating_hint: PanelContainer
var proverb_hint_tween: Tween
var active_proverb_game: Node
var stage_jump_tween: Tween
var stage_touch_active := false
var stage_touch_start_y := 0.0
var stage_touch_scroll_start := 0
var stage_touch_scrolling := false
var page_touch_scroll: ScrollContainer
var page_touch_active := false
var page_touch_scrolling := false
var page_touch_start := Vector2.ZERO
var page_touch_scroll_start := 0

var startup_action_taken := false
var startup_restore_in_progress := false
var current_page := "auth"
var back_confirm: ConfirmationDialog
var back_navigation := {
	"profile": "map", "global_chat": "map", "groups": "map", "group_info": "group_chat", "settings": "map", "privacy": "settings", "faq": "settings",
	"group_chat": "groups", "sticker_picker": "global_chat",
	"cosmetic_shop": "profile", "free_coins": "map", "word_treasure": "map", "admin_coin_rewards": "map", "leaderboard": "map",
	"duel_invites": "duel_hub", "duel_hub": "profile", "duel_game": "duel_hub",
	"matchmaking": "map", "matchmaking_tag": "matchmaking", "matchmaking_wait": "matchmaking",
	"duel_result": "duel_invites", "public_profile": "leaderboard",
	"friends": "map", "friend_chat": "friends",
	"meaning_match": "meaning_hub", "meaning_hub": "map",
	"avatar_crop": "profile", "game": "map", "map": "exit"
}

func _ready() -> void:
	friend_presence_timer = Timer.new()
	friend_presence_timer.wait_time = 45.0
	friend_presence_timer.one_shot = false
	friend_presence_timer.timeout.connect(_ping_friend_presence)
	add_child(friend_presence_timer)
	friend_presence_timer.start()
	friend_unread_timer = Timer.new()
	friend_unread_timer.wait_time = 8.0
	friend_unread_timer.one_shot = false
	friend_unread_timer.timeout.connect(_refresh_friend_unread_badges)
	add_child(friend_unread_timer)
	friend_unread_timer.start()
	if OS.get_name() == "Android" and Engine.has_singleton("BaladiPushNotifications"):
		push_notifications_plugin = Engine.get_singleton("BaladiPushNotifications")
		if not push_notifications_plugin.notification_token_received.is_connected(_on_push_notification_token_received):
			push_notifications_plugin.notification_token_received.connect(_on_push_notification_token_received)
		if not push_notifications_plugin.notification_error.is_connected(_on_push_notification_error):
			push_notifications_plugin.notification_error.connect(_on_push_notification_error)
		if not push_notifications_plugin.notification_opened.is_connected(_on_push_notification_opened):
			push_notifications_plugin.notification_opened.connect(_on_push_notification_opened)
	if OS.get_name() == "Android" and Engine.has_singleton("BaladiBazaarBilling"):
		bazaar_billing_plugin = Engine.get_singleton("BaladiBazaarBilling")
		if not bazaar_billing_plugin.billing_ready.is_connected(_on_bazaar_billing_ready):
			bazaar_billing_plugin.billing_ready.connect(_on_bazaar_billing_ready)
		if not bazaar_billing_plugin.billing_error.is_connected(_on_bazaar_billing_error):
			bazaar_billing_plugin.billing_error.connect(_on_bazaar_billing_error)
		if not bazaar_billing_plugin.billing_disconnected.is_connected(_on_bazaar_billing_disconnected):
			bazaar_billing_plugin.billing_disconnected.connect(_on_bazaar_billing_disconnected)
		if not bazaar_billing_plugin.sku_details_received.is_connected(_on_bazaar_sku_details_received):
			bazaar_billing_plugin.sku_details_received.connect(_on_bazaar_sku_details_received)
		if not bazaar_billing_plugin.sku_details_failed.is_connected(_on_bazaar_sku_details_failed):
			bazaar_billing_plugin.sku_details_failed.connect(_on_bazaar_sku_details_failed)
		if not bazaar_billing_plugin.unconsumed_purchases_received.is_connected(_on_bazaar_unconsumed_purchases_received):
			bazaar_billing_plugin.unconsumed_purchases_received.connect(_on_bazaar_unconsumed_purchases_received)
		if not bazaar_billing_plugin.unconsumed_purchases_failed.is_connected(_on_bazaar_unconsumed_purchases_failed):
			bazaar_billing_plugin.unconsumed_purchases_failed.connect(_on_bazaar_unconsumed_purchases_failed)
		if not bazaar_billing_plugin.purchase_started.is_connected(_on_bazaar_purchase_started):
			bazaar_billing_plugin.purchase_started.connect(_on_bazaar_purchase_started)
		if not bazaar_billing_plugin.purchase_succeeded.is_connected(_on_bazaar_purchase_succeeded):
			bazaar_billing_plugin.purchase_succeeded.connect(_on_bazaar_purchase_succeeded)
		if not bazaar_billing_plugin.purchase_cancelled.is_connected(_on_bazaar_purchase_cancelled):
			bazaar_billing_plugin.purchase_cancelled.connect(_on_bazaar_purchase_cancelled)
		if not bazaar_billing_plugin.purchase_failed.is_connected(_on_bazaar_purchase_failed):
			bazaar_billing_plugin.purchase_failed.connect(_on_bazaar_purchase_failed)
		if not bazaar_billing_plugin.consume_succeeded.is_connected(_on_bazaar_consume_succeeded):
			bazaar_billing_plugin.consume_succeeded.connect(_on_bazaar_consume_succeeded)
		if not bazaar_billing_plugin.consume_failed.is_connected(_on_bazaar_consume_failed):
			bazaar_billing_plugin.consume_failed.connect(_on_bazaar_consume_failed)
		bazaar_billing_plugin.connectBilling()
	back_confirm = ConfirmationDialog.new()
	back_confirm.title = "خروج از بازی"
	back_confirm.dialog_text = "مطمئنی می‌خواهی از بازی خارج شوی؟"
	back_confirm.ok_button_text = "بله، می‌خواهم خارج شوم"
	back_confirm.cancel_button_text = "خیر، ادامه می‌دهم"
	back_confirm.min_size = Vector2i(0, 0)
	back_confirm.confirmed.connect(_confirm_app_exit)
	add_child(back_confirm)
	_style_exit_confirmation()
	_load_levels()
	_load_bonus_dictionary()
	_build_base()
	_init_audio()
	meaning_poll_timer = Timer.new()
	meaning_poll_timer.wait_time = 1.0
	meaning_poll_timer.one_shot = false
	meaning_poll_timer.timeout.connect(_meaning_match_tick)
	add_child(meaning_poll_timer)
	if CloudAccount.has_saved_session():
		startup_restore_in_progress = true
		_show_auth("در حال ورود خودکار به حساب ذخیره‌شده…")
		print("[Baladi] UI initialized; restoring saved account.")
		var restored: bool = await CloudAccount.restore_session()
		startup_restore_in_progress = false
		if startup_action_taken or guest_mode:
			return
		if restored:
			print("[Baladi] Saved account restored; starting game session.")
			await _enter_game()
		else:
			print("[Baladi] Saved account could not be restored; preserving credentials when recoverable.")
			if CloudAccount.has_saved_session():
				_show_auth("اتصال به سرور برقرار نشد. حساب ذخیره‌شده محفوظ است؛ دوباره تلاش کن.")
			else:
				_show_auth("نشست قبلی معتبر نیست. برای ادامه دوباره وارد حساب شو.")
	else:
		startup_restore_in_progress = false
		_show_auth()

func _on_push_notification_token_received(token: String) -> void:
	if not CloudAccount.is_authenticated():
		return
	var result: Dictionary = await CloudAccount.register_push_token(token, OS.get_model_name())
	if not result.get("ok", false):
		push_warning("Baladi push token registration failed: " + str(result.get("error", "")))

func _on_push_notification_error(message: String) -> void:
	push_warning("Baladi push notifications: " + message)

func _bazaar_products() -> Array:
	return [
		{"id": "coins_1000", "coins": 1000, "label": "۱٬۰۰۰ سکه"},
		{"id": "coins_2500", "coins": 2500, "label": "۲٬۵۰۰ سکه"},
		{"id": "coins_6000", "coins": 6000, "label": "۶٬۰۰۰ سکه"},
		{"id": "coins_12000", "coins": 12000, "label": "۱۲٬۰۰۰ سکه"},
		{"id": "coins_25000", "coins": 25000, "label": "۲۵٬۰۰۰ سکه"},
		{"id": "coins_100000", "coins": 100000, "label": "۱۰۰٬۰۰۰ سکه"},
		{"id": "diamonds_10", "diamonds": 10, "label": "۱۰ الماس"}
	]

func _on_bazaar_billing_ready(ready: bool) -> void:
	bazaar_connected = ready
	if ready:
		_query_bazaar_products()
		bazaar_billing_plugin.queryUnconsumedPurchases()
	_refresh_coin_shop_buttons()

func _on_bazaar_billing_error(message: String) -> void:
	bazaar_connected = false
	push_warning("Baladi Bazaar billing: " + message)
	_set_coin_shop_status(message)
	_refresh_coin_shop_buttons()

func _on_bazaar_billing_disconnected() -> void:
	bazaar_connected = false
	_refresh_coin_shop_buttons()
	_set_coin_shop_status("ارتباط با بازار قطع شد. برای تلاش دوباره فروشگاه را باز کن.")

func _query_bazaar_products() -> void:
	if bazaar_billing_plugin == null or not bazaar_connected:
		return
	bazaar_billing_plugin.queryProducts(JSON.stringify([
		"coins_1000", "coins_2500", "coins_6000", "coins_12000", "coins_25000", "coins_100000", "diamonds_10"
	]))

func _on_bazaar_sku_details_received(raw_json: String) -> void:
	var parsed = JSON.parse_string(raw_json)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				var sku := str(item.get("sku", ""))
				var price := str(item.get("price", "")).strip_edges()
				if not sku.is_empty() and not price.is_empty():
					bazaar_prices[sku] = price
	_refresh_coin_shop_buttons()

func _on_bazaar_sku_details_failed(message: String) -> void:
	_set_coin_shop_status(message)
	push_warning("Baladi Bazaar product query: " + message)
	_refresh_coin_shop_buttons()

func _on_bazaar_unconsumed_purchases_received(raw_json: String) -> void:
	var parsed = JSON.parse_string(raw_json)
	if not parsed is Array:
		return
	var known_ids: Dictionary = {}
	for product in _bazaar_products():
		known_ids[str(product.get("id", ""))] = true
	for item in parsed:
		if not item is Dictionary:
			continue
		var product_id := str(item.get("product_id", ""))
		var purchase_token := str(item.get("purchase_token", ""))
		var payload := str(item.get("developer_payload", ""))
		if not known_ids.has(product_id) or purchase_token.is_empty() or not payload.begins_with("baladi:"):
			continue
		var owner_id := payload.substr(7)
		if owner_id.is_empty():
			continue
		_save_pending_bazaar_purchase({
			"product_id": product_id,
			"purchase_token": purchase_token,
			"order_id": str(item.get("order_id", "")),
			"developer_payload": payload,
			"user_id": owner_id
		})
	call_deferred("_retry_pending_bazaar_purchases")

func _on_bazaar_unconsumed_purchases_failed(message: String) -> void:
	push_warning("Baladi Bazaar purchase recovery: " + message)

func _recover_bazaar_purchases() -> void:
	if bazaar_billing_plugin == null:
		_set_coin_shop_status("افزونه پرداخت بازار در این نسخه پیدا نشد.")
		return
	if not bazaar_connected:
		_set_coin_shop_status("در حال اتصال به بازار برای بازیابی خریدها…")
		bazaar_billing_plugin.connectBilling()
		return
	_set_coin_shop_status("در حال بررسی خریدهای قبلی بازار…")
	bazaar_billing_plugin.queryUnconsumedPurchases()

func _coin_shop_button_text(product: Dictionary) -> String:
	var product_id := str(product.get("id", ""))
	var label := str(product.get("label", "بسته سکه"))
	var price := str(bazaar_prices.get(product_id, ""))
	return label + "  ·  " + (price if not price.is_empty() else "دریافت قیمت از بازار…")

func _refresh_coin_shop_buttons() -> void:
	for product in _bazaar_products():
		var product_id := str(product.get("id", ""))
		var button = coin_shop_buttons.get(product_id)
		if not is_instance_valid(button):
			continue
		button.text = _coin_shop_button_text(product)
		button.disabled = guest_mode or not CloudAccount.is_authenticated() or not bazaar_connected or str(bazaar_prices.get(product_id, "")).is_empty()

	if is_instance_valid(home_special_offer_button):
		var special_product := {"id": "coins_100000", "coins": 100000, "label": "۱۰۰٬۰۰۰ سکه"}
		var special_price := str(bazaar_prices.get("coins_100000", ""))
		home_special_offer_button.text = "پیشنهاد ویژه  •  ۱۰۰٬۰۰۰ سکه  •  " + (special_price if not special_price.is_empty() else "دریافت قیمت…") + "  •  خرید"
		home_special_offer_button.disabled = guest_mode or not CloudAccount.is_authenticated() or not bazaar_connected or special_price.is_empty()

func _set_coin_shop_status(message: String) -> void:
	if coin_shop_status_label != null and is_instance_valid(coin_shop_status_label):
		coin_shop_status_label.text = message

func _set_icons8_offer_art(target: TextureRect, cache_name: String, icon_url: String) -> void:
	if not is_instance_valid(target):
		return
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		if cached_image.load(cache_path) == OK:
			target.texture = ImageTexture.create_from_image(cached_image)
			_animate_offer_art(target)
			return
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
		if response_code == 200 and is_instance_valid(target):
			var image := Image.new()
			if image.load_png_from_buffer(body) == OK:
				target.texture = ImageTexture.create_from_image(image)
				var cache_file := FileAccess.open(cache_path, FileAccess.WRITE)
				if cache_file != null:
					cache_file.store_buffer(body)
				_animate_offer_art(target)
		request.queue_free()
	)
	var request_error := request.request(icon_url)
	if request_error != OK:
		request.queue_free()

func _animate_offer_art(target: TextureRect) -> void:
	if not is_instance_valid(target):
		return
	target.pivot_offset = target.custom_minimum_size / 2.0
	var art_tween := create_tween().set_loops()
	art_tween.tween_property(target, "scale", Vector2(1.10, 1.10), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	art_tween.tween_property(target, "scale", Vector2.ONE, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_icons8_coin_shop_button_icon(button: Button, cache_name: String, icon_url: String) -> void:
	if not is_instance_valid(button):
		return
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 38)
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		if cached_image.load(cache_path) == OK:
			button.icon = ImageTexture.create_from_image(cached_image)
			return
	var request := HTTPRequest.new()
	request.timeout = 20.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
		if response_code == 200 and is_instance_valid(button):
			var image := Image.new()
			if image.load_from_buffer(body) == OK:
				button.icon = ImageTexture.create_from_image(image)
				image.save_png(cache_path)
		request.queue_free()
	)
	var request_error := request.request(icon_url)
	if request_error != OK:
		request.queue_free()


func _show_coin_shop(return_page: String = "settings") -> void:
	coin_shop_return_page = return_page
	current_page = "coin_shop"
	coin_shop_buttons.clear()
	_clear_content()

	var heading := Label.new()
	heading.text = "فروشگاه سکه"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)

	var balance := Label.new()
	balance.text = "موجودی فعلی: %d سکه" % coins
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.add_theme_color_override("font_color", CREAM)
	content_box.add_child(balance)

	var description := Label.new()
	description.text = "بسته موردنظر را انتخاب کن. پرداخت فقط از طریق پنجره امن کافه‌بازار انجام می‌شود و پس از تأیید، سکه‌ها به حساب واردشده اضافه خواهند شد."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_color_override("font_color", MUTED)
	content_box.add_child(description)

	coin_shop_status_label = Label.new()
	coin_shop_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coin_shop_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_shop_status_label.add_theme_color_override("font_color", TEAL)
	content_box.add_child(coin_shop_status_label)

	if OS.get_name() != "Android" or bazaar_billing_plugin == null:
		_set_coin_shop_status("پرداخت بازار فقط در نسخه اندرویدی بازی فعال است. این نسخه باید با افزونه پرداخت بازار ساخته شده باشد.")
	elif not CloudAccount.is_authenticated() or guest_mode:
		_set_coin_shop_status("برای خرید، ابتدا با حساب کاربری بازی وارد شو.")
	elif not bazaar_connected:
		_set_coin_shop_status("در حال اتصال به سرویس پرداخت بازار…")
		bazaar_billing_plugin.connectBilling()
	else:
		_set_coin_shop_status("قیمت بسته‌ها مستقیماً از بازار دریافت می‌شود.")

	var diamond_store_link := _make_button("فروشگاه الماس  ·  ۱۰ الماس", Color("#176b61"), CREAM)
	_set_icons8_coin_shop_button_icon(diamond_store_link, "icons8_coin_shop_diamond_link", "https://img.icons8.com/3d-fluency/96/diamond.png")
	diamond_store_link.pressed.connect(func(): _show_diamond_shop("settings"))
	content_box.add_child(diamond_store_link)

	for product in _bazaar_products():
		if int(product.get("coins", 0)) <= 0:
			continue
		var product_id := str(product.get("id", ""))
		var button := _make_button(_coin_shop_button_text(product), Color("#765a31"), CREAM)
		button.custom_minimum_size = Vector2(0, 58)
		_set_icons8_coin_shop_button_icon(button, "icons8_coin_shop_%s" % product_id, "https://img.icons8.com/3d-fluency/96/coins.png")
		button.pressed.connect(_start_bazaar_purchase.bind(product_id))
		coin_shop_buttons[product_id] = button
		content_box.add_child(button)

	var retry_button := _make_button("بازیابی خریدهای قبلی", Color("#28564a"), CREAM)
	_set_icons8_coin_shop_button_icon(retry_button, "icons8_coin_shop_restore", "https://img.icons8.com/3d-fluency/96/restore.png")
	retry_button.pressed.connect(_recover_bazaar_purchases)
	content_box.add_child(retry_button)

	var note := Label.new()
	note.text = "قیمت و مبلغ نهایی پیش از پرداخت در پنجره رسمی بازار نمایش داده می‌شود."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", MUTED)
	content_box.add_child(note)

	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	_set_icons8_coin_shop_button_icon(back, "icons8_coin_shop_back", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_return_from_coin_shop)
	content_box.add_child(back)

	_refresh_coin_shop_buttons()
	if bazaar_connected:
		_query_bazaar_products()

func _show_diamond_shop(return_page: String = "settings") -> void:
	coin_shop_return_page = return_page
	current_page = "diamond_shop"
	coin_shop_buttons.clear()
	_clear_content()
	_add_section_art("assets/backgrounds/chapter-bazaar.svg", 92)
	var heading_row := HBoxContainer.new()
	heading_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heading_row.add_theme_constant_override("separation", 9)
	content_box.add_child(heading_row)
	var heading_icon := TextureRect.new()
	heading_icon.custom_minimum_size = Vector2(42, 42)
	heading_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heading_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading_row.add_child(heading_icon)
	_set_icons8_texture_rect_icon(heading_icon, "icons8_diamond_shop_heading", "https://img.icons8.com/3d-fluency/96/diamond.png")
	var heading := Label.new()
	heading.text = "فروشگاه الماس"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", GOLD)
	heading_row.add_child(heading)

	var balance_panel := _panel(TEAL)
	content_box.add_child(balance_panel)
	var balance_row := HBoxContainer.new()
	balance_row.alignment = BoxContainer.ALIGNMENT_CENTER
	balance_row.add_theme_constant_override("separation", 10)
	balance_panel.add_child(balance_row)
	var diamond_art := TextureRect.new()
	diamond_art.custom_minimum_size = Vector2(48, 48)
	diamond_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	diamond_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	balance_row.add_child(diamond_art)
	_set_icons8_texture_rect_icon(diamond_art, "icons8_diamond_shop_balance", "https://img.icons8.com/3d-fluency/96/diamond.png")
	var balance_text := Label.new()
	balance_text.text = "موجودی فعلی: %d الماس" % diamonds
	diamond_shop_balance_label = balance_text
	balance_text.add_theme_font_size_override("font_size", 18)
	balance_text.add_theme_color_override("font_color", CREAM)
	balance_row.add_child(balance_text)

	var description := Label.new()
	description.text = "الماس‌های بازی را از طریق پرداخت امن کافه‌بازار تهیه کن. الماس پس از تأیید تراکنش به حساب متصل به بازی اضافه می‌شود."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_color_override("font_color", MUTED)
	content_box.add_child(description)

	coin_shop_status_label = Label.new()
	coin_shop_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coin_shop_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_shop_status_label.add_theme_color_override("font_color", TEAL)
	content_box.add_child(coin_shop_status_label)

	if OS.get_name() != "Android" or bazaar_billing_plugin == null:
		_set_coin_shop_status("پرداخت بازار فقط در نسخه اندرویدی بازی فعال است.")
	elif not CloudAccount.is_authenticated() or guest_mode:
		_set_coin_shop_status("برای خرید الماس، ابتدا با حساب کاربری بازی وارد شو.")
	elif not bazaar_connected:
		_set_coin_shop_status("در حال اتصال به سرویس پرداخت بازار…")
		bazaar_billing_plugin.connectBilling()
	else:
		_set_coin_shop_status("قیمت بسته مستقیماً از بازار دریافت می‌شود.")

	for product in _bazaar_products():
		if int(product.get("diamonds", 0)) <= 0:
			continue
		var product_id := str(product.get("id", ""))
		var button := _make_button(_coin_shop_button_text(product), Color("#176b61"), CREAM)
		button.custom_minimum_size = Vector2(0, 68)
		_set_icons8_home_button_icon(button, "icons8_diamond_shop_%s" % product_id, "https://img.icons8.com/3d-fluency/96/diamond.png")
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 42)
		button.pressed.connect(_start_bazaar_purchase.bind(product_id))
		coin_shop_buttons[product_id] = button
		content_box.add_child(button)

	var restore := _make_button("بازیابی خریدهای قبلی", Color("#28564a"), CREAM)
	_set_icons8_home_button_icon(restore, "icons8_diamond_shop_restore", "https://img.icons8.com/3d-fluency/96/restore.png")
	restore.expand_icon = true
	restore.pressed.connect(_recover_bazaar_purchases)
	content_box.add_child(restore)
	var note := Label.new()
	note.text = "۱۰ الماس، ۹۹٬۰۰۰ تومان. مبلغ نهایی پیش از پرداخت در پنجره رسمی بازار نمایش داده می‌شود."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", MUTED)
	content_box.add_child(note)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_diamond_shop_back", "https://img.icons8.com/fluency/96/back.png")
	back.expand_icon = true
	back.pressed.connect(_return_from_coin_shop)
	content_box.add_child(back)
	_refresh_coin_shop_buttons()
	if bazaar_connected:
		_query_bazaar_products()


func _return_from_coin_shop() -> void:
	coin_shop_status_label = null
	diamond_shop_balance_label = null
	coin_shop_buttons.clear()
	if coin_shop_return_page == "sticker_picker":
		_show_global_sticker_picker()
	elif coin_shop_return_page == "cosmetic_shop":
		_show_cosmetic_shop()
	else:
		_show_settings()

func _start_bazaar_purchase(product_id: String) -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_coin_shop_status("برای خرید ابتدا وارد حساب کاربری بازی شو.")
		return
	if bazaar_billing_plugin == null:
		_set_coin_shop_status("افزونه پرداخت بازار در این نسخه پیدا نشد.")
		return
	if not bazaar_connected:
		_set_coin_shop_status("در حال اتصال دوباره به بازار…")
		bazaar_billing_plugin.connectBilling()
		return
	if str(bazaar_prices.get(product_id, "")).is_empty():
		_set_coin_shop_status("قیمت این بسته هنوز از بازار دریافت نشده است.")
		_query_bazaar_products()
		return
	var developer_payload := "baladi:" + str(CloudAccount.user_id)
	_set_coin_shop_status("در حال بازکردن پنجره پرداخت بازار…")
	bazaar_billing_plugin.purchaseProduct(product_id, developer_payload)

func _on_bazaar_purchase_started(_product_id: String) -> void:
	_set_coin_shop_status("پرداخت در پنجره امن بازار در حال انجام است…")

func _on_bazaar_purchase_cancelled(_product_id: String) -> void:
	_set_coin_shop_status("خرید لغو شد. هیچ سکه‌ای از حسابت کم نشد.")

func _on_bazaar_purchase_failed(_product_id: String, message: String) -> void:
	_set_coin_shop_status(message if not message.is_empty() else "پرداخت بازار ناموفق بود.")
	push_warning("Baladi Bazaar purchase failed: " + message)

func _on_bazaar_purchase_succeeded(product_id: String, purchase_token: String, order_id: String, developer_payload: String) -> void:
	if purchase_token.strip_edges().is_empty():
		_set_coin_shop_status("بازار خرید را برگرداند، اما توکن تراکنش دریافت نشد. با پشتیبانی تماس بگیر.")
		return
	_save_pending_bazaar_purchase({
		"product_id": product_id,
		"purchase_token": purchase_token,
		"order_id": order_id,
		"developer_payload": developer_payload,
		"user_id": str(CloudAccount.user_id)
	})
	_set_coin_shop_status("پرداخت موفق بود؛ در حال اعتبارسنجی خرید و ثبت اعتبار حساب…")
	await _retry_pending_bazaar_purchases()

func _save_pending_bazaar_purchase(item: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PENDING_BAZAAR_PATH)
	var items: Array = cfg.get_value("pending", "items", [])
	var token := str(item.get("purchase_token", ""))
	for existing in items:
		if existing is Dictionary and str(existing.get("purchase_token", "")) == token:
			return
	items.append(item.duplicate(true))
	cfg.set_value("pending", "items", items)
	cfg.save(PENDING_BAZAAR_PATH)

func _has_pending_bazaar_purchases() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(PENDING_BAZAAR_PATH) != OK:
		return false
	var items = cfg.get_value("pending", "items", [])
	return items is Array and not items.is_empty()

func _retry_pending_bazaar_purchases() -> void:
	if pending_bazaar_processing or not CloudAccount.is_authenticated():
		return
	var cfg := ConfigFile.new()
	if cfg.load(PENDING_BAZAAR_PATH) != OK:
		return
	var items: Array = cfg.get_value("pending", "items", [])
	if items.is_empty():
		return

	pending_bazaar_processing = true
	var remaining: Array = []
	var to_consume: Array[String] = []
	var added_coins := 0
	var added_diamonds := 0
	var recovered_purchase := false
	var latest_balance := coins
	var latest_diamond_balance := diamonds

	for item in items:
		if not item is Dictionary:
			continue
		if str(item.get("user_id", "")) != str(CloudAccount.user_id):
			remaining.append(item)
			continue
		var result: Dictionary = await CloudAccount.submit_bazaar_purchase(
			str(item.get("product_id", "")),
			str(item.get("purchase_token", "")),
			str(item.get("order_id", "")),
			str(item.get("developer_payload", ""))
		)
		if result.get("ok", false):
			latest_balance = int(result.get("coins", latest_balance))
			latest_diamond_balance = int(result.get("diamonds", latest_diamond_balance))
			if bool(result.get("already_credited", false)):
				recovered_purchase = true
			else:
				added_coins += int(result.get("coins_added", 0))
				added_diamonds += int(result.get("diamonds_added", 0))
			var token := str(item.get("purchase_token", ""))
			if bool(result.get("consume_required", false)):
				remaining.append(item)
				if not token.is_empty():
					to_consume.append(token)
		else:
			remaining.append(item)
			if current_page == "coin_shop" or current_page == "diamond_shop":
				_set_coin_shop_status(str(result.get("error", "بازیابی خرید هنوز انجام نشده است. در صورت نیاز دوباره تلاش کن.")))

	var save_cfg := ConfigFile.new()
	save_cfg.set_value("pending", "items", remaining)
	save_cfg.save(PENDING_BAZAAR_PATH)
	pending_bazaar_processing = false

	if added_coins > 0 or added_diamonds > 0 or recovered_purchase:
		coins = latest_balance
		diamonds = latest_diamond_balance
		if is_instance_valid(diamond_shop_balance_label):
			diamond_shop_balance_label.text = "موجودی فعلی: %d الماس" % diamonds
		_save()
		_update_controls()
		if coin_label != null and is_instance_valid(coin_label):
			coin_label.text = "%d" % coins
		if current_page == "coin_shop" or current_page == "diamond_shop":
			if added_diamonds > 0:
				_set_coin_shop_status("%d الماس پس از تأیید بازار به حسابت اضافه شد." % added_diamonds)
			elif added_coins > 0:
				_set_coin_shop_status("%d سکه پس از تأیید بازار به حسابت اضافه شد." % added_coins)
			else:
				_set_coin_shop_status("خرید قبلی بازیابی شد و موجودی حساب به‌روز شد.")

	for token in to_consume:
		if pending_bazaar_consuming_tokens.has(token):
			continue
		if bazaar_billing_plugin != null and bazaar_connected:
			pending_bazaar_consuming_tokens[token] = true
			bazaar_billing_plugin.consumeProduct(token)
		elif current_page == "coin_shop" or current_page == "diamond_shop":
			_set_coin_shop_status("اعتبار خرید ثبت شد؛ برای تکمیل تراکنش باید دوباره به بازار متصل شوی.")
	_refresh_coin_shop_buttons()

func _on_bazaar_consume_succeeded(purchase_token: String) -> void:
	pending_bazaar_consuming_tokens.erase(purchase_token)
	_remove_pending_bazaar_purchase(purchase_token)
	if current_page == "coin_shop" or current_page == "diamond_shop":
		_set_coin_shop_status("خرید تأیید و در بازار تکمیل شد. موجودی حساب به‌روز شد.")

func _on_bazaar_consume_failed(purchase_token: String, message: String) -> void:
	pending_bazaar_consuming_tokens.erase(purchase_token)
	push_warning("Baladi Bazaar consume failed: " + message)
	if current_page == "coin_shop" or current_page == "diamond_shop":
		_set_coin_shop_status("خرید ثبت شد، اما تکمیل آن در بازار انجام نشد. از «بازیابی خریدهای قبلی» دوباره تلاش کن.")

func _remove_pending_bazaar_purchase(purchase_token: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PENDING_BAZAAR_PATH) != OK:
		return
	var items: Array = cfg.get_value("pending", "items", [])
	var remaining: Array = []
	for item in items:
		if item is Dictionary and str(item.get("purchase_token", "")) != purchase_token:
			remaining.append(item)
	cfg.set_value("pending", "items", remaining)
	cfg.save(PENDING_BAZAAR_PATH)

func _on_push_notification_opened(_payload: String) -> void:
	if CloudAccount.is_authenticated():
		await _check_admin_notifications()
		_show_notifications()

func _request_push_notifications() -> void:
	if push_notifications_plugin == null or not CloudAccount.is_authenticated():
		return
	if push_notifications_plugin.hasPermission():
		push_notifications_plugin.getToken()
		return
	var cfg := ConfigFile.new()
	var asked_before := cfg.load("user://baladi_push_permission.cfg") == OK and bool(cfg.get_value("push", "permission_requested", false))
	if asked_before:
		return
	cfg.set_value("push", "permission_requested", true)
	cfg.save("user://baladi_push_permission.cfg")
	push_notifications_plugin.requestPermission()

func _load_bonus_dictionary() -> void:
	if not FileAccess.file_exists(BONUS_DICTIONARY_PATH):
		push_warning("Persian bonus dictionary not found.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(BONUS_DICTIONARY_PATH))
	if parsed is Dictionary:
		for word in parsed.get("words", []):
			bonus_word_set[str(word)] = true

func _save_path() -> String:
	if guest_mode or not CloudAccount.is_authenticated():
		return "user://baladi_save_guest.cfg"
	return SAVE_PATH_PREFIX + str(CloudAccount.user_id) + ".cfg"

func _enter_game() -> void:
	guest_mode = false
	var response: Dictionary = await CloudAccount.start_game_session()
	if not response.get("ok", false):
		_show_auth(str(response.get("error", "ورود به بازی انجام نشد.")))
		return
	var profile: Dictionary = response.get("profile", {})
	is_verified = bool(profile.get("is_verified", false))
	_load_save()
	coins = int(profile.get("coins", 100))
	diamonds = int(profile.get("diamonds", 0))
	name_change_count = int(profile.get("name_change_count", 0))
	var profile_name = profile.get("display_name", null)
	display_name = _safe_player_name(profile_name, CloudAccount.display_name)
	account_player_tag = str(profile.get("player_tag", ""))
	if display_name.is_empty():
		display_name = CloudAccount.display_name if not CloudAccount.display_name.is_empty() else "بازیکن"
	daily_streak = int(profile.get("daily_streak", 0))
	last_checkin_date = str(profile.get("last_checkin_date", ""))
	avatar_path = str(profile.get("avatar_path", ""))
	avatar_unlocked = bool(profile.get("avatar_unlocked", false))
	equipped_frame_id = str(profile.get("equipped_frame_id", "frame_default"))
	equipped_avatar_id = str(profile.get("equipped_avatar_id", ""))
	has_gold_star = bool(profile.get("has_gold_star", false))
	wins = int(profile.get("wins", 0))
	losses = int(profile.get("losses", 0))
	# Public chat is available to every signed-in player; no coin unlock flag is required.
	chat_unlocked = true
	cloud_current_level = int(profile.get("current_level", 1))
	experience_total = int(profile.get("xp_total", 0))
	experience_level = clampi(int(profile.get("experience_level", min(500, floori(float(experience_total) / 1000.0) + 1))), 1, 500)
	experience_initialized = true
	level_index = clampi(cloud_current_level - 1, 0, max(0, levels.size() - 1))
	var remote_completed = profile.get("completed_levels", [])
	if remote_completed is Array:
		completed_levels = remote_completed.duplicate()
	_reconcile_completed_levels_with_progress()
	levels_completed_count = maxi(levels_completed_count, int(profile.get("levels_completed", completed_levels.size())))
	var found_words = response.get("found_words", [])
	if found_words is Array:
		var active_key := str(int(profile.get("current_level", 1)))
		level_solved[active_key] = found_words.duplicate()
	var found_bonus_words = response.get("found_bonus_words", [])
	if found_bonus_words is Array:
		var active_bonus_key := str(int(profile.get("current_level", 1)))
		level_bonus_found[active_bonus_key] = found_bonus_words.duplicate()
	var checkin_result: Dictionary = await CloudAccount.daily_checkin()
	if checkin_result.get("ok", false):
		_apply_cloud_profile(checkin_result.get("profile", {}))
		var daily_reward := int(checkin_result.get("reward", 0))
		_save()
		if daily_reward > 0:
			_animate_coin_reward(daily_reward)
			_spawn_floating_text("جایزهٔ روز %d: +%d سکه" % [int(checkin_result.get("cycle_day", 1)), daily_reward], GOLD)
		elif int(checkin_result.get("cycle_day", 1)) > 0:
			_spawn_floating_text("روز %d از زنجیرهٔ حضور" % int(checkin_result.get("cycle_day", 1)), TEAL)
	if session_timer == null:
		session_timer = Timer.new()
		session_timer.wait_time = 45.0
		session_timer.timeout.connect(_heartbeat)
		add_child(session_timer)
	session_timer.start()
	if notification_poll_timer == null:
		notification_poll_timer = Timer.new()
		notification_poll_timer.wait_time = 30.0
		notification_poll_timer.timeout.connect(_check_admin_notifications)
		add_child(notification_poll_timer)
	notification_poll_timer.start()
	_show_map()
	call_deferred("_retry_pending_bazaar_purchases")
	_request_push_notifications()
	await _check_admin_notifications()

func _enter_guest() -> void:
	startup_action_taken = true
	guest_mode = true
	_load_save()
	experience_initialized = true
	_guest_daily_checkin()
	cloud_current_level = clampi(cloud_current_level, 1, levels.size() + 1)
	level_index = clampi(cloud_current_level - 1, 0, max(0, levels.size() - 1))
	if session_timer != null:
		session_timer.stop()
	_show_map()
	_set_status("حالت مهمان فعال است؛ پیشرفت فقط روی همین دستگاه می‌ماند.", GOLD)

func _tehran_date_string() -> String:
	var tehran_time := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + 12600)
	return "%04d-%02d-%02d" % [tehran_time.year, tehran_time.month, tehran_time.day]

func _guest_daily_checkin() -> void:
	var today := _tehran_date_string()
	if last_checkin_date == today:
		return
	var consecutive := false
	if not last_checkin_date.is_empty():
		var previous := Time.get_datetime_dict_from_datetime_string(last_checkin_date + "T00:00:00", false)
		var current := Time.get_datetime_dict_from_datetime_string(today + "T00:00:00", false)
		var previous_stamp := Time.get_unix_time_from_datetime_dict(previous)
		var current_stamp := Time.get_unix_time_from_datetime_dict(current)
		consecutive = current_stamp - previous_stamp >= 86300.0 and current_stamp - previous_stamp <= 86500.0
	daily_streak = daily_streak + 1 if consecutive else 1
	last_checkin_date = today
	var cycle_day := ((daily_streak - 1) % 20) + 1
	var reward_by_day := {1: 20, 4: 80, 6: 180, 10: 250, 15: 500, 20: 1000}
	var reward := int(reward_by_day.get(cycle_day, 0))
	if reward > 0:
		coins += reward
		_play_sfx("complete")
		_animate_coin_reward(reward)
		_spawn_floating_text("جایزهٔ روز %d: +%d سکه" % [cycle_day, reward], GOLD)
	else:
		_spawn_floating_text("روز %d از زنجیرهٔ حضور" % cycle_day, TEAL)
	_save()

func _heartbeat() -> void:
	if not guest_mode and CloudAccount.is_authenticated():
		await CloudAccount.touch_session()
		await _check_admin_notifications()

func _check_admin_notifications() -> void:
	if notifications_poll_busy or guest_mode or not CloudAccount.is_authenticated():
		return
	notifications_poll_busy = true
	var response: Dictionary = await CloudAccount.fetch_admin_notifications()
	notifications_poll_busy = false
	if not response.get("ok", false):
		return
	var notifications = response.get("notifications", [])
	if notifications is Array:
		notification_items = notifications
	notification_unread_count = int(response.get("unread_count", 0))
	if notification_home_button != null and is_instance_valid(notification_home_button):
		notification_home_button.text = "اعلان‌ها  ·  %s اعلان خوانده‌نشده" % _format_number(notification_unread_count)

func _show_notifications() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_status("برای مشاهده اعلان‌ها وارد حساب بازی شو.", GOLD)
		return
	current_page = "notifications"
	_clear_content()
	_add_page_heading("مرکز اعلان‌ها", "پیام‌ها، درخواست‌ها، مسابقه‌ها و رویدادهای مهم بازی")
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	content_box.add_child(action_row)
	var refresh_button := _make_button("بروزرسانی", Color("#244b43"), CREAM)
	refresh_button.pressed.connect(_show_notifications)
	action_row.add_child(refresh_button)
	var settings_button := _make_button("تنظیمات اعلان", Color("#51402a"), CREAM)
	settings_button.pressed.connect(_show_notification_settings)
	action_row.add_child(settings_button)
	var mark_all_button := _make_button("خواندن همه", Color("#315b48"), CREAM)
	mark_all_button.pressed.connect(_mark_all_game_notifications_read)
	content_box.add_child(mark_all_button)

	var response: Dictionary = await CloudAccount.fetch_admin_notifications()
	if not response.get("ok", false):
		_set_status(str(response.get("error", "دریافت اعلان‌ها انجام نشد.")), RED)
		return
	notification_items = response.get("notifications", [])
	notification_unread_count = int(response.get("unread_count", 0))
	var summary := Label.new()
	summary.text = "%s اعلان خوانده‌نشده از %s اعلان" % [_format_number(notification_unread_count), _format_number(notification_items.size())]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_color_override("font_color", TEAL)
	content_box.add_child(summary)
	var filter_row := HFlowContainer.new()
	filter_row.add_theme_constant_override("h_separation", 7)
	filter_row.add_theme_constant_override("v_separation", 7)
	content_box.add_child(filter_row)
	var filter_options := [
		["all", "همه"], ["unread", "خوانده‌نشده"], ["chats", "گفتگوها"],
		["friends", "دوستی"], ["matches", "مسابقه‌ها"], ["groups", "گروه‌ها"], ["rewards", "پاداش‌ها"]
	]
	for option in filter_options:
		var filter_key := str(option[0])
		var filter_button := _make_button(str(option[1]), Color("#286b58") if notification_filter == filter_key else Color("#263d37"), CREAM)
		filter_button.custom_minimum_size = Vector2(0, 40)
		filter_button.add_theme_font_size_override("font_size", 12)
		filter_button.pressed.connect(_set_notification_filter.bind(filter_key))
		filter_row.add_child(filter_button)
	if notification_items.is_empty():
		var empty_panel := _panel(TEAL)
		content_box.add_child(empty_panel)
		var empty_label := Label.new()
		empty_label.text = "فعلاً اعلانی نداری. وقتی پیامی دریافت کنی یا اتفاق مهمی در بازی رخ بدهد، اینجا نمایش داده می‌شود."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", MUTED)
		empty_panel.add_child(empty_label)
	else:
		for item in notification_items:
			if not item is Dictionary or not _notification_matches_filter(item):
				continue
			var notification_panel := _panel(GOLD if not item.get("read_at") else Color("#31594d"))
			content_box.add_child(notification_panel)
			var notification_box := VBoxContainer.new()
			notification_box.add_theme_constant_override("separation", 7)
			notification_panel.add_child(notification_box)
			var title := Label.new()
			title.text = ("●  " if not item.get("read_at") else "○  ") + str(item.get("title", "اعلان بلدی؟"))
			title.add_theme_font_size_override("font_size", 16)
			title.add_theme_color_override("font_color", GOLD if not item.get("read_at") else CREAM)
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			notification_box.add_child(title)
			var body := Label.new()
			body.text = str(item.get("body", ""))
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body.add_theme_color_override("font_color", MUTED)
			notification_box.add_child(body)
			var open_button := _make_button("مشاهده", Color("#1c5145"), CREAM)
			open_button.custom_minimum_size.y = 42
			var notification_copy: Dictionary = item
			open_button.pressed.connect(func(): _open_game_notification(notification_copy))
			notification_box.add_child(open_button)
	var back_button := _make_button("بازگشت به نقشه", Color("#244b43"), CREAM)
	back_button.pressed.connect(_show_map)
	content_box.add_child(back_button)

func _set_notification_filter(filter_key: String) -> void:
	notification_filter = filter_key
	_show_notifications()

func _notification_matches_filter(item: Dictionary) -> bool:
	var source := str(item.get("source", ""))
	var event_key := str(item.get("event_key", ""))
	if notification_filter == "all":
		return true
	if notification_filter == "unread":
		return str(item.get("read_at", "")).is_empty()
	if notification_filter == "chats":
		return source == "baladi_friend_chat"
	if notification_filter == "friends":
		return source == "baladi_friend"
	if notification_filter == "matches":
		return source in ["baladi_duel", "baladi_meaning"]
	if notification_filter == "groups":
		return source in ["baladi_group", "baladi_group_duel"]
	if notification_filter == "rewards":
		return source in ["club_point_ledger", "club_reward_vouchers"] or source == "baladi_reward" or event_key.begins_with("reward")
	return true

func _mark_all_game_notifications_read() -> void:
	var response: Dictionary = await CloudAccount.mark_game_notifications_read()
	if not response.get("ok", false):
		_set_status(str(response.get("error", "ثبت وضعیت اعلان‌ها انجام نشد.")), RED)
		return
	await _check_admin_notifications()
	_show_notifications()

func _open_game_notification(item: Dictionary) -> void:
	var notification_id := str(item.get("id", ""))
	if not bool(item.get("read_at")):
		await CloudAccount.mark_game_notifications_read(notification_id)
	await _check_admin_notifications()
	var source := str(item.get("source", ""))
	var event_key := str(item.get("event_key", ""))
	if source == "baladi_friend_chat":
		var friendship_id := str(item.get("source_id", ""))
		var friends_result: Dictionary = await CloudAccount.get_friends_data()
		for friend in friends_result.get("friends", []):
			if friend is Dictionary and str(friend.get("id", "")) == friendship_id:
				var friend_profile: Dictionary = friend.get("profile", {})
				_open_friend_chat(friendship_id, str(friend.get("friend_id", "")), friend_profile, "notifications")
				return
		_show_friends("friends")
	elif source == "baladi_friend":
		_show_friends("incoming" if event_key == "request_received" else "friends")
	elif source == "baladi_meaning":
		_show_meaning_matches()
	elif source == "baladi_duel":
		if event_key.begins_with("invite_") or event_key == "invite_received":
			_show_duel_invites()
		else:
			_show_duel_history()
	elif source in ["baladi_group", "baladi_group_duel", "baladi_group_chat"]:
		_show_groups()
	elif source == "baladi_reward":
		_show_profile()
	else:
		_show_notifications()

func _show_notification_settings() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		return
	current_page = "notification_settings"
	_clear_content()
	_add_page_heading("تنظیمات اعلان‌ها", "انتخاب کن برای کدام رویدادها اعلان روی گوشی دریافت کنی")
	var response: Dictionary = await CloudAccount.get_notification_preferences()
	if not response.get("ok", false):
		_set_status(str(response.get("error", "تنظیمات اعلان دریافت نشد.")), RED)
		return
	var prefs: Dictionary = response.get("preferences", {})
	_add_notification_preference("درخواست‌های دوستی", "friend_requests", bool(prefs.get("friend_requests", true)))
	_add_notification_preference("پیام‌های خصوصی و استیکرها", "private_messages", bool(prefs.get("private_messages", true)))
	_add_notification_preference("دعوت مسابقهٔ دونفره", "duel_invites", bool(prefs.get("duel_invites", true)))
	_add_notification_preference("دعوت معنی کلمات", "meaning_match_invites", bool(prefs.get("meaning_match_invites", true)))
	_add_notification_preference("درخواست‌های بازی گروهی", "group_duel_requests", bool(prefs.get("group_duel_requests", true)))
	_add_notification_preference("نوبت‌های معنی کلمات", "meaning_turns", bool(prefs.get("meaning_turns", true)))
	_add_notification_preference("نتیجهٔ مسابقه‌ها", "game_results", bool(prefs.get("game_results", true)))
	_add_notification_preference("پیام‌های مدیریتی گروه", "group_leadership", bool(prefs.get("group_leadership", true)))
	_add_notification_preference("پیام‌های جدید گروه‌ها", "group_messages", bool(prefs.get("group_messages", true)))
	_add_notification_preference("پاداش‌ها", "rewards", bool(prefs.get("rewards", true)))
	_add_notification_preference("اعلان‌های مدیریتی", "admin_messages", bool(prefs.get("admin_messages", true)))
	_add_notification_preference("صدای اعلان‌ها", "sound_enabled", bool(prefs.get("sound_enabled", true)))
	_add_notification_preference("لرزش اعلان‌ها", "vibration_enabled", bool(prefs.get("vibration_enabled", true)))
	var back_button := _make_button("بازگشت به اعلان‌ها", Color("#244b43"), CREAM)
	back_button.pressed.connect(_show_notifications)
	content_box.add_child(back_button)

func _add_notification_preference(label_text: String, key: String, enabled: bool) -> void:
	var panel := _panel(Color("#31594d"))
	content_box.add_child(panel)
	var toggle := CheckBox.new()
	toggle.text = label_text
	toggle.button_pressed = enabled
	toggle.add_theme_color_override("font_color", CREAM)
	toggle.add_theme_font_size_override("font_size", 15)
	toggle.toggled.connect(func(value: bool): _save_notification_preference(key, value))
	panel.add_child(toggle)

func _save_notification_preference(key: String, enabled: bool) -> void:
	var response: Dictionary = await CloudAccount.update_notification_preferences({key: enabled})
	if not response.get("ok", false):
		_set_status(str(response.get("error", "ذخیره تنظیمات انجام نشد.")), RED)

func _logout() -> void:
	_save()
	if session_timer != null:
		session_timer.stop()
	if guest_mode:
		guest_mode = false
		_show_auth("از حالت مهمان خارج شدی.")
		return
	await CloudAccount.sign_out()
	_show_auth("از حساب کاربری خارج شدی.")

func _load_levels() -> void:
	if not FileAccess.file_exists(LEVELS_PATH):
		push_error("Level data not found: " + LEVELS_PATH)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_PATH))
	if parsed is Dictionary and parsed.get("levels") is Array:
		levels = parsed["levels"]
	if levels.is_empty():
		push_error("No valid levels found.")

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_save_path()) != OK:
		return
	coins = int(cfg.get_value("player", "coins", 100))
	diamonds = int(cfg.get_value("player", "diamonds", 0))
	name_change_count = int(cfg.get_value("player", "name_change_count", 0))
	sound_enabled = bool(cfg.get_value("player", "sound_enabled", true))
	praise_enabled = bool(cfg.get_value("player", "praise_enabled", true))
	level_index = clampi(int(cfg.get_value("player", "level_index", 0)), 0, max(0, levels.size() - 1))
	cloud_current_level = int(cfg.get_value("player", "current_level", level_index + 1))
	experience_total = int(cfg.get_value("player", "xp_total", 0))
	experience_level = clampi(int(cfg.get_value("player", "experience_level", min(500, floori(float(experience_total) / 1000.0) + 1))), 1, 500)
	display_name = _safe_player_name(cfg.get_value("player", "display_name", "بازیکن"))
	daily_streak = int(cfg.get_value("player", "daily_streak", 0))
	last_checkin_date = str(cfg.get_value("player", "last_checkin_date", ""))
	var saved_levels = cfg.get_value("player", "level_solved", {})
	if saved_levels is Dictionary:
		level_solved = saved_levels
	var saved_completed = cfg.get_value("player", "completed_levels", [])
	if saved_completed is Array:
		completed_levels = saved_completed
	var saved_bonus = cfg.get_value("player", "level_bonus_found", {})
	if saved_bonus is Dictionary:
		level_bonus_found = saved_bonus
	var saved_hints = cfg.get_value("player", "hint_history", {})
	if saved_hints is Dictionary:
		hint_history = saved_hints
	# Migrate saves from the first prototype.
	if level_solved.is_empty():
		var legacy = cfg.get_value("player", "solved", [])
		if legacy is Array and not legacy.is_empty() and not levels.is_empty():
			level_solved[str(levels[level_index].get("id", level_index + 1))] = legacy

func _player_name_with_badges(player: Dictionary, include_verified: bool = true) -> String:
	var result := _safe_player_name(player.get("display_name", null))
	if bool(player.get("has_gold_star", false)):
		result += "  ⭐"
	if include_verified and bool(player.get("is_verified", false)):
		result += "  ✓"
	return result


func _safe_player_name(value: Variant, fallback: String = "بازیکن") -> String:
	if value == null:
		return fallback
	var candidate := str(value).strip_edges()
	if candidate.is_empty() or candidate.to_lower() in ["null", "none", "<null>", "nil"]:
		return fallback
	return candidate

func _format_coin_price(value: Variant) -> String:
	return str(maxi(0, int(value)))

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "diamonds", diamonds)
	cfg.set_value("player", "name_change_count", name_change_count)
	cfg.set_value("player", "sound_enabled", sound_enabled)
	cfg.set_value("player", "praise_enabled", praise_enabled)
	cfg.set_value("player", "level_index", level_index)
	cfg.set_value("player", "level_solved", level_solved)
	cfg.set_value("player", "completed_levels", completed_levels)
	cfg.set_value("player", "current_level", cloud_current_level)
	cfg.set_value("player", "xp_total", experience_total)
	cfg.set_value("player", "experience_level", experience_level)
	cfg.set_value("player", "level_bonus_found", level_bonus_found)
	cfg.set_value("player", "hint_history", hint_history)
	cfg.set_value("player", "display_name", display_name)
	cfg.set_value("player", "daily_streak", daily_streak)
	cfg.set_value("player", "last_checkin_date", last_checkin_date)
	cfg.save(_save_path())

func _build_base() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	theme = preload("res://assets/theme/baladi_theme.tres")
	var background := TextureRect.new()
	background.texture = load("res://assets/backgrounds/ambient.svg")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.name = "MainMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 15)
	margin.add_theme_constant_override("margin_right", 15)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	page_box = VBoxContainer.new()
	page_box.name = "PageBox"
	page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_box.add_theme_constant_override("separation", 11)
	margin.add_child(page_box)

	var header_panel := _panel(Color("#416b59"))
	header_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_box.add_child(header_panel)
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 9)
	header_panel.add_child(header)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 10)
	header.add_child(brand_row)
	var brand_box := VBoxContainer.new()
	brand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_box.add_theme_constant_override("separation", 0)
	brand_row.add_child(brand_box)
	var brand := Label.new()
	brand.text = "بلدی؟"
	brand.add_theme_font_size_override("font_size", 32)
	brand.add_theme_color_override("font_color", GOLD)
	brand_box.add_child(brand)
	var tagline := Label.new()
	tagline.text = "ببین چند کلمه بلدی!"
	tagline.add_theme_font_size_override("font_size", 12)
	tagline.add_theme_color_override("font_color", MUTED)
	brand_box.add_child(tagline)

	coin_panel = _panel(Color("#b98a35"))
	coin_panel.custom_minimum_size = Vector2(96, 46)
	brand_row.add_child(coin_panel)
	var coin_row := HBoxContainer.new()
	coin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_row.add_theme_constant_override("separation", 6)
	coin_panel.add_child(coin_row)
	coin_icon_control = TextureRect.new()
	coin_icon_control.texture = load("res://assets/icons/coin.svg")
	coin_icon_control.custom_minimum_size = Vector2(27, 27)
	coin_icon_control.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	coin_icon_control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_row.add_child(coin_icon_control)
	coin_label = Label.new()
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_label.add_theme_font_size_override("font_size", 18)
	coin_label.add_theme_color_override("font_color", CREAM)
	coin_row.add_child(coin_label)

	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_END
	action_row.add_theme_constant_override("separation", 8)
	header.add_child(action_row)
	profile_button = _make_button("پروفایل", Color("#294c43"), CREAM)
	profile_button.icon = load("res://assets/icons/profile.svg")
	profile_button.add_theme_constant_override("icon_max_width", 25)
	profile_button.custom_minimum_size = Vector2(112, 44)
	profile_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	profile_button.pressed.connect(_show_profile)
	action_row.add_child(profile_button)

	exit_button = _make_button("خروج", Color("#70413b"), CREAM)
	exit_button.custom_minimum_size = Vector2(156, 44)
	exit_button.add_theme_font_size_override("font_size", 13)
	exit_button.clip_text = false
	exit_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	exit_button.pressed.connect(_logout)
	action_row.add_child(exit_button)

	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 2
	rule.color = Color("#8d7548")
	page_box.add_child(rule)

	var content_scroll := ScrollContainer.new()
	content_scroll.name = "ScreenContentScroll"
	content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	content_scroll.size_flags_stretch_ratio = 1.0
	page_box.add_child(content_scroll)
	page_content_scroll = content_scroll

	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content_box.add_theme_constant_override("separation", 12)
	content_scroll.add_child(content_box)
	stage_scroll = content_scroll

	bottom_nav_panel = PanelContainer.new()
	bottom_nav_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_nav_panel.visible = false
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = Color("#102b26")
	nav_style.border_color = Color("#345b4d")
	nav_style.set_border_width_all(1)
	nav_style.set_corner_radius_all(18)
	nav_style.content_margin_left = 6
	nav_style.content_margin_right = 6
	nav_style.content_margin_top = 6
	nav_style.content_margin_bottom = 6
	bottom_nav_panel.add_theme_stylebox_override("panel", nav_style)
	page_box.add_child(bottom_nav_panel)
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 5)
	bottom_nav_panel.add_child(nav_row)
	var nav_specs := [
		["map", "مراحل", _show_map],
		["friends", "دوستان", _show_friends],
		["groups", "گروه‌ها", _show_groups],
		["global_chat", "گفت‌وگو", _show_global_chat],
		["leaderboard", "رتبه‌بندی", _show_leaderboard]
	]
	for spec in nav_specs:
		var nav_button := _make_button(str(spec[1]), Color("#173a32"), MUTED)
		nav_button.custom_minimum_size = Vector2(0, 44)
		nav_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav_button.add_theme_font_size_override("font_size", 11)
		nav_button.pressed.connect(spec[2])
		nav_row.add_child(nav_button)
		bottom_nav_buttons[str(spec[0])] = nav_button

	trace_line = Line2D.new()
	trace_line.width = 8.5
	trace_line.default_color = GOLD
	var trace_gradient := Gradient.new()
	trace_gradient.colors = PackedColorArray([Color("#f4d48e"), Color("#55c6b5")])
	trace_line.gradient = trace_gradient
	trace_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trace_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	trace_line.joint_mode = Line2D.LINE_JOINT_ROUND
	trace_line.z_index = 50
	trace_line.antialiased = true
	trace_line.visible = false
	add_child(trace_line)
	coin_label.text = "%d" % coins

func _refresh_bottom_nav() -> void:
	if bottom_nav_buttons.is_empty():
		return
	var active_page := current_page
	if current_page == "group_chat":
		active_page = "groups"
	elif current_page == "friend_chat":
		active_page = "friends"
	elif current_page == "game":
		active_page = "map"
	for page_key in bottom_nav_buttons.keys():
		var nav_button: Button = bottom_nav_buttons[page_key]
		if not is_instance_valid(nav_button):
			continue
		var active := str(page_key) == active_page
		var base := StyleBoxFlat.new()
		base.bg_color = Color("#745c31") if active else Color("#173a32")
		base.border_color = GOLD if active else Color("#2d5146")
		base.set_border_width_all(1)
		base.set_corner_radius_all(12)
		base.content_margin_left = 4
		base.content_margin_right = 4
		base.content_margin_top = 6
		base.content_margin_bottom = 6
		nav_button.add_theme_stylebox_override("normal", base)
		var hover := base.duplicate()
		hover.bg_color = base.bg_color.lightened(0.10)
		nav_button.add_theme_stylebox_override("hover", hover)
		var pressed := base.duplicate()
		pressed.bg_color = base.bg_color.darkened(0.12)
		nav_button.add_theme_stylebox_override("pressed", pressed)
		nav_button.add_theme_color_override("font_color", GOLD if active else MUTED)
		nav_button.add_theme_color_override("font_hover_color", CREAM)

func _add_page_heading(title_text: String, subtitle_text: String = "") -> void:
	var heading_panel := _panel(Color("#9a7b42"))
	heading_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(heading_panel)
	var heading_body := VBoxContainer.new()
	heading_body.add_theme_constant_override("separation", 4)
	heading_panel.add_child(heading_body)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", GOLD)
	heading_body.add_child(title)
	if not subtitle_text.is_empty():
		var subtitle := Label.new()
		subtitle.text = subtitle_text
		subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		subtitle.add_theme_font_size_override("font_size", 12)
		subtitle.add_theme_color_override("font_color", MUTED)
		heading_body.add_child(subtitle)

func _play_page_entry() -> void:
	if content_box == null or not is_instance_valid(content_box):
		return
	content_box.modulate.a = 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(content_box, "modulate:a", 1.0, 0.22)

func _clear_content() -> void:
	if page_content_scroll != null and is_instance_valid(page_content_scroll):
		page_content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if content_box != null and is_instance_valid(content_box):
		content_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	current_stage_button = null
	if stage_jump_tween != null and stage_jump_tween.is_valid():
		stage_jump_tween.kill()
	if stage_jump_button != null and is_instance_valid(stage_jump_button):
		stage_jump_button.visible = false
	if proverb_floating_button != null and is_instance_valid(proverb_floating_button):
		proverb_floating_button.visible = false
	if proverb_floating_hint != null and is_instance_valid(proverb_floating_hint):
		proverb_floating_hint.visible = false
	if proverb_hint_tween != null and proverb_hint_tween.is_valid():
		proverb_hint_tween.kill()
	if proverb_floating_tween != null and proverb_floating_tween.is_valid():
		proverb_floating_tween.kill()
	if bottom_nav_panel != null and is_instance_valid(bottom_nav_panel):
		bottom_nav_panel.visible = current_page != "auth"
		_refresh_bottom_nav()
	stage_scroll = null
	stage_touch_active = false
	is_dragging = false
	active_pointer = -1
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	if friend_chat_poll_timer != null:
		friend_chat_poll_timer.stop()
	chat_messages_box = null
	friend_chat_scroll = null
	friend_chat_messages_box = null
	chat_scroll_container = null
	chat_input = null
	chat_status_label = null
	trace_line.clear_points()
	trace_line.visible = false
	for child in content_box.get_children():
		child.queue_free()
	call_deferred("_play_page_entry")

func _add_section_art(asset_path: String, height: float = 104.0) -> void:
	if content_box == null or not is_instance_valid(content_box):
		return
	var art_panel := PanelContainer.new()
	art_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color("#183d35")
	art_style.border_color = Color("#8d7548")
	art_style.set_border_width_all(1)
	art_style.set_corner_radius_all(18)
	art_panel.add_theme_stylebox_override("panel", art_style)
	content_box.add_child(art_panel)
	var art := TextureRect.new()
	art.texture = load("res://" + asset_path)
	art.custom_minimum_size = Vector2(0, height)
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_panel.add_child(art)

func _show_auth(message: String = "") -> void:
	current_page = "auth"
	_clear_content()
	auth_signup_mode = false
	if exit_button != null:
		exit_button.visible = false
	if profile_button != null:
		profile_button.visible = false
	coin_panel.visible = false
	if CloudAccount.has_saved_session():
		var saved_mascot := TextureRect.new()
		saved_mascot.texture = load("res://assets/characters/mascot.svg")
		saved_mascot.custom_minimum_size = Vector2(112, 112)
		saved_mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		saved_mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		saved_mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		saved_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content_box.add_child(saved_mascot)
		var saved_heading := Label.new()
		saved_heading.text = "خوش برگشتی!"
		saved_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		saved_heading.add_theme_font_size_override("font_size", 27)
		saved_heading.add_theme_color_override("font_color", GOLD)
		content_box.add_child(saved_heading)
		var saved_panel := _panel(Color("#8e7544"))
		content_box.add_child(saved_panel)
		var saved_intro := Label.new()
		saved_intro.text = "حساب قبلی روی این گوشی ذخیره شده است. نیازی به وارد کردن دوباره ایمیل و رمز عبور نیست."
		saved_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		saved_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		saved_intro.add_theme_font_size_override("font_size", 13)
		saved_intro.add_theme_color_override("font_color", CREAM)
		saved_panel.add_child(saved_intro)
		var retry_saved_button := _make_button("تلاش دوباره برای ورود خودکار", Color("#385b75"), CREAM)
		retry_saved_button.disabled = startup_restore_in_progress
		retry_saved_button.pressed.connect(_retry_saved_login)
		content_box.add_child(retry_saved_button)
		var saved_guest_button := _make_button("ورود مهمان", Color("#294c43"), GOLD)
		saved_guest_button.pressed.connect(_show_guest_warning)
		content_box.add_child(saved_guest_button)
		auth_status_label = Label.new()
		auth_status_label.text = message
		auth_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		auth_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		auth_status_label.add_theme_color_override("font_color", RED if not message.is_empty() and not startup_restore_in_progress else GOLD)
		content_box.add_child(auth_status_label)
		return
	var auth_mascot := TextureRect.new()
	auth_mascot.texture = load("res://assets/characters/mascot.svg")
	auth_mascot.custom_minimum_size = Vector2(104, 104)
	auth_mascot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	auth_mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	auth_mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	auth_mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_box.add_child(auth_mascot)
	var heading := Label.new()
	heading.text = "خوش آمدی!"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)

	var intro_panel := _panel(Color("#8e7544"))
	content_box.add_child(intro_panel)
	var intro := Label.new()
	intro.text = "برای ذخیره دائمی پیشرفتت، وارد حساب کاربری شو."
	intro.autowrap_mode = TextServer.AUTOWRAP_OFF
	intro.add_theme_font_size_override("font_size", 12)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_theme_color_override("font_color", CREAM)
	intro_panel.add_child(intro)
	var form := _panel()
	content_box.add_child(form)
	var fields := VBoxContainer.new()
	fields.add_theme_constant_override("separation", 10)
	form.add_child(fields)

	auth_name_input = LineEdit.new()
	auth_name_input.placeholder_text = "نام نمایشی"
	auth_name_input.custom_minimum_size.y = 48
	auth_name_input.visible = false
	_style_input(auth_name_input)
	fields.add_child(auth_name_input)

	auth_referral_input = LineEdit.new()
	auth_referral_input.placeholder_text = "کد دعوت دوست (اختیاری)"
	auth_referral_input.custom_minimum_size.y = 48
	auth_referral_input.visible = false
	_style_input(auth_referral_input)
	fields.add_child(auth_referral_input)

	auth_email_input = LineEdit.new()
	auth_email_input.placeholder_text = "ایمیل حساب کاربری"
	auth_email_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	auth_email_input.custom_minimum_size.y = 48
	_style_input(auth_email_input)
	fields.add_child(auth_email_input)

	auth_password_input = LineEdit.new()
	auth_password_input.placeholder_text = "رمز عبور"
	auth_password_input.secret = true
	auth_password_input.custom_minimum_size.y = 48
	_style_input(auth_password_input)
	fields.add_child(auth_password_input)

	auth_login_button = _make_button("ورود به حساب", Color("#287c68"), CREAM)
	auth_login_button.disabled = startup_restore_in_progress
	auth_login_button.pressed.connect(_on_login_pressed)
	_set_icons8_home_button_icon(auth_login_button, "icons8_auth_login", "https://img.icons8.com/fluency/96/login-rounded-right.png")
	fields.add_child(auth_login_button)

	auth_mode_toggle_button = _make_button("ساخت حساب جدید", Color("#a77a35"), Color("#172b25"))
	auth_mode_toggle_button.disabled = startup_restore_in_progress
	auth_mode_toggle_button.pressed.connect(_toggle_signup_mode)
	_set_icons8_home_button_icon(auth_mode_toggle_button, "icons8_auth_signup", "https://img.icons8.com/fluency/96/add-user-male.png")
	fields.add_child(auth_mode_toggle_button)

	if CloudAccount.has_saved_session() and not startup_restore_in_progress:
		var retry_button := _make_button("تلاش دوباره برای ورود خودکار", Color("#385b75"), CREAM)
		retry_button.pressed.connect(_retry_saved_login)
		fields.add_child(retry_button)
	var guest_button := _make_button("ورود مهمان", Color("#294c43"), GOLD)
	guest_button.pressed.connect(_show_guest_warning)
	_set_icons8_home_button_icon(guest_button, "icons8_auth_guest", "https://img.icons8.com/fluency/96/user-shield.png")
	fields.add_child(guest_button)

	var legal_row := HBoxContainer.new()
	legal_row.add_theme_constant_override("separation", 8)
	legal_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(legal_row)
	var privacy_button := _make_button("حریم خصوصی", Color("#23483f"), CREAM)
	privacy_button.custom_minimum_size.y = 43
	privacy_button.add_theme_font_size_override("font_size", 12)
	_set_icons8_home_button_icon(privacy_button, "icons8_auth_privacy", "https://img.icons8.com/fluency/96/privacy.png")
	privacy_button.pressed.connect(func():
		legal_return_to_auth = true
		_show_privacy_info()
	)
	legal_row.add_child(privacy_button)
	var terms_button := _make_button("ضوابط و قوانین", Color("#385b75"), CREAM)
	terms_button.custom_minimum_size.y = 43
	terms_button.add_theme_font_size_override("font_size", 12)
	_set_icons8_home_button_icon(terms_button, "icons8_auth_terms", "https://img.icons8.com/fluency/96/rules.png")
	terms_button.pressed.connect(func():
		legal_return_to_auth = true
		_show_terms_and_rules()
	)
	legal_row.add_child(terms_button)

	auth_status_label = Label.new()
	auth_status_label.text = message
	auth_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auth_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	auth_status_label.add_theme_color_override("font_color", RED if not message.is_empty() else MUTED)
	content_box.add_child(auth_status_label)

func _retry_saved_login() -> void:
	startup_action_taken = true
	if auth_status_label != null:
		auth_status_label.text = "در حال بازیابی نشست ذخیره‌شده…"
		auth_status_label.add_theme_color_override("font_color", GOLD)
	var restored: bool = await CloudAccount.restore_session()
	if restored:
		await _enter_game()
	else:
		if not CloudAccount.has_saved_session():
			_show_auth("نشست ذخیره‌شده معتبر نیست. لطفاً دوباره وارد شو.")
		elif auth_status_label != null:
			auth_status_label.text = "ورود خودکار انجام نشد. اتصال اینترنت را بررسی کن یا دوباره تلاش کن."
			auth_status_label.add_theme_color_override("font_color", RED)

func _show_guest_warning() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.015, 0.055, 0.048, 0.78)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 180
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18
	center.offset_right = -18
	overlay.add_child(center)

	var card := _panel(GOLD)
	card.custom_minimum_size = Vector2(300, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 13)
	card.add_child(body)

	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/icons/profile.svg")
	emblem.custom_minimum_size = Vector2(52, 52)
	emblem.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(emblem)

	var title := Label.new()
	title.text = "ورود به‌صورت مهمان"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", GOLD)
	body.add_child(title)

	var description := Label.new()
	description.text = "پیشرفت و سکه‌ها فقط روی همین دستگاه ذخیره می‌شوند. با حذف داده‌های بازی ممکن است از بین بروند. برای نگهداری دائمی، با حساب alishams.ir وارد شو."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 15)
	description.add_theme_color_override("font_color", CREAM)
	body.add_child(description)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	body.add_child(actions)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	back.pressed.connect(overlay.queue_free)
	actions.add_child(back)
	var proceed := _make_button("ادامه مهمان", Color("#287c68"), CREAM)
	proceed.pressed.connect(func():
		overlay.queue_free()
		_enter_guest()
	)
	actions.add_child(proceed)

	card.modulate.a = 0.0
	card.scale = Vector2(0.94, 0.94)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, 0.18)
	tween.tween_property(card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _toggle_signup_mode() -> void:
	auth_signup_mode = not auth_signup_mode
	auth_name_input.visible = auth_signup_mode
	auth_referral_input.visible = auth_signup_mode
	auth_login_button.text = "ثبت‌نام و ساخت حساب" if auth_signup_mode else "ورود به حساب"
	auth_mode_toggle_button.text = "بازگشت به ورود" if auth_signup_mode else "ساخت حساب جدید"
	_set_icons8_home_button_icon(auth_login_button, "icons8_auth_login" if not auth_signup_mode else "icons8_auth_signup_submit", "https://img.icons8.com/fluency/96/login-rounded-right.png" if not auth_signup_mode else "https://img.icons8.com/fluency/96/add-user-male.png")
	_set_icons8_home_button_icon(auth_mode_toggle_button, "icons8_auth_back_login" if auth_signup_mode else "icons8_auth_signup", "https://img.icons8.com/fluency/96/undo.png" if auth_signup_mode else "https://img.icons8.com/fluency/96/add-user-male.png")
	auth_status_label.text = "نام نمایشی را هم وارد کن." if auth_signup_mode else "ایمیل و رمز عبور حساب را وارد کن."
	auth_status_label.add_theme_color_override("font_color", MUTED)

func _on_login_pressed() -> void:
	startup_action_taken = true
	if auth_signup_mode:
		await _on_signup_pressed()
		return
	if auth_email_input.text.strip_edges().is_empty() or auth_password_input.text.is_empty():
		auth_status_label.text = "ایمیل و رمز عبور را وارد کن."
		auth_status_label.add_theme_color_override("font_color", RED)
		return
	auth_status_label.text = "در حال ورود به حساب…"
	var result: Dictionary = await CloudAccount.sign_in(auth_email_input.text, auth_password_input.text)
	if not result.get("ok", false):
		auth_status_label.text = str(result.get("error", "ورود انجام نشد."))
		auth_status_label.add_theme_color_override("font_color", RED)
		return
	await _enter_game()

func _on_signup_pressed() -> void:
	startup_action_taken = true
	if auth_name_input.text.strip_edges().length() < 2 or auth_email_input.text.strip_edges().is_empty() or auth_password_input.text.length() < 8:
		auth_status_label.text = "نام، ایمیل و رمز عبور حداقل ۸ نویسه‌ای را وارد کن."
		auth_status_label.add_theme_color_override("font_color", RED)
		return
	auth_status_label.text = "در حال ساخت حساب…"
	var result: Dictionary = await CloudAccount.sign_up(auth_email_input.text, auth_password_input.text, auth_name_input.text, auth_referral_input.text.strip_edges())
	if not result.get("ok", false):
		auth_status_label.text = str(result.get("error", "ساخت حساب انجام نشد."))
		auth_status_label.add_theme_color_override("font_color", RED)
		return
	if result.get("confirmed", false):
		await _enter_game()
		var name_result: Dictionary = await CloudAccount.update_profile_name(auth_name_input.text.strip_edges())
		if name_result.get("ok", false):
			_apply_cloud_profile(name_result.get("profile", {}))
	else:
		auth_status_label.text = "اگر با این ایمیل قبلاً حساب ساخته‌ای، از «ورود به حساب» استفاده کن. اگر حساب جدید می‌سازی، صندوق ورودی و هرزنامه را برای پیام تأیید بررسی کن."
		auth_status_label.add_theme_color_override("font_color", MUTED)

func _apply_cloud_profile(profile: Dictionary) -> void:
	coins = int(profile.get("coins", coins))
	is_verified = bool(profile.get("is_verified", is_verified))
	diamonds = int(profile.get("diamonds", diamonds))
	name_change_count = int(profile.get("name_change_count", name_change_count))
	var profile_name = profile.get("display_name", null)
	account_player_tag = str(profile.get("player_tag", account_player_tag))
	if profile_name != null and not str(profile_name).strip_edges().is_empty():
		display_name = str(profile_name)
	elif display_name.is_empty():
		display_name = CloudAccount.display_name if not CloudAccount.display_name.is_empty() else "بازیکن"
	daily_streak = int(profile.get("daily_streak", daily_streak))
	last_checkin_date = str(profile.get("last_checkin_date", last_checkin_date))
	var new_avatar_path = profile.get("avatar_path", avatar_path)
	avatar_path = "" if new_avatar_path == null else str(new_avatar_path)
	avatar_unlocked = bool(profile.get("avatar_unlocked", avatar_unlocked))
	equipped_frame_id = str(profile.get("equipped_frame_id", equipped_frame_id))
	equipped_avatar_id = str(profile.get("equipped_avatar_id", equipped_avatar_id))
	has_gold_star = bool(profile.get("has_gold_star", has_gold_star))
	wins = int(profile.get("wins", wins))
	losses = int(profile.get("losses", losses))
	meaning_wins = int(profile.get("meaning_wins", meaning_wins))
	meaning_losses = int(profile.get("meaning_losses", meaning_losses))
	# Keep legacy profile flags from re-locking the public chat.
	chat_unlocked = true
	cloud_current_level = int(profile.get("current_level", cloud_current_level))
	var previous_experience_level := experience_level
	experience_total = int(profile.get("xp_total", experience_total))
	experience_level = clampi(int(profile.get("experience_level", min(500, floori(float(experience_total) / 1000.0) + 1))), 1, 500)
	if experience_initialized and experience_level > previous_experience_level:
		_show_experience_level_up(experience_level)
	var remote_completed = profile.get("completed_levels", completed_levels)
	if remote_completed is Array:
		completed_levels = remote_completed.duplicate()
	_reconcile_completed_levels_with_progress()
	levels_completed_count = maxi(levels_completed_count, int(profile.get("levels_completed", completed_levels.size())))
	_save()
	_update_controls()

func _reconcile_completed_levels_with_progress() -> void:
	# Normalize IDs from cloud/local saves: JSON may return numeric IDs as strings.
	# Also rebuild every stage before current_level as completed, even when the
	# legacy array is only partially populated.
	var normalized: Array[int] = []
	for raw_stage_id in completed_levels:
		var stage_id := int(raw_stage_id)
		if stage_id >= 1 and stage_id <= levels.size() and not normalized.has(stage_id):
			normalized.append(stage_id)
	var last_completed := mini(cloud_current_level - 1, levels.size())
	for stage_id in range(1, last_completed + 1):
		if not normalized.has(stage_id):
			normalized.append(stage_id)
	normalized.sort()
	completed_levels = normalized
	levels_completed_count = maxi(levels_completed_count, completed_levels.size())


func _show_map() -> void:
	_reconcile_completed_levels_with_progress()
	current_page = "map"
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	if duel_poll_timer != null:
		duel_poll_timer.stop()
	if meaning_poll_timer != null:
		meaning_poll_timer.stop()
	duel_mode = false
	duel_match_id = ""
	_clear_content()
	if exit_button != null:
		exit_button.visible = true
		exit_button.text = "خروج مهمان" if guest_mode else "خروج از حساب"
	if profile_button != null:
		profile_button.visible = true
	coin_panel.visible = true
	coin_label.text = "%d" % coins

	_add_page_heading("نقشه مراحل", "%d مرحله برای کشف واژه‌ها و سرزمین‌های تازه" % levels.size())
	var greeting_panel := _panel(Color("#9a8050"))
	greeting_panel.add_theme_constant_override("separation", 0)
	content_box.add_child(greeting_panel)
	var greeting := Label.new()
	greeting.text = "سلام، %s! آماده‌ای؟" % display_name
	greeting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	greeting.add_theme_font_size_override("font_size", 17)
	greeting.add_theme_color_override("font_color", GOLD)
	greeting_panel.add_child(greeting)

	var action_row := HBoxContainer.new()
	action_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_theme_constant_override("separation", 10)
	content_box.add_child(action_row)
	var incoming_duels := _make_button("درخواست‌های مسابقه\nدعوت‌های دریافتی", Color("#173d43"), CREAM)
	incoming_duels.custom_minimum_size = Vector2(0, 76)
	incoming_duels.add_theme_font_size_override("font_size", 14)
	_style_home_action_button(incoming_duels, Color("#6ca9b4"))
	_set_icons8_home_button_icon(incoming_duels, "icons8_trophy", "https://img.icons8.com/3d-fluency/94/trophy.png")
	incoming_duels.pressed.connect(_show_duel_invites)
	action_row.add_child(incoming_duels)
	_update_duel_invite_badge(incoming_duels)

	var notifications_home := _make_button("اعلان‌ها  ·  %d اعلان خوانده‌نشده" % notification_unread_count, Color("#244b43"), CREAM)
	notifications_home.custom_minimum_size = Vector2(0, 54)
	notifications_home.add_theme_font_size_override("font_size", 15)
	notifications_home.pressed.connect(_show_notifications)
	content_box.add_child(notifications_home)
	notification_home_button = notifications_home
	_set_icons8_home_button_icon(notifications_home, "icons8_notification", "https://img.icons8.com/3d-fluency/94/appointment-reminders.png")
	var matchmaking_home := _make_button("حریف‌یابی آنلاین\nپیدا کردن رقیب", Color("#51402a"), CREAM)
	matchmaking_home.custom_minimum_size = Vector2(0, 76)
	matchmaking_home.add_theme_font_size_override("font_size", 14)
	_style_home_action_button(matchmaking_home, GOLD)
	_set_icons8_home_button_icon(matchmaking_home, "icons8_battle", "https://img.icons8.com/fluent/96/battle.png")
	matchmaking_home.pressed.connect(_show_matchmaking)
	action_row.add_child(matchmaking_home)
	var meaning_home := _make_button("⚔  نبرد واژه‌ها\nچالش آنلاین معنی کلمات  ·  دونفره\nوارد میدان شو و مهارتت را ثابت کن", Color("#174b42"), CREAM)
	meaning_home.custom_minimum_size = Vector2(0, 112)
	meaning_home.add_theme_font_size_override("font_size", 17)
	meaning_home.add_theme_constant_override("line_spacing", 5)
	meaning_home.alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning_home.clip_text = false
	var meaning_home_style := StyleBoxFlat.new()
	meaning_home_style.bg_color = Color("#123c35")
	meaning_home_style.border_color = Color("#d6b66e")
	meaning_home_style.set_border_width_all(2)
	meaning_home_style.set_corner_radius_all(22)
	meaning_home_style.shadow_color = Color(0.82, 0.62, 0.24, 0.30)
	meaning_home_style.shadow_size = 13
	meaning_home_style.shadow_offset = Vector2(0, 5)
	meaning_home_style.content_margin_left = 18
	meaning_home_style.content_margin_right = 18
	meaning_home_style.content_margin_top = 12
	meaning_home_style.content_margin_bottom = 12
	meaning_home.add_theme_stylebox_override("normal", meaning_home_style)
	var meaning_home_hover := meaning_home_style.duplicate()
	meaning_home_hover.bg_color = Color("#1b584c")
	meaning_home_hover.border_color = Color("#f3d994")
	meaning_home_hover.shadow_size = 17
	meaning_home.add_theme_stylebox_override("hover", meaning_home_hover)
	var meaning_home_pressed := meaning_home_style.duplicate()
	meaning_home_pressed.bg_color = Color("#0d302b")
	meaning_home_pressed.shadow_size = 4
	meaning_home.add_theme_stylebox_override("pressed", meaning_home_pressed)
	meaning_home.pressed.connect(_show_meaning_matches)
	content_box.add_child(meaning_home)
	_set_icons8_home_button_icon(meaning_home, "icons8_meaning_challenge", "https://img.icons8.com/3d-fluency/96/trophy.png")
	var meaning_home_glow := ColorRect.new()
	meaning_home_glow.color = Color(0.92, 0.75, 0.38, 0.18)
	meaning_home_glow.custom_minimum_size = Vector2(0, 2)
	meaning_home_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meaning_home.add_child(meaning_home_glow)
	var meaning_home_tween := create_tween().set_loops()
	meaning_home_tween.tween_property(meaning_home, "modulate", Color(1.0, 1.0, 1.0, 0.94), 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	meaning_home_tween.tween_property(meaning_home, "modulate", Color(1.0, 1.0, 1.0, 1.0), 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var diamond_row := HBoxContainer.new()
	diamond_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diamond_row.add_theme_constant_override("separation", 7)
	var diamond_icon := TextureRect.new()
	diamond_icon.texture = load("res://assets/icons/diamond.svg")
	diamond_icon.custom_minimum_size = Vector2(25, 25)
	diamond_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	diamond_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	diamond_row.add_child(diamond_icon)
	var diamond_label := Label.new()
	diamond_label.text = "%d الماس" % diamonds
	diamond_label.add_theme_color_override("font_color", TEAL)
	diamond_label.add_theme_font_size_override("font_size", 15)
	diamond_row.add_child(diamond_label)
	content_box.add_child(diamond_row)

	var coin_shop_home := _make_button("🪙  فروشگاه سکه  ·  خرید بسته‌های سکه", Color("#765a31"), CREAM)
	coin_shop_home.custom_minimum_size = Vector2(0, 50)
	coin_shop_home.add_theme_font_size_override("font_size", 15)
	coin_shop_home.pressed.connect(func(): _show_coin_shop("map"))
	content_box.add_child(coin_shop_home)

	var special_offer_panel := _panel(Color("#e0b85b"))
	var offer_style := StyleBoxFlat.new()
	offer_style.bg_color = Color("#183b32")
	offer_style.border_color = Color("#e0b85b")
	offer_style.set_border_width_all(2)
	offer_style.set_corner_radius_all(22)
	offer_style.shadow_color = Color(0.82, 0.55, 0.12, 0.28)
	offer_style.shadow_size = 12
	offer_style.shadow_offset = Vector2(0, 5)
	offer_style.content_margin_left = 13
	offer_style.content_margin_right = 13
	offer_style.content_margin_top = 12
	offer_style.content_margin_bottom = 12
	special_offer_panel.add_theme_stylebox_override("panel", offer_style)
	special_offer_panel.add_theme_constant_override("separation", 9)
	content_box.add_child(special_offer_panel)

	var offer_header := HBoxContainer.new()
	offer_header.alignment = BoxContainer.ALIGNMENT_CENTER
	offer_header.add_theme_constant_override("separation", 20)
	special_offer_panel.add_child(offer_header)
	var offer_crown := TextureRect.new()
	offer_crown.custom_minimum_size = Vector2(38, 38)
	offer_crown.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	offer_crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	offer_header.add_child(offer_crown)
	_set_icons8_offer_art(offer_crown, "icons8_offer_crown", "https://img.icons8.com/3d-fluency/96/crown.png")
	var offer_sparkle := TextureRect.new()
	offer_sparkle.custom_minimum_size = Vector2(34, 34)
	offer_sparkle.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	offer_sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	offer_header.add_child(offer_sparkle)
	_set_icons8_offer_art(offer_sparkle, "icons8_offer_sparkle", "https://img.icons8.com/3d-fluency/96/sparkling.png")
	var offer_gem := TextureRect.new()
	offer_gem.custom_minimum_size = Vector2(36, 36)
	offer_gem.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	offer_gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	offer_header.add_child(offer_gem)
	_set_icons8_offer_art(offer_gem, "icons8_offer_diamond", "https://img.icons8.com/3d-fluency/96/diamond.png")

	home_special_offer_button = _make_button("پیشنهاد ویژه  •  ۱۰۰٬۰۰۰ سکه  •  دریافت قیمت…  •  خرید", Color("#b77b22"), Color("#fff8df"))
	home_special_offer_button.custom_minimum_size = Vector2(0, 66)
	home_special_offer_button.add_theme_font_size_override("font_size", 12)
	home_special_offer_button.add_theme_constant_override("icon_max_width", 38)
	_set_icons8_coin_shop_button_icon(home_special_offer_button, "icons8_home_special_100k_coins", "https://img.icons8.com/3d-fluency/96/coins.png")
	home_special_offer_button.pressed.connect(_start_bazaar_purchase.bind("coins_100000"))
	special_offer_panel.add_child(home_special_offer_button)

	var offer_glow := ColorRect.new()
	offer_glow.color = Color(1.0, 0.78, 0.32, 0.16)
	offer_glow.custom_minimum_size = Vector2(0, 2)
	offer_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_offer_panel.add_child(offer_glow)
	var offer_glow_tween := create_tween().set_loops()
	offer_glow_tween.tween_property(offer_glow, "modulate:a", 0.65, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	offer_glow_tween.tween_property(offer_glow, "modulate:a", 0.16, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_refresh_coin_shop_buttons()

	var free_coins_home := _make_button("🎁  سکه رایگان  ·  دعوت دوستان و مأموریت‌ها", Color("#28664e"), CREAM)
	free_coins_home.custom_minimum_size = Vector2(0, 50)
	free_coins_home.add_theme_font_size_override("font_size", 15)
	free_coins_home.pressed.connect(_show_free_coins)
	content_box.add_child(free_coins_home)

	var word_treasure_home := _make_button("گنجینه کلمات پیدا شده  ·  ثبت واژه‌ها و دریافت هدایا", Color("#315c55"), CREAM)
	word_treasure_home.custom_minimum_size = Vector2(0, 54)
	word_treasure_home.add_theme_font_size_override("font_size", 14)
	word_treasure_home.add_theme_constant_override("icon_max_width", 48)
	word_treasure_home.pressed.connect(_show_word_treasure)
	content_box.add_child(word_treasure_home)
	_set_icons8_home_button_icon(word_treasure_home, "icons8_word_treasure_chest", "https://img.icons8.com/3d-fluency/96/book.png")

	if CloudAccount.user_id == "20e3df23-9f5a-4d88-8adc-093f75feb5df" and CloudAccount.user_email.to_lower() == "theslyapex@gmail.com":
		var admin_rewards_home := _make_button("🛡️  مدیریت پاداش‌های سکه", Color("#574b2b"), CREAM)
		admin_rewards_home.custom_minimum_size = Vector2(0, 48)
		admin_rewards_home.add_theme_font_size_override("font_size", 14)
		admin_rewards_home.pressed.connect(_show_admin_coin_rewards)
		content_box.add_child(admin_rewards_home)

	var guide_panel := _panel(Color("#927a48"))
	guide_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(guide_panel)
	var guide_box := VBoxContainer.new()
	guide_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_box.add_theme_constant_override("separation", 5)
	guide_panel.add_child(guide_box)
	var guide_title := Label.new()
	guide_title.text = "سفر تو ادامه دارد"
	guide_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_title.add_theme_font_size_override("font_size", 17)
	guide_title.add_theme_color_override("font_color", GOLD)
	guide_box.add_child(guide_title)
	var guide_text := Label.new()
	guide_text.text = "هر ۲۰ مرحله، سرزمینی تازه با رازها و واژه‌های جدید پیش روی توست."
	guide_text.custom_minimum_size = Vector2(0, 34)
	guide_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide_text.add_theme_font_size_override("font_size", 13)
	guide_text.add_theme_color_override("font_color", CREAM)
	guide_box.add_child(guide_text)

	var map_frame := _panel(Color("#9a8050"))
	map_frame.add_theme_constant_override("separation", 0)
	content_box.add_child(map_frame)
	var map_art := TextureRect.new()
	map_art.texture = load("res://assets/backgrounds/wordlands-cinematic.jpg")
	map_art.custom_minimum_size = Vector2(0, 154)
	map_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(map_art)

	var completed_count := completed_levels.size()
	var progress_panel := _panel()
	content_box.add_child(progress_panel)
	var progress_box := VBoxContainer.new()
	progress_box.add_theme_constant_override("separation", 7)
	progress_panel.add_child(progress_box)
	var progress_text := Label.new()
	progress_text.text = "پیشرفت تو  ·  %d از %d مرحله" % [completed_count, levels.size()]
	progress_text.add_theme_color_override("font_color", GOLD)
	progress_text.add_theme_font_size_override("font_size", 15)
	progress_box.add_child(progress_text)
	var progress := ProgressBar.new()
	progress.min_value = 0
	progress.max_value = max(1, levels.size())
	progress.value = completed_count
	progress.show_percentage = false
	progress.custom_minimum_size.y = 12
	progress_box.add_child(progress)

	var experience_panel := _panel(Color("#a77a35"))
	content_box.add_child(experience_panel)
	var experience_box := VBoxContainer.new()
	experience_box.add_theme_constant_override("separation", 6)
	experience_panel.add_child(experience_box)
	var experience_title := Label.new()
	experience_title.text = "سطح تجربه  ·  سطح %d" % experience_level
	experience_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	experience_title.add_theme_font_size_override("font_size", 17)
	experience_title.add_theme_color_override("font_color", GOLD)
	experience_box.add_child(experience_title)
	var experience_detail := Label.new()
	if experience_level >= 500:
		experience_detail.text = "به بالاترین سطح تجربه رسیدی!  ·  %s XP" % _format_coin_price(experience_total)
	else:
		experience_detail.text = "%s از ۱٬۰۰۰ XP تا سطح بعدی" % _format_coin_price(experience_total % 1000)
	experience_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	experience_detail.add_theme_font_size_override("font_size", 12)
	experience_detail.add_theme_color_override("font_color", CREAM)
	experience_box.add_child(experience_detail)
	var experience_progress := ProgressBar.new()
	experience_progress.min_value = 0
	experience_progress.max_value = 1000
	experience_progress.value = 1000 if experience_level >= 500 else experience_total % 1000
	experience_progress.show_percentage = false
	experience_progress.custom_minimum_size.y = 9
	experience_box.add_child(experience_progress)

	var utility_row := HBoxContainer.new()
	utility_row.add_theme_constant_override("separation", 9)
	content_box.add_child(utility_row)
	var shop_nav := _make_button("فروشگاه شخصی‌سازی", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(shop_nav, "icons8_map_cosmetic_shop", "https://img.icons8.com/fluency/96/shop.png")
	shop_nav.custom_minimum_size = Vector2(0, 48)
	shop_nav.pressed.connect(_show_cosmetic_shop)
	utility_row.add_child(shop_nav)
	var settings_nav := _make_button("تنظیمات", Color("#245448"), CREAM)
	_set_icons8_home_button_icon(settings_nav, "icons8_map_settings", "https://img.icons8.com/fluency/96/settings.png")
	settings_nav.custom_minimum_size = Vector2(0, 48)
	settings_nav.pressed.connect(_show_settings)
	utility_row.add_child(settings_nav)

	var support_button := _make_button("پشتیبانی", Color("#245b52"), CREAM)
	support_button.custom_minimum_size = Vector2(0, 52)
	support_button.add_theme_font_size_override("font_size", 15)
	_set_icons8_home_button_icon(support_button, "icons8_map_support", "https://img.icons8.com/3d-fluency/96/customer-support.png")
	support_button.pressed.connect(func(): OS.shell_open("https://alishams.ir/contact-center.html"))
	content_box.add_child(support_button)

	if cloud_current_level > levels.size():
		var finished := Label.new()
		finished.text = "همه مراحل فعلی را با موفقیت به پایان رساندی!\nمراحل تازه به‌زودی اضافه می‌شوند."
		finished.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		finished.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		finished.add_theme_font_size_override("font_size", 18)
		finished.add_theme_color_override("font_color", GOLD)
		content_box.add_child(finished)
		return

	stage_scroll = get_node_or_null("MainMargin/PageBox/ScreenContentScroll") as ScrollContainer
	var stage_list := VBoxContainer.new()
	stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_list.add_theme_constant_override("separation", 18)
	content_box.add_child(stage_list)

	var chapter_count := int(ceil(float(levels.size()) / 20.0))
	for chapter_index in range(chapter_count):
		var first_index := chapter_index * 20
		var last_index := mini(first_index + 20, levels.size())
		var first_level := int(levels[first_index].get("id", first_index + 1))
		var last_level := int(levels[last_index - 1].get("id", last_index))
		var chapter_panel := _panel(Color("#8e6b35"))
		chapter_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage_list.add_child(chapter_panel)
		var chapter_box := VBoxContainer.new()
		chapter_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chapter_box.add_theme_constant_override("separation", 10)
		chapter_panel.add_child(chapter_box)
		var chapter_banner := _build_chapter_banner(first_level)
		chapter_banner.custom_minimum_size = Vector2(0, 128)
		chapter_box.add_child(chapter_banner)
		var chapter_meta := Label.new()
		chapter_meta.text = "مراحل %d تا %d" % [first_level, last_level]
		chapter_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chapter_meta.add_theme_font_size_override("font_size", 13)
		chapter_meta.add_theme_color_override("font_color", MUTED)
		chapter_box.add_child(chapter_meta)

		var chapter_done := 0
		for stage_index in range(first_index, last_index):
			var stage_data: Dictionary = levels[stage_index]
			var stage_id := int(stage_data.get("id", stage_index + 1))
			if completed_levels.has(stage_id):
				chapter_done += 1
		var chapter_progress := ProgressBar.new()
		chapter_progress.min_value = 0
		chapter_progress.max_value = max(1, last_index - first_index)
		chapter_progress.value = chapter_done
		chapter_progress.show_percentage = false
		chapter_progress.custom_minimum_size.y = 8
		chapter_box.add_child(chapter_progress)
		var chapter_count_label := Label.new()
		chapter_count_label.text = "%d از %d مرحله تکمیل شده" % [chapter_done, last_index - first_index]
		chapter_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chapter_count_label.add_theme_font_size_override("font_size", 12)
		chapter_count_label.add_theme_color_override("font_color", GOLD)
		chapter_box.add_child(chapter_count_label)
		var chapter_status := Label.new()
		var chapter_is_active := cloud_current_level >= first_level and cloud_current_level <= last_level
		var chapter_is_finished := chapter_done >= last_index - first_index
		chapter_status.text = "✦ فصل جاری تو" if chapter_is_active else ("✓ این سرزمین کامل شده" if chapter_is_finished else "برای رسیدن به این سرزمین، مسیرت را ادامه بده")
		chapter_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chapter_status.add_theme_font_size_override("font_size", 11)
		chapter_status.add_theme_color_override("font_color", GOLD if chapter_is_active or chapter_is_finished else MUTED)
		chapter_box.add_child(chapter_status)

		var stage_grid := GridContainer.new()
		stage_grid.columns = 4
		stage_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage_grid.add_theme_constant_override("h_separation", 8)
		stage_grid.add_theme_constant_override("v_separation", 8)
		chapter_box.add_child(stage_grid)
		for stage_index in range(first_index, last_index):
			var stage_data: Dictionary = levels[stage_index]
			var stage_id := int(stage_data.get("id", stage_index + 1))
			var is_done := completed_levels.has(stage_id)
			var previous_stage_id := int(levels[stage_index - 1].get("id", stage_index)) if stage_index > 0 else 0
			# Completed stages are permanently closed for replay. Only unfinished stages
			# can be opened through the current-level or previous-stage progression rules.
			var is_open := not is_done and (stage_id <= cloud_current_level or (stage_index > 0 and completed_levels.has(previous_stage_id)))
			var is_current := stage_id == cloud_current_level
			var stage_button := Button.new()
			stage_button.custom_minimum_size = Vector2(0, 68)
			stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stage_button.text = "✓\n%02d" % stage_id if is_done else ("▶\n%02d" % stage_id if is_current else ("قفل" if not is_open else "%02d" % stage_id))
			stage_button.tooltip_text = "مرحله %d · %s" % [stage_id, ("تکمیل‌شده" if is_done else ("مرحله فعلی" if is_current else ("باز" if is_open else "قفل‌شده")))]
			# Completed stages remain visible in the map, but can never be opened again.
			stage_button.disabled = is_done or not is_open
			stage_button.add_theme_font_size_override("font_size", 14 if is_done else (16 if is_current else 17))
			if is_done:
				_set_icons8_home_button_icon(stage_button, "icons8_stage_completed_badge", "https://img.icons8.com/3d-fluency/94/checked-checkbox.png")
				stage_button.add_theme_constant_override("icon_max_width", 26)
			stage_button.add_theme_color_override("font_color", Color("#fff4d0") if is_current else (GOLD if is_done else (CREAM if is_open else Color("#71837d"))))
			stage_button.add_theme_color_override("font_disabled_color", Color("#71837d"))
			var node_style := StyleBoxFlat.new()
			node_style.bg_color = Color("#246d59") if is_current else (Color("#315f4f") if is_done else (Color("#183b34") if is_open else Color("#142d29")))
			node_style.border_color = GOLD if is_current or is_done else (TEAL if is_open else Color("#29443d"))
			node_style.set_border_width_all(2 if is_current or is_done else 1)
			node_style.set_corner_radius_all(21)
			node_style.shadow_color = Color(0, 0, 0, 0.24)
			node_style.shadow_size = 7 if is_current else (3 if is_done else 1)
			node_style.shadow_offset = Vector2(0, 3)
			node_style.content_margin_left = 2
			node_style.content_margin_right = 2
			stage_button.add_theme_stylebox_override("normal", node_style)
			var node_hover := node_style.duplicate()
			node_hover.bg_color = node_style.bg_color.lightened(0.12)
			node_hover.shadow_size = 8
			stage_button.add_theme_stylebox_override("hover", node_hover)
			var node_pressed := node_style.duplicate()
			node_pressed.bg_color = node_style.bg_color.darkened(0.12)
			node_pressed.shadow_size = 1
			stage_button.add_theme_stylebox_override("pressed", node_pressed)
			stage_button.add_theme_stylebox_override("disabled", node_style)
			if not is_done and is_open:
				stage_button.pressed.connect(_open_level.bind(stage_index))
			stage_grid.add_child(stage_button)
			if is_current:
				current_stage_button = stage_button

	_add_stage_jump_button()
	_add_proverb_floating_button()

func _add_stage_jump_button() -> void:
	if current_stage_button == null or not is_instance_valid(current_stage_button):
		return
	if stage_jump_button != null and is_instance_valid(stage_jump_button):
		stage_jump_button.queue_free()
	stage_jump_button = Button.new()
	stage_jump_button.name = "FloatingCurrentStageButton"
	stage_jump_button.text = "ادامه از مرحله %d" % cloud_current_level
	stage_jump_button.custom_minimum_size = Vector2(194, 56)
	stage_jump_button.size = Vector2(194, 56)
	stage_jump_button.pivot_offset = Vector2(97, 28)
	stage_jump_button.anchor_left = 1.0
	stage_jump_button.anchor_right = 1.0
	stage_jump_button.anchor_top = 1.0
	stage_jump_button.anchor_bottom = 1.0
	stage_jump_button.offset_left = -210
	stage_jump_button.offset_right = -16
	stage_jump_button.offset_top = -140
	stage_jump_button.offset_bottom = -84
	stage_jump_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stage_jump_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stage_jump_button.z_index = 90
	stage_jump_button.focus_mode = Control.FOCUS_NONE
	stage_jump_button.add_theme_font_size_override("font_size", 14)
	stage_jump_button.add_theme_color_override("font_color", Color("#fff4df"))
	stage_jump_button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	stage_jump_button.add_theme_constant_override("icon_max_width", 30)
	stage_jump_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stage_jump_button.expand_icon = true
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#236b58")
	normal.border_color = Color("#e8c879")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(22)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	normal.shadow_size = 12
	normal.shadow_offset = Vector2(0, 4)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	stage_jump_button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("#2d8068")
	hover.shadow_size = 16
	stage_jump_button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#174f43")
	pressed.shadow_size = 4
	stage_jump_button.add_theme_stylebox_override("pressed", pressed)
	stage_jump_button.pressed.connect(_jump_to_current_stage)
	add_child(stage_jump_button)
	_set_icons8_home_button_icon(stage_jump_button, "icons8_jump_to_current_stage", "https://img.icons8.com/fluency/96/center-direction.png")
	stage_jump_tween = create_tween()
	stage_jump_tween.set_loops()
	stage_jump_tween.tween_property(stage_jump_button, "scale", Vector2(1.035, 1.035), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stage_jump_tween.tween_property(stage_jump_button, "scale", Vector2.ONE, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_proverb_floating_button() -> void:
	if proverb_floating_button != null and is_instance_valid(proverb_floating_button):
		proverb_floating_button.queue_free()
	proverb_floating_button = Button.new()
	proverb_floating_button.name = "FloatingProverbGameButton"
	proverb_floating_button.text = "بازی ضرب‌المثل ها"
	proverb_floating_button.tooltip_text = "ورود به بازی ضرب‌المثل ها"
	proverb_floating_button.custom_minimum_size = Vector2(196, 56)
	proverb_floating_button.size = Vector2(196, 56)
	proverb_floating_button.anchor_left = 1.0
	proverb_floating_button.anchor_right = 1.0
	proverb_floating_button.anchor_top = 1.0
	proverb_floating_button.anchor_bottom = 1.0
	proverb_floating_button.offset_left = -214
	proverb_floating_button.offset_right = -18
	proverb_floating_button.offset_top = -216
	proverb_floating_button.offset_bottom = -160
	proverb_floating_button.z_index = 91
	proverb_floating_button.focus_mode = Control.FOCUS_NONE
	proverb_floating_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	proverb_floating_button.clip_text = false
	proverb_floating_button.add_theme_font_size_override("font_size", 14)
	proverb_floating_button.add_theme_color_override("font_color", Color("#fff4d8"))
	proverb_floating_button.add_theme_color_override("font_hover_color", Color("#fff4d8"))
	proverb_floating_button.add_theme_color_override("font_pressed_color", Color("#fff4d8"))
	var bubble_style := StyleBoxFlat.new()
	bubble_style.bg_color = Color("#236b58")
	bubble_style.border_color = Color("#e8c879")
	bubble_style.set_border_width_all(2)
	bubble_style.set_corner_radius_all(34)
	bubble_style.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	bubble_style.shadow_size = 12
	bubble_style.shadow_offset = Vector2(0, 4)
	proverb_floating_button.add_theme_stylebox_override("normal", bubble_style)
	var bubble_hover := bubble_style.duplicate()
	bubble_hover.bg_color = Color("#2d8068")
	bubble_hover.shadow_size = 16
	proverb_floating_button.add_theme_stylebox_override("hover", bubble_hover)
	var bubble_pressed := bubble_style.duplicate()
	bubble_pressed.bg_color = Color("#174f43")
	bubble_pressed.shadow_size = 4
	proverb_floating_button.add_theme_stylebox_override("pressed", bubble_pressed)
	proverb_floating_button.pressed.connect(_open_proverb_game)
	add_child(proverb_floating_button)
	# Keep this shortcut text-only so a missing remote icon cannot leave it blank.

	# A short, clear label explains that this floating shortcut opens the proverb game.
	if proverb_floating_hint != null and is_instance_valid(proverb_floating_hint):
		proverb_floating_hint.queue_free()
	proverb_floating_hint = PanelContainer.new()
	proverb_floating_hint.name = "FloatingProverbGameHint"
	proverb_floating_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proverb_floating_hint.anchor_left = 1.0
	proverb_floating_hint.anchor_right = 1.0
	proverb_floating_hint.anchor_top = 1.0
	proverb_floating_hint.anchor_bottom = 1.0
	proverb_floating_hint.offset_left = -258
	proverb_floating_hint.offset_right = -94
	proverb_floating_hint.offset_top = -208
	proverb_floating_hint.offset_bottom = -176
	proverb_floating_hint.z_index = 92
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color("#174f43")
	hint_style.border_color = Color("#e8c879")
	hint_style.set_border_width_all(1)
	hint_style.set_corner_radius_all(16)
	hint_style.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	hint_style.shadow_size = 7
	hint_style.shadow_offset = Vector2(0, 3)
	proverb_floating_hint.add_theme_stylebox_override("panel", hint_style)
	add_child(proverb_floating_hint)
	var hint_label := Label.new()
	hint_label.text = "بازی ضرب‌المثل‌ها"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", Color("#f3d994"))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	proverb_floating_hint.add_child(hint_label)
	proverb_hint_tween = create_tween()
	proverb_hint_tween.tween_interval(5.0)
	proverb_hint_tween.tween_property(proverb_floating_hint, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	proverb_hint_tween.tween_callback(func():
		if is_instance_valid(proverb_floating_hint):
			proverb_floating_hint.visible = false
	)

	proverb_floating_tween = create_tween().set_loops()
	proverb_floating_tween.tween_property(proverb_floating_button, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	proverb_floating_tween.tween_property(proverb_floating_button, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _open_proverb_game() -> void:
	if proverb_floating_tween != null and proverb_floating_tween.is_valid():
		proverb_floating_tween.kill()
	if proverb_floating_button != null and is_instance_valid(proverb_floating_button):
		proverb_floating_button.visible = false
	if proverb_floating_hint != null and is_instance_valid(proverb_floating_hint):
		proverb_floating_hint.visible = false
	if proverb_hint_tween != null and proverb_hint_tween.is_valid():
		proverb_hint_tween.kill()
	if stage_jump_button != null and is_instance_valid(stage_jump_button):
		stage_jump_button.visible = false
	var proverb_script = load("res://scripts/proverb_game.gd")
	if proverb_script == null:
		_set_status("بخش بازی ضرب‌المثل بارگذاری نشد.", RED)
		return
	current_page = "proverb_game"
	var proverb_game = proverb_script.new()
	active_proverb_game = proverb_game
	proverb_game.z_index = 180
	proverb_game.connect("closed", _close_proverb_game)
	add_child(proverb_game)

func _close_proverb_game() -> void:
	if active_proverb_game != null and is_instance_valid(active_proverb_game):
		active_proverb_game.queue_free()
	active_proverb_game = null
	_show_map()

func _jump_to_current_stage() -> void:
	if current_page != "map" or stage_scroll == null or not is_instance_valid(stage_scroll):
		return
	if current_stage_button == null or not is_instance_valid(current_stage_button):
		return
	await get_tree().process_frame
	if not is_instance_valid(current_stage_button) or not is_instance_valid(stage_scroll):
		return
	var target_y := current_stage_button.get_global_rect().position.y - stage_scroll.get_global_rect().position.y + stage_scroll.scroll_vertical
	var destination := maxi(0, int(target_y - stage_scroll.size.y * 0.34))
	var scroll_tween := create_tween()
	scroll_tween.tween_property(stage_scroll, "scroll_vertical", destination, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_sfx("select")

func _show_settings() -> void:
	current_page = "settings"
	_clear_content()
	var heading := Label.new()
	heading.text = "تنظیمات"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var sound_panel := _panel(TEAL)
	content_box.add_child(sound_panel)
	var sound_row := HBoxContainer.new()
	sound_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sound_row.add_theme_constant_override("separation", 10)
	sound_panel.add_child(sound_row)
	var sound_icon := TextureRect.new()
	sound_icon.custom_minimum_size = Vector2(26, 26)
	sound_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sound_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sound_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sound_row.add_child(sound_icon)
	_set_icons8_texture_rect_icon(sound_icon, "icons8_settings_sound", "https://img.icons8.com/fluency/96/speaker.png")
	var sound_label := Label.new()
	sound_label.text = "صدای بازی"
	sound_label.add_theme_font_size_override("font_size", 17)
	sound_label.add_theme_color_override("font_color", CREAM)
	sound_row.add_child(sound_label)
	var sound_toggle := CheckButton.new()
	sound_toggle.button_pressed = sound_enabled
	sound_toggle.toggled.connect(func(enabled: bool):
		sound_enabled = enabled
		_save()
		_set_background_music_enabled(enabled)
		if enabled:
			_play_sfx("select")
	)
	sound_row.add_child(sound_toggle)

	var praise_panel := _panel(Color("#b98a35"))
	content_box.add_child(praise_panel)
	var praise_row := HBoxContainer.new()
	praise_row.alignment = BoxContainer.ALIGNMENT_CENTER
	praise_row.add_theme_constant_override("separation", 10)
	praise_panel.add_child(praise_row)
	var praise_icon := TextureRect.new()
	praise_icon.custom_minimum_size = Vector2(26, 26)
	praise_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	praise_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	praise_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	praise_row.add_child(praise_icon)
	_set_icons8_texture_rect_icon(praise_icon, "icons8_settings_praise_voice", "https://img.icons8.com/fluency/96/voice-presentation.png")
	var praise_label := Label.new()
	praise_label.text = "صدای تشویق پاسخ صحیح"
	praise_label.add_theme_font_size_override("font_size", 15)
	praise_label.add_theme_color_override("font_color", CREAM)
	praise_row.add_child(praise_label)
	var praise_toggle := CheckButton.new()
	praise_toggle.button_pressed = praise_enabled
	praise_toggle.toggled.connect(func(enabled: bool):
		praise_enabled = enabled
		_save()
		if enabled:
			_play_praise_voice()
	)
	praise_row.add_child(praise_toggle)

	var privacy := _make_button("حریم خصوصی و اطلاعات کاربران", Color("#245448"), CREAM)
	_set_icons8_home_button_icon(privacy, "icons8_settings_privacy", "https://img.icons8.com/fluency/96/privacy.png")
	privacy.pressed.connect(func():
		legal_return_to_auth = false
		_show_privacy_info()
	)
	content_box.add_child(privacy)
	var terms := _make_button("ضوابط و قوانین بازی", Color("#385b75"), CREAM)
	_set_icons8_home_button_icon(terms, "icons8_settings_terms", "https://img.icons8.com/fluency/96/rules.png")
	terms.pressed.connect(func():
		legal_return_to_auth = false
		_show_terms_and_rules()
	)
	content_box.add_child(terms)
	var faq := _make_button("پرسش‌های متداول", Color("#385b75"), CREAM)
	_set_icons8_home_button_icon(faq, "icons8_settings_faq", "https://img.icons8.com/fluency/96/faq.png")
	faq.pressed.connect(_show_game_faq)
	content_box.add_child(faq)
	var coins_button := _make_button("خرید سکه از بازار", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(coins_button, "icons8_settings_coins", "https://img.icons8.com/fluency/96/coins.png")
	coins_button.pressed.connect(func(): _show_coin_shop("settings"))
	content_box.add_child(coins_button)
	var diamond_shop_button := _make_button("خرید الماس از بازار", Color("#176b61"), CREAM)
	_set_icons8_home_button_icon(diamond_shop_button, "icons8_settings_diamond_shop", "https://img.icons8.com/3d-fluency/96/diamond.png")
	diamond_shop_button.expand_icon = true
	diamond_shop_button.add_theme_constant_override("icon_max_width", 42)
	diamond_shop_button.pressed.connect(func(): _show_diamond_shop("settings"))
	content_box.add_child(diamond_shop_button)
	var diamond_panel := _panel(Color("#55c6b5"))
	content_box.add_child(diamond_panel)
	var diamond_row := HBoxContainer.new()
	diamond_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diamond_row.add_theme_constant_override("separation", 9)
	diamond_panel.add_child(diamond_row)
	var diamond_icon := TextureRect.new()
	diamond_icon.custom_minimum_size = Vector2(34, 34)
	diamond_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	diamond_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	diamond_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond_row.add_child(diamond_icon)
	_set_icons8_texture_rect_icon(diamond_icon, "icons8_settings_diamonds", "https://img.icons8.com/fluency/96/diamond.png")
	var diamond_text := Label.new()
	diamond_text.text = "الماس‌های تو: %d\nبا هر فصل کامل، یک الماس می‌گیری. اولین تغییر نام رایگان است و دفعات بعد یک الماس هزینه دارد." % diamonds
	diamond_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diamond_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diamond_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diamond_text.add_theme_color_override("font_color", CREAM)
	diamond_row.add_child(diamond_text)
	var delete_button := _make_button("حذف حساب بازی و اطلاعات آن", Color("#713e3b"), CREAM)
	_set_icons8_home_button_icon(delete_button, "icons8_settings_delete", "https://img.icons8.com/fluency/96/delete.png")
	delete_button.pressed.connect(_confirm_delete_game_account)
	content_box.add_child(delete_button)
	var note := Label.new()
	note.text = "حذف حساب بازی، اطلاعات بازی و تصاویر پروفایل را پاک می‌کند؛ حساب ورود سایت علی شمس حذف نمی‌شود."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", MUTED)
	content_box.add_child(note)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_settings_back", "https://img.icons8.com/fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _show_privacy_info() -> void:
	current_page = "privacy"
	_clear_content()
	var heading := Label.new()
	heading.text = "حریم خصوصی"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var body := Label.new()
	body.text = "برای حساب بازی، شناسه کاربر، نام نمایشی، پیشرفت مراحل، موجودی سکه و الماس، آمار رقابت و پیام‌های ارسالی ذخیره می‌شود.\n\nاطلاعات حساب برای اجرای امکانات آنلاین، رتبه‌بندی، گروه‌ها و همگام‌سازی پیشرفت استفاده می‌شود. رمز عبور در بازی ذخیره نمی‌شود و ورود از طریق سرویس احراز هویت انجام می‌گیرد.\n\nتصویر پروفایل در فضای ذخیره‌سازی اختصاصی بازی نگهداری می‌شود. با حذف حساب بازی، پیشرفت، پیام‌ها و تصویر پروفایل حذف می‌شوند. درخواست‌های خرید و رسیدهای مالی برای پیگیری و سوابق مالی نگهداری خواهند شد. حساب ورود سایت علی شمس مستقل باقی می‌ماند."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", CREAM)
	var panel := _panel()
	panel.add_child(body)
	content_box.add_child(panel)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_legal_back", "https://img.icons8.com/fluency/96/back.png")
	back.pressed.connect(func():
		if legal_return_to_auth:
			_show_auth()
		else:
			_show_settings()
	)
	content_box.add_child(back)


func _show_terms_and_rules() -> void:
	current_page = "terms"
	_clear_content()
	var heading := Label.new()
	heading.text = "ضوابط و قوانین بازی"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var intro := Label.new()
	intro.text = "استفاده از بازی بلدی؟ به معنی پذیرش ضوابط زیر است. لطفاً پیش از ساخت حساب، آن‌ها را مطالعه کن."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", MUTED)
	content_box.add_child(intro)
	var rules := [
		["۱. حساب کاربری", "اطلاعات ورود خود را محرمانه نگه دار و از حساب شخصی خود استفاده کن. مسئولیت فعالیت‌هایی که از طریق حساب تو انجام می‌شود بر عهده صاحب حساب است."],
		["۲. رفتار و محتوای کاربران", "توهین، تهدید، آزار، انتشار محتوای غیرقانونی، هرزنامه، جعل هویت و نقض حریم خصوصی دیگران در چت و گروه‌ها ممنوع است. مدیران بازی می‌توانند محتوای متخلفانه را حذف یا دسترسی حساب را محدود کنند."],
		["۳. بازی منصفانه", "استفاده از ابزارهای تقلب، دست‌کاری داده‌ها، سوءاستفاده از خطاها یا ایجاد اختلال در رقابت و خدمات آنلاین مجاز نیست."],
		["۴. خریدها و دارایی‌های بازی", "خریدهای درون‌برنامه‌ای از مسیر رسمی بازار انجام می‌شوند. ثبت سکه یا سایر اقلام خریداری‌شده پس از تأیید پرداخت صورت می‌گیرد و پیگیری پرداخت تابع مقررات فروشگاه و قوانین مربوط است. سکه و الماس، دارایی مجازی داخل بازی هستند."],
		["۵. پیشرفت و ذخیره‌سازی", "برای همگام‌سازی پیشرفت میان دستگاه‌ها باید با حساب کاربری وارد شوی. اطلاعات حالت مهمان فقط روی همان دستگاه نگهداری می‌شود و ممکن است با حذف داده‌ها یا نصب مجدد از بین برود."],
		["۶. دسترس‌پذیری خدمات", "ممکن است برای نگهداری، به‌روزرسانی یا رفع اختلال، بعضی قابلیت‌های آنلاین موقتاً در دسترس نباشند. تلاش می‌کنیم اطلاعات حساب و پیشرفت آنلاین را حفظ کنیم، اما استفاده از حالت مهمان تضمین ذخیره دائمی ندارد."],
		["۷. حذف حساب", "درخواست حذف حساب بازی، اطلاعات مرتبط با بازی را طبق فرایند حذف حساب پاک می‌کند. حساب ورود سایت alishams.ir مستقل است و با حذف حساب بازی حذف نمی‌شود. برخی سوابق مالی ممکن است مطابق الزامات قانونی و پیگیری تراکنش‌ها نگهداری شوند."],
		["۸. تغییر قوانین", "در صورت تغییر قابلیت‌ها یا الزامات خدمات، این ضوابط ممکن است به‌روزرسانی شوند. نسخه جاری قوانین از همین بخش قابل مشاهده خواهد بود."]
	]
	for item in rules:
		var panel := _panel(TEAL)
		content_box.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		panel.add_child(box)
		var title := Label.new()
		title.text = item[0]
		title.add_theme_color_override("font_color", GOLD)
		title.add_theme_font_size_override("font_size", 16)
		box.add_child(title)
		var detail := Label.new()
		detail.text = item[1]
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_color_override("font_color", CREAM)
		box.add_child(detail)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_terms_back", "https://img.icons8.com/fluency/96/back.png")
	back.pressed.connect(func():
		if legal_return_to_auth:
			_show_auth()
		else:
			_show_settings()
	)
	content_box.add_child(back)

func _show_game_faq() -> void:
	current_page = "faq"
	_clear_content()
	var heading := Label.new()
	heading.text = "پرسش‌های متداول"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var questions := [
		["چطور الماس بگیرم؟", "با تکمیل هر فصل ۲۰ مرحله‌ای، یک الماس به حسابت اضافه می‌شود."],
		["تغییر نام چقدر هزینه دارد؟", "اولین بار رایگان است. از بار دوم، هر بار یک الماس مصرف می‌شود."],
		["سکه را چطور بخرم؟", "از تنظیمات بازی یا گالری استیکرها وارد فروشگاه سکه شو، بسته موردنظر را انتخاب کن و پرداخت را از طریق بازار انجام بده. پس از تأیید خرید، سکه‌ها به حساب واردشده اضافه می‌شوند."],
		["پیشرفت مهمان ذخیره می‌شود؟", "بله، روی همان دستگاه ذخیره می‌شود؛ اما به حساب آنلاین منتقل نمی‌شود."],
		["اگر بازی را حذف کنم چه می‌شود؟", "پیشرفت مهمان ممکن است از بین برود. برای همگام‌سازی دائمی از حساب کاربری استفاده کن."]
	]
	for item in questions:
		var panel := _panel(TEAL)
		content_box.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		panel.add_child(box)
		var q := Label.new()
		q.text = item[0]
		q.add_theme_color_override("font_color", GOLD)
		q.add_theme_font_size_override("font_size", 16)
		box.add_child(q)
		var a := Label.new()
		a.text = item[1]
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		a.add_theme_color_override("font_color", CREAM)
		box.add_child(a)
	var back := _make_button("بازگشت به تنظیمات", PANEL_ALT, CREAM)
	back.pressed.connect(_show_settings)
	content_box.add_child(back)

func _confirm_delete_game_account() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "حذف حساب بازی"
	dialog.dialog_text = "تمام پیشرفت، سکه‌ها، الماس‌ها، پیام‌ها و تصاویر پروفایل بازی حذف می‌شوند. حساب ورود alishams.ir باقی می‌ماند. ادامه می‌دهی؟"
	dialog.ok_button_text = "حذف دائمی اطلاعات بازی"
	dialog.cancel_button_text = "انصراف"
	add_child(dialog)
	dialog.confirmed.connect(func():
		if guest_mode:
			var save_file := ProjectSettings.globalize_path("user://baladi_save_guest.cfg")
			if FileAccess.file_exists("user://baladi_save_guest.cfg"):
				DirAccess.remove_absolute(save_file)
			coins = 100
			diamonds = 0
			name_change_count = 0
			level_index = 0
			cloud_current_level = 1
			display_name = "بازیکن"
			completed_levels.clear()
			levels_completed_count = 0
			level_solved.clear()
			_show_auth("اطلاعات مهمان این دستگاه حذف شد.")
		else:
			var result: Dictionary = await CloudAccount.delete_account()
			if result.get("ok", false):
				guest_mode = true
				coins = 100
				diamonds = 0
				name_change_count = 0
				level_index = 0
				cloud_current_level = 1
				display_name = "بازیکن"
				completed_levels.clear()
				levels_completed_count = 0
				level_solved.clear()
				_show_auth("اطلاعات بازی حذف شد. برای شروع دوباره وارد شو.")
			else:
				_show_settings()
				_set_status(str(result.get("error", "حذف اطلاعات بازی انجام نشد.")), RED)
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered()


func _show_free_coins() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_show_auth("برای دریافت سکه رایگان ابتدا با حساب کاربری وارد شو.")
		return
	current_page = "free_coins"
	_clear_content()
	_add_page_heading("سکه رایگان", "با دعوت دوستان و انجام مأموریت‌ها سکه بگیر")
	var loading := Label.new()
	loading.text = "در حال دریافت اطلاعات مأموریت‌ها…"
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_theme_color_override("font_color", MUTED)
	content_box.add_child(loading)
	var result: Dictionary = await CloudAccount.get_free_coins_status()
	if current_page != "free_coins" or not is_instance_valid(loading):
		return
	loading.queue_free()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "اطلاعات سکه رایگان بارگذاری نشد.")), RED)
		return

	var referral_panel := _panel(Color("#a77a35"))
	content_box.add_child(referral_panel)
	var referral_box := VBoxContainer.new()
	referral_box.add_theme_constant_override("separation", 8)
	referral_panel.add_child(referral_box)
	var referral_title := Label.new()
	referral_title.text = "دعوت دوستان"
	referral_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	referral_title.add_theme_font_size_override("font_size", 20)
	referral_title.add_theme_color_override("font_color", GOLD)
	referral_box.add_child(referral_title)
	var referral_desc := Label.new()
	referral_desc.text = "دوستت هنگام ثبت‌نام کد تو را وارد کند. پس از ورود و تأیید حساب او، هر دوی شما ۳٬۵۰۰ سکه می‌گیرید."
	referral_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	referral_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	referral_desc.add_theme_color_override("font_color", CREAM)
	referral_box.add_child(referral_desc)
	var referral_tag := str(result.get("player_tag", account_player_tag))
	var referral_code := Label.new()
	referral_code.text = referral_tag if not referral_tag.is_empty() else "کد دعوت هنوز در دسترس نیست"
	referral_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	referral_code.add_theme_font_size_override("font_size", 22)
	referral_code.add_theme_color_override("font_color", GOLD)
	referral_box.add_child(referral_code)
	if not referral_tag.is_empty():
		var copy_referral := _make_button("کپی کد دعوت", Color("#287c68"), CREAM)
		_set_icons8_home_button_icon(copy_referral, "icons8_free_coins_copy_referral", "https://img.icons8.com/3d-fluency/96/copy.png")
		copy_referral.pressed.connect(func():
			DisplayServer.clipboard_set(referral_tag)
			_set_status("کد دعوت کپی شد. برای دوستانت بفرست.", GREEN)
		)
		referral_box.add_child(copy_referral)
	var invited_count := int(result.get("successful_referrals", 0))
	var referral_count := Label.new()
	referral_count.text = "دعوت‌های موفق: %d نفر  ·  دریافتی تو: %s سکه" % [invited_count, _format_coin_price(invited_count * 3500)]
	referral_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	referral_count.add_theme_color_override("font_color", TEAL)
	referral_box.add_child(referral_count)

	var insta_panel := _panel(Color("#8d7548"))
	content_box.add_child(insta_panel)
	var insta_box := VBoxContainer.new()
	insta_box.add_theme_constant_override("separation", 7)
	insta_panel.add_child(insta_box)
	var insta_title := Label.new()
	insta_title.text = "ما را در اینستاگرام دنبال کن"
	insta_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	insta_title.add_theme_font_size_override("font_size", 17)
	insta_title.add_theme_color_override("font_color", GOLD)
	insta_box.add_child(insta_title)
	var insta_desc := Label.new()
	insta_desc.text = "با بازکردن صفحه استودیو دیجیتال علی شمس، ۵۵۰ سکه دریافت می‌کنی. این پاداش فقط یک بار برای هر حساب فعال است."
	insta_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	insta_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	insta_desc.add_theme_color_override("font_color", CREAM)
	insta_box.add_child(insta_desc)
	var insta_done := bool(result.get("instagram_claimed", false))
	var insta_button := _make_button("پاداش دریافت شده" if insta_done else "رفتن به اینستاگرام و دریافت ۵۵۰ سکه", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(insta_button, "icons8_free_coins_instagram", "https://img.icons8.com/3d-fluency/96/instagram-new.png")
	insta_button.disabled = insta_done
	insta_button.pressed.connect(_claim_instagram_reward)
	insta_box.add_child(insta_button)

	var order_panel := _panel()
	content_box.add_child(order_panel)
	var order_box := VBoxContainer.new()
	order_box.add_theme_constant_override("separation", 7)
	order_panel.add_child(order_box)
	var order_title := Label.new()
	order_title.text = "ثبت سفارش در alishams.ir"
	order_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	order_title.add_theme_font_size_override("font_size", 17)
	order_title.add_theme_color_override("font_color", GOLD)
	order_box.add_child(order_title)
	var order_desc := Label.new()
	order_desc.text = "پس از ثبت سفارش و هنگام تحویل پروژه، به تیم اجرا اعلام کن که از طرف بازی بلدی؟ آمده‌ای. پس از تأیید تحویل، ۱۵٬۰۰۰ سکه به حسابت اضافه می‌شود. هر حساب فقط یک بار می‌تواند این پاداش را دریافت کند."
	order_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	order_desc.add_theme_color_override("font_color", CREAM)
	order_box.add_child(order_desc)
	var order_button := _make_button("رفتن به سایت و ثبت سفارش", Color("#287c68"), CREAM)
	_set_icons8_home_button_icon(order_button, "icons8_free_coins_order", "https://img.icons8.com/3d-fluency/96/shopping-bag.png")
	order_button.pressed.connect(func(): OS.shell_open("https://alishams.ir"))
	order_box.add_child(order_button)

	var review_panel := _panel(Color("#8d7548"))
	content_box.add_child(review_panel)
	var review_box := VBoxContainer.new()
	review_box.add_theme_constant_override("separation", 7)
	review_panel.add_child(review_box)
	var review_title := Label.new()
	review_title.text = "ثبت نظر در کافه‌بازار"
	review_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	review_title.add_theme_font_size_override("font_size", 17)
	review_title.add_theme_color_override("font_color", GOLD)
	review_box.add_child(review_title)
	var review_desc := Label.new()
	review_desc.text = "برای هر برنامه یک نظر ثبت کن، از نظر خود اسکرین‌شات بگیر و آن را در گفت‌وگو با پشتیبانی سایت alishams.ir ارسال کن. پس از بررسی، برای هر برنامه ۱٬۰۰۰ سکه دریافت می‌کنی."
	review_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	review_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	review_desc.add_theme_color_override("font_color", CREAM)
	review_box.add_child(review_desc)
	var bazaar_app_one := _make_button("ثبت نظر برای استودیو سفارش", Color("#28664e"), CREAM)
	_set_icons8_home_button_icon(bazaar_app_one, "icons8_free_coins_review_studio", "https://img.icons8.com/3d-fluency/96/star.png")
	bazaar_app_one.pressed.connect(func(): OS.shell_open("http://cafebazaar.ir/app/?id=com.fluttergo.alishams_mobile&ref=share"))
	review_box.add_child(bazaar_app_one)
	var bazaar_app_two := _make_button("ثبت نظر برای سخت‌افزارشناس", Color("#28664e"), CREAM)
	_set_icons8_home_button_icon(bazaar_app_two, "icons8_free_coins_review_hardware", "https://img.icons8.com/3d-fluency/96/rating.png")
	bazaar_app_two.pressed.connect(func(): OS.shell_open("http://cafebazaar.ir/app/?id=ir.alishams.hardwareshenas&ref=share"))
	review_box.add_child(bazaar_app_two)
	var support_button := _make_button("ارسال مستندات به پشتیبانی سایت", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(support_button, "icons8_free_coins_support", "https://img.icons8.com/3d-fluency/96/customer-support.png")
	support_button.pressed.connect(func(): OS.shell_open("https://alishams.ir/contact-center.html"))
	review_box.add_child(support_button)

	var back := _make_button("بازگشت به مراحل", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_free_coins_back", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _show_admin_coin_rewards() -> void:
	if guest_mode or not CloudAccount.is_authenticated() or CloudAccount.user_id != "20e3df23-9f5a-4d88-8adc-093f75feb5df" or CloudAccount.user_email.to_lower() != "theslyapex@gmail.com":
		_set_status("دسترسی به این بخش مجاز نیست.", RED)
		return
	current_page = "admin_coin_rewards"
	_clear_content()
	_add_page_heading("مدیریت پاداش‌های سکه", "پس از بررسی سفارش یا تصویر نظر، پاداش بازیکن را ثبت کن")

	var info := Label.new()
	info.text = "کد بازیکن را از پروفایل او دریافت کن. هر پاداش برای هر حساب فقط یک‌بار قابل ثبت است."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", MUTED)
	content_box.add_child(info)

	var tag_input := LineEdit.new()
	tag_input.placeholder_text = "کد بازیکن، مانند BLD-12345678"
	tag_input.max_length = 12
	tag_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	content_box.add_child(tag_input)

	var task_select := OptionButton.new()
	task_select.add_item("سفارش تأییدشده سایت، ۱۵٬۰۰۰ سکه")
	task_select.set_item_metadata(0, "website_order")
	task_select.add_item("نظر برنامه استودیو سفارش، ۱٬۰۰۰ سکه")
	task_select.set_item_metadata(1, "bazaar_review_studio")
	task_select.add_item("نظر برنامه سخت‌افزارشناس، ۱٬۰۰۰ سکه")
	task_select.set_item_metadata(2, "bazaar_review_hardware")
	task_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(task_select)

	var reason_input := LineEdit.new()
	reason_input.placeholder_text = "شماره سفارش یا توضیح بررسی (اختیاری)"
	reason_input.max_length = 500
	content_box.add_child(reason_input)

	var status := Label.new()
	status.text = "قبل از ثبت، کد بازیکن و مدرک مربوط به مأموریت را بررسی کن."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", TEAL)
	content_box.add_child(status)

	var submit := _make_button("تأیید و واریز پاداش", Color("#28664e"), CREAM)
	submit.custom_minimum_size = Vector2(0, 52)
	submit.pressed.connect(_submit_admin_free_coin_award.bind(tag_input, task_select, reason_input, status, submit))
	content_box.add_child(submit)

	var back := _make_button("بازگشت به نقشه مراحل", PANEL_ALT, CREAM)
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _submit_admin_free_coin_award(tag_input: LineEdit, task_select: OptionButton, reason_input: LineEdit, status: Label, submit: Button) -> void:
	if not is_instance_valid(tag_input) or not is_instance_valid(task_select) or not is_instance_valid(reason_input) or not is_instance_valid(status) or not is_instance_valid(submit):
		return
	var player_tag := tag_input.text.strip_edges().to_upper()
	var tag_regex := RegEx.new()
	tag_regex.compile("^BLD-[0-9]{8}$")
	if tag_regex.search(player_tag) == null:
		status.text = "کد بازیکن معتبر نیست. قالب صحیح: BLD-12345678"
		status.add_theme_color_override("font_color", RED)
		return
	var task_key := str(task_select.get_item_metadata(task_select.selected))
	submit.disabled = true
	status.text = "در حال بررسی حساب و ثبت پاداش…"
	status.add_theme_color_override("font_color", TEAL)
	var result: Dictionary = await CloudAccount.admin_award_free_coin_task(player_tag, task_key, reason_input.text)
	if not is_instance_valid(status) or not is_instance_valid(submit):
		return
	submit.disabled = false
	if not result.get("ok", false):
		status.text = str(result.get("error", "ثبت پاداش انجام نشد."))
		status.add_theme_color_override("font_color", RED)
		return
	if bool(result.get("already_awarded", false)):
		status.text = "این پاداش قبلاً برای این بازیکن ثبت شده و دوباره واریز نشد."
		status.add_theme_color_override("font_color", GOLD)
		return
	var player: Dictionary = result.get("player", {})
	status.text = "پاداش %s سکه برای %s (%s) با موفقیت ثبت شد." % [ _format_coin_price(int(result.get("reward", 0))), str(player.get("display_name", "بازیکن")), str(player.get("player_tag", player_tag)) ]
	status.add_theme_color_override("font_color", GREEN)
	tag_input.clear()
	reason_input.clear()

func _claim_instagram_reward() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_show_auth("برای دریافت پاداش وارد حساب شو.")
		return
	OS.shell_open("https://instagram.com/alishams.studio")
	var result: Dictionary = await CloudAccount.claim_free_coins_instagram()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ثبت پاداش انجام نشد.")), RED)
		return
	if bool(result.get("already_claimed", false)):
		_set_status("پاداش اینستاگرام را قبلاً دریافت کرده‌ای.", GOLD)
		return
	_apply_cloud_profile(result.get("profile", {}))
	_animate_coin_reward(550)
	_show_free_coins()

func _show_profile() -> void:
	current_page = "profile"
	_clear_content()
	stage_scroll = get_node_or_null("MainMargin/PageBox/ScreenContentScroll") as ScrollContainer
	if profile_button != null:
		profile_button.visible = true

	_add_page_heading("پروفایل بازیکن", "پیشرفت، آمار و تنظیمات هویت بازی تو")

	var xp_panel := _panel(Color("#d2a84d"))
	xp_panel.custom_minimum_size.y = 112
	content_box.add_child(xp_panel)
	var xp_box := VBoxContainer.new()
	xp_box.add_theme_constant_override("separation", 7)
	xp_panel.add_child(xp_box)
	var xp_header := HBoxContainer.new()
	xp_header.add_theme_constant_override("separation", 8)
	xp_box.add_child(xp_header)
	var xp_level_icon := TextureRect.new()
	xp_level_icon.custom_minimum_size = Vector2(30, 30)
	xp_level_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	xp_level_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	xp_header.add_child(xp_level_icon)
	_set_icons8_texture_rect_icon(xp_level_icon, "icons8_profile_experience", "https://img.icons8.com/3d-fluency/96/level-up.png")
	var xp_level_label := Label.new()
	xp_level_label.text = "سطح تجربه  %d / ۵۰۰" % experience_level
	xp_level_label.add_theme_font_size_override("font_size", 18)
	xp_level_label.add_theme_color_override("font_color", GOLD)
	xp_header.add_child(xp_level_label)
	var xp_total_label := Label.new()
	xp_total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	xp_total_label.text = "%s XP" % _format_number(experience_total)
	xp_total_label.add_theme_font_size_override("font_size", 15)
	xp_total_label.add_theme_color_override("font_color", CREAM)
	xp_header.add_child(xp_total_label)
	var xp_bar := ProgressBar.new()
	xp_bar.custom_minimum_size.y = 17
	xp_bar.show_percentage = false
	var xp_into_level := experience_total - ((experience_level - 1) * 1000)
	if experience_level >= 500:
		xp_into_level = 1000
	xp_bar.max_value = 1000
	var xp_target_value := clampi(xp_into_level, 0, 1000)
	xp_bar.value = 0
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color("#09201d")
	xp_bg.set_corner_radius_all(9)
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color("#edc879")
	xp_fill.set_corner_radius_all(9)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	xp_box.add_child(xp_bar)
	var xp_tween := create_tween()
	xp_tween.tween_property(xp_bar, "value", xp_target_value, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var xp_hint := Label.new()
	xp_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_hint.add_theme_font_size_override("font_size", 12)
	xp_hint.add_theme_color_override("font_color", MUTED)
	xp_hint.text = "بالاترین سطح را به دست آورده‌ای!" if experience_level >= 500 else "%s از ۱٬۰۰۰ XP تا سطح بعدی" % _format_number(xp_into_level)
	xp_box.add_child(xp_hint)

	var identity := _panel(Color("#a77a35"))
	identity.custom_minimum_size.y = 132
	content_box.add_child(identity)
	var identity_row := HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 14)
	identity.add_child(identity_row)
	var avatar := _build_avatar_widget(avatar_path, equipped_frame_id, 104, equipped_avatar_id)
	identity_row.add_child(avatar)
	identity.custom_minimum_size.y = 132
	var identity_info := VBoxContainer.new()
	identity_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_info.alignment = BoxContainer.ALIGNMENT_CENTER
	identity_info.add_theme_constant_override("separation", 4)
	identity_row.add_child(identity_info)
	var player_name := Label.new()
	player_name.text = display_name + ("  ⭐" if has_gold_star else "") + ("  ✓" if is_verified else "")
	player_name.add_theme_font_size_override("font_size", 22)
	player_name.add_theme_color_override("font_color", CREAM)
	identity_info.add_child(player_name)
	if is_verified:
		var verified_note := Label.new()
		verified_note.text = "حساب رسمی و تأییدشده"
		verified_note.add_theme_font_size_override("font_size", 12)
		verified_note.add_theme_color_override("font_color", Color("#35a9ff"))
		identity_info.add_child(verified_note)
	var player_tag := Label.new()
	player_tag.text = "ماجراجوی واژه‌ها  ·  سطح تجربه %d" % experience_level
	player_tag.add_theme_font_size_override("font_size", 13)
	player_tag.add_theme_color_override("font_color", GOLD)
	identity_info.add_child(player_tag)
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 8)
	identity_info.add_child(tag_row)
	var tag_icon := TextureRect.new()
	tag_icon.custom_minimum_size = Vector2(23, 23)
	tag_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tag_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tag_row.add_child(tag_icon)
	_set_icons8_texture_rect_icon(tag_icon, "icons8_profile_player_tag", "https://img.icons8.com/3d-fluency/96/price-tag.png")
	var tag_value := Label.new()
	tag_value.text = "تگ بازیکن: " + (account_player_tag if not account_player_tag.is_empty() else "در حال دریافت")
	tag_value.add_theme_font_size_override("font_size", 14)
	tag_value.add_theme_color_override("font_color", GOLD)
	tag_row.add_child(tag_value)
	if not account_player_tag.is_empty():
		var copy_tag := _make_button("کپی", Color("#287c68"), CREAM)
		copy_tag.custom_minimum_size = Vector2(68, 34)
		_set_icons8_home_button_icon(copy_tag, "icons8_profile_copy_tag", "https://img.icons8.com/3d-fluency/96/copy.png")
		copy_tag.pressed.connect(func():
			DisplayServer.clipboard_set(account_player_tag)
			_set_status("تگ بازیکن کپی شد.", GREEN)
		)
		tag_row.add_child(copy_tag)

	var display_name_heading := HBoxContainer.new()
	display_name_heading.add_theme_constant_override("separation", 5)
	display_name_heading.custom_minimum_size.y = 24
	display_name_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(display_name_heading)
	var display_name_icon := TextureRect.new()
	display_name_icon.custom_minimum_size = Vector2(18, 18)
	display_name_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	display_name_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	display_name_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display_name_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display_name_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_name_heading.add_child(display_name_icon)
	_set_icons8_texture_rect_icon(display_name_icon, "icons8_profile_display_name", "https://img.icons8.com/3d-fluency/96/edit.png")
	var display_name_caption := Label.new()
	display_name_caption.text = "نام نمایشی"
	display_name_caption.add_theme_font_size_override("font_size", 14)
	display_name_caption.add_theme_color_override("font_color", MUTED)
	display_name_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	display_name_heading.add_child(display_name_caption)
	profile_name_input = LineEdit.new()
	profile_name_input.text = display_name
	profile_name_input.placeholder_text = "نامی که در بازی نمایش داده می‌شود"
	profile_name_input.custom_minimum_size.y = 50
	_style_input(profile_name_input)
	content_box.add_child(profile_name_input)
	var rename_label := "ذخیره نام پروفایل · رایگان" if name_change_count == 0 else "تغییر نام · ۱ الماس"
	profile_rename_button = _make_button(rename_label, Color("#287c68"), CREAM)
	_set_icons8_home_button_icon(profile_rename_button, "icons8_profile_save_name", "https://img.icons8.com/3d-fluency/96/save.png")
	profile_rename_button.pressed.connect(_save_profile_name)
	content_box.add_child(profile_rename_button)

	var words_total := 0
	for value in level_solved.values():
		if value is Array:
			words_total += value.size()
	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_grid.add_theme_constant_override("h_separation", 9)
	stats_grid.add_theme_constant_override("v_separation", 9)
	content_box.add_child(stats_grid)
	# Two right-to-left columns create four compact rows for the seven profile metrics.
	_add_profile_stat(stats_grid, "مرحله فعلی", "%d / %d" % [cloud_current_level, levels.size()], GOLD)
	_add_profile_stat(stats_grid, "مراحل کامل‌شده", str(maxi(levels_completed_count, completed_levels.size())), GREEN)
	_add_profile_stat(stats_grid, "واژه‌های پیدا‌شده", str(words_total), TEAL)
	_add_profile_stat(stats_grid, "موجودی سکه", str(coins), GOLD)
	_add_profile_stat(stats_grid, "موجودی الماس", str(diamonds), TEAL)
	_add_profile_stat(stats_grid, "برد دونفره", str(wins), GREEN)
	_add_profile_stat(stats_grid, "باخت دونفره", str(losses), RED)
	_add_profile_stat(stats_grid, "برد معنی کلمات", str(meaning_wins), TEAL)
	_add_profile_stat(stats_grid, "باخت معنی کلمات", str(meaning_losses), RED)

	var streak_panel := _panel(Color("#a77a35"))
	content_box.add_child(streak_panel)
	var streak_box := VBoxContainer.new()
	streak_box.add_theme_constant_override("separation", 5)
	streak_panel.add_child(streak_box)
	var streak_title := Label.new()
	streak_title.text = "زنجیره حضور روزانه"
	streak_title.add_theme_font_size_override("font_size", 17)
	streak_title.add_theme_color_override("font_color", GOLD)
	streak_box.add_child(streak_title)
	var streak_icon := TextureRect.new()
	streak_icon.custom_minimum_size = Vector2(34, 34)
	streak_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	streak_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	streak_box.add_child(streak_icon)
	_set_icons8_texture_rect_icon(streak_icon, "icons8_profile_daily_streak", "https://img.icons8.com/3d-fluency/96/fire-element.png")
	var cycle_day := ((daily_streak - 1) % 20) + 1 if daily_streak > 0 else 0
	var streak_value := Label.new()
	streak_value.text = "%d / 20 روز متوالی" % cycle_day
	streak_value.add_theme_font_size_override("font_size", 20)
	streak_value.add_theme_color_override("font_color", CREAM)
	streak_box.add_child(streak_value)
	var reward_by_day := {1: 20, 4: 80, 6: 180, 10: 250, 15: 500, 20: 1000}
	var next_day := (cycle_day % 20) + 1
	var next_reward := int(reward_by_day.get(next_day, 0))
	var streak_hint := Label.new()
	streak_hint.text = "پاداش روز %d: %d سکه" % [next_day, next_reward] if next_reward > 0 else "فقط با ورود هر روز، زنجیره را حفظ کن."
	streak_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	streak_hint.add_theme_color_override("font_color", MUTED)
	streak_box.add_child(streak_hint)

	var settings_button := _make_button("تنظیمات بازی", Color("#294c43"), GOLD)
	_set_icons8_home_button_icon(settings_button, "icons8_profile_settings_fluency", "https://img.icons8.com/fluency/96/settings.png")
	settings_button.pressed.connect(_show_settings)
	content_box.add_child(settings_button)
	var shop_button := _make_button("فروشگاه قاب‌ها و تصویر پروفایل", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(shop_button, "icons8_profile_cosmetic_shop", "https://img.icons8.com/3d-fluency/96/shop.png")
	shop_button.pressed.connect(_show_cosmetic_shop)
	content_box.add_child(shop_button)
	var leaderboard_button := _make_button("جدول رتبه‌بندی بازیکنان", Color("#245448"), GOLD)
	_set_icons8_home_button_icon(leaderboard_button, "icons8_profile_leaderboard", "https://img.icons8.com/3d-fluency/96/statistics-report.png")
	leaderboard_button.pressed.connect(_show_leaderboard)
	content_box.add_child(leaderboard_button)
	var duel_hub_button := _make_button("ورود به میدان رقابت آنلاین", Color("#765a31"), CREAM)
	duel_hub_button.custom_minimum_size.y = 60
	duel_hub_button.add_theme_font_size_override("font_size", 17)
	_set_icons8_home_button_icon(duel_hub_button, "icons8_profile_duel_hub_fluent", "https://img.icons8.com/fluent/96/battle.png")
	duel_hub_button.pressed.connect(_show_duel_hub)
	content_box.add_child(duel_hub_button)

	profile_status_label = Label.new()
	profile_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	profile_status_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(profile_status_label)
	var back := _make_button("بازگشت به نقشه مراحل", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_profile_back_map", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)


func _format_number(value: int) -> String:
	return str(maxi(0, value))

func _add_local_experience(amount: int) -> void:
	if amount <= 0 or experience_level >= 500:
		return
	var previous_level := experience_level
	experience_total = mini(499000, experience_total + amount)
	experience_level = clampi(min(500, floori(float(experience_total) / 1000.0) + 1), 1, 500)
	_save()
	if experience_level > previous_level:
		_show_experience_level_up(experience_level)


func _show_experience_level_up(new_level: int) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "ارتقای سطح!"
	dialog.dialog_text = "تبریک! به سطح %d رسیدی.\nماجراجویی واژه‌ها ادامه دارد!" % new_level
	dialog.ok_button_text = "ادامه می‌دهم"
	add_child(dialog)
	dialog.popup_centered(Vector2i(360, 220))
	dialog.pivot_offset = dialog.size / 2.0
	dialog.scale = Vector2(0.72, 0.72)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(dialog, "scale", Vector2.ONE, 0.38)
	dialog.confirmed.connect(dialog.queue_free)
	_spawn_floating_text("ارتقای سطح تجربه  +%d" % new_level, GOLD)


func _set_icons8_home_button_icon(button: Button, cache_name: String, icon_url: String) -> void:
	if not is_instance_valid(button):
		return
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 42)
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		if cached_image.load(cache_path) == OK:
			button.icon = ImageTexture.create_from_image(cached_image)
			return
	var request := HTTPRequest.new()
	request.timeout = 20.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
		if response_code == 200 and is_instance_valid(button):
			var image := Image.new()
			if image.load_from_buffer(body) == OK:
				button.icon = ImageTexture.create_from_image(image)
				image.save_png(cache_path)
		request.queue_free()
	)
	var request_error := request.request(icon_url)
	if request_error != OK:
		request.queue_free()


func _set_icons8_texture_rect_icon(target: TextureRect, cache_name: String, icon_url: String) -> void:
	if not is_instance_valid(target):
		return
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		if cached_image.load(cache_path) == OK:
			target.texture = ImageTexture.create_from_image(cached_image)
			return
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
		if response_code == 200 and is_instance_valid(target):
			var image := Image.new()
			if image.load_png_from_buffer(body) == OK:
				target.texture = ImageTexture.create_from_image(image)
				var cache_file := FileAccess.open(cache_path, FileAccess.WRITE)
				if cache_file != null:
					cache_file.store_buffer(body)
		request.queue_free()
	)
	var request_error := request.request(icon_url)
	if request_error != OK:
		request.queue_free()


func _group_flag_icon_url(flag_id: int) -> String:
	var flag_icons := ["gift.png", "shield.png", "crown.png", "star.png", "trophy.png", "medal.png", "coins.png", "fire.png", "lightning-bolt.png", "search.png"]
	var safe_id := clampi(flag_id, 1, flag_icons.size())
	return "https://img.icons8.com/3d-fluency/96/%s" % flag_icons[safe_id - 1]


func _make_group_flag_badge(flag_id: int, badge_size: int = 54) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(badge_size, badge_size)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#183c34")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(5)
	badge.add_theme_stylebox_override("panel", style)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(badge_size - 14, badge_size - 14)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(icon)
	_set_icons8_texture_rect_icon(icon, "icons8_group_flag_%d" % clampi(flag_id, 1, 10), _group_flag_icon_url(flag_id))
	return badge


func _update_group_flag(group_id: String, flag_id: int) -> void:
	if flag_id < 1 or flag_id > 10:
		return
	var result: Dictionary = await CloudAccount.update_group_flag(group_id, flag_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "تغییر پرچم گروه انجام نشد.")), RED)
		return
	_set_status("پرچم گروه با موفقیت تغییر کرد.", GREEN)
	_show_group_chat_info(group_id)


func _show_group_flag_picker(group_id: String, selected_flag_id: int) -> void:
	var picker_panel := _panel(TEAL)
	content_box.add_child(picker_panel)
	var picker_box := VBoxContainer.new()
	picker_box.add_theme_constant_override("separation", 8)
	picker_panel.add_child(picker_box)
	var heading := Label.new()
	heading.text = "انتخاب پرچم گروه"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", GOLD)
	picker_box.add_child(heading)
	var hint := Label.new()
	hint.text = "رهبر و قائم‌مقام‌ها می‌توانند پرچم گروه را تغییر دهند."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", MUTED)
	picker_box.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	picker_box.add_child(grid)
	for flag_id in range(1, 11):
		var choice := Button.new()
		choice.custom_minimum_size = Vector2(54, 58)
		choice.tooltip_text = "پرچم شماره %d" % flag_id
		choice.add_theme_color_override("font_color", GOLD if flag_id == selected_flag_id else CREAM)
		choice.text = "✓" if flag_id == selected_flag_id else ""
		choice.add_theme_font_size_override("font_size", 16)
		var choice_style := StyleBoxFlat.new()
		choice_style.bg_color = Color("#315b4e") if flag_id == selected_flag_id else Color("#183c34")
		choice_style.border_color = GOLD if flag_id == selected_flag_id else TEAL
		choice_style.set_border_width_all(2)
		choice_style.set_corner_radius_all(12)
		choice.add_theme_stylebox_override("normal", choice_style)
		_set_icons8_home_button_icon(choice, "icons8_group_flag_choice_%d" % flag_id, _group_flag_icon_url(flag_id))
		choice.pressed.connect(_update_group_flag.bind(group_id, flag_id))
		grid.add_child(choice)


func _style_home_action_button(button: Button, accent: Color) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", Color("#fff3d0"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#142f2b")
	normal.border_color = accent.darkened(0.12)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(19)
	normal.shadow_color = Color(0, 0, 0, 0.34)
	normal.shadow_size = 9
	normal.shadow_offset = Vector2(0, 4)
	normal.content_margin_left = 7
	normal.content_margin_right = 7
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("#1c4039")
	hover.border_color = accent.lightened(0.12)
	hover.shadow_size = 12
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#0d2622")
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 1)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)

func _update_duel_invite_badge(button: Button) -> void:
	if guest_mode:
		return
	var result: Dictionary = await CloudAccount.get_duel_invites()
	if not is_instance_valid(button) or current_page != "map":
		return
	if result.get("ok", false):
		var count := (result.get("invites", []) as Array).size()
		button.text = "درخواست‌های مسابقه\n%d دعوت تازه" % count if count > 0 else "درخواست‌های مسابقه\nدعوت‌های دریافتی"
func _show_matchmaking() -> void:
	current_page = "matchmaking"
	_clear_content()
	_add_section_art("assets/backgrounds/letter-wheel.svg", 110)
	_add_page_heading("حریف‌یابی", "رقیب دلخواهت را پیدا کن و وارد مسابقه شو")
	var intro := _panel(GOLD)
	content_box.add_child(intro)
	var intro_label := Label.new()
	intro_label.text = "دو راه برای شروع رقابت داری؛ با یک بازیکن آنلاین به‌صورت تصادفی جفت شو یا دوستت را با تگ اختصاصی به مسابقه دعوت کن."
	intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_label.add_theme_color_override("font_color", CREAM)
	intro_label.add_theme_font_size_override("font_size", 14)
	intro.add_child(intro_label)
	var random_card := _panel(TEAL)
	content_box.add_child(random_card)
	var random_body := VBoxContainer.new()
	random_body.add_theme_constant_override("separation", 7)
	random_card.add_child(random_body)
	var random_title := Label.new()
	random_title.text = "حریف‌یابی تصادفی"
	random_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	random_title.add_theme_font_size_override("font_size", 21)
	random_title.add_theme_color_override("font_color", GOLD)
	random_body.add_child(random_title)
	var random_desc := Label.new()
	random_desc.text = "به صف بازیکنان منتظر بپیوند. با پیدا شدن حریف، مسابقه ۱۰ مرحله‌ای آغاز می‌شود."
	random_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	random_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	random_desc.add_theme_color_override("font_color", CREAM)
	random_body.add_child(random_desc)
	var random_button := _make_button("پیدا کردن حریف تصادفی", Color("#287c68"), CREAM)
	random_button.custom_minimum_size.y = 54
	_set_icons8_home_button_icon(random_button, "icons8_matchmaking_search", "https://img.icons8.com/3d-fluency/96/search.png")
	random_button.pressed.connect(_start_random_matchmaking)
	random_body.add_child(random_button)
	var tag_card := _panel(GOLD)
	content_box.add_child(tag_card)
	var tag_body := VBoxContainer.new()
	tag_body.add_theme_constant_override("separation", 8)
	tag_card.add_child(tag_body)
	var tag_title := Label.new()
	tag_title.text = "حریف با تگ بازیکن"
	tag_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_title.add_theme_font_size_override("font_size", 20)
	tag_title.add_theme_color_override("font_color", GOLD)
	tag_body.add_child(tag_title)
	var tag_desc := Label.new()
	tag_desc.text = "تگ اختصاصی دوستت را وارد کن تا دعوت مسابقه برایش ارسال شود."
	tag_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_desc.add_theme_color_override("font_color", MUTED)
	tag_body.add_child(tag_desc)
	var tag_input := LineEdit.new()
	tag_input.placeholder_text = "مثلاً BLD-12345678"
	tag_input.max_length = 12
	tag_input.custom_minimum_size.y = 50
	tag_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_input(tag_input)
	tag_body.add_child(tag_input)
	var send_button := _make_button("ارسال درخواست مسابقه", Color("#765a31"), CREAM)
	send_button.custom_minimum_size.y = 52
	_set_icons8_home_button_icon(send_button, "icons8_matchmaking_add_user", "https://img.icons8.com/3d-fluency/96/add-user-male.png")
	send_button.pressed.connect(func(): _send_duel_invite_by_tag(tag_input.text))
	tag_body.add_child(send_button)
	var invites_button := _make_button("درخواست‌های دریافتی", Color("#385b75"), CREAM)
	invites_button.custom_minimum_size.y = 52
	_set_icons8_home_button_icon(invites_button, "icons8_matchmaking_inbox", "https://img.icons8.com/3d-fluency/96/mail.png")
	invites_button.pressed.connect(_show_duel_invites)
	content_box.add_child(invites_button)
	var back := _make_button("بازگشت به نقشه", Color("#203e38"), CREAM)
	back.custom_minimum_size.y = 50
	_set_icons8_home_button_icon(back, "icons8_matchmaking_home", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _send_duel_invite_by_tag(raw_tag: String) -> void:
	var normalized_tag := raw_tag.strip_edges().to_upper().replace(" ", "")
	if not normalized_tag.begins_with("BLD-") or normalized_tag.length() != 12:
		_set_status("تگ را با قالب BLD-12345678 وارد کن.", RED)
		return
	var result: Dictionary = await CloudAccount.send_duel_invite_by_tag(normalized_tag)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال دعوت ناموفق بود.")), RED)
		return
	_set_status("دعوت مسابقه برای صاحب این تگ ارسال شد.", GREEN)

func _start_random_matchmaking() -> void:
	if guest_mode:
		_set_status("برای حریف‌یابی باید وارد حساب کاربری شوی.", GOLD)
		return
	var result: Dictionary = await CloudAccount.matchmaking_join()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ورود به صف حریف‌یابی ناموفق بود.")), RED)
		return
	if str(result.get("status", "")) == "matched":
		_show_duel_game(str(result.get("match_id", "")))
		return
	current_page = "matchmaking_wait"
	_clear_content()
	_add_page_heading("در جست‌وجوی حریف...", "در حال بررسی بازیکنان آماده مسابقه")
	var wait_panel := _panel(GOLD)
	content_box.add_child(wait_panel)
	var wait_body := VBoxContainer.new()
	wait_body.add_theme_constant_override("separation", 10)
	wait_body.alignment = BoxContainer.ALIGNMENT_CENTER
	wait_panel.add_child(wait_body)
	var search_icon := TextureRect.new()
	search_icon.custom_minimum_size = Vector2(78, 78)
	search_icon.size = Vector2(78, 78)
	search_icon.pivot_offset = Vector2(39, 39)
	search_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	search_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	search_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wait_body.add_child(search_icon)
	_set_icons8_texture_rect_icon(search_icon, "icons8_matchmaking_search_spinner", "https://img.icons8.com/3d-fluency/96/search.png")
	var search_tween := create_tween()
	search_tween.set_loops()
	search_tween.tween_property(search_icon, "rotation", TAU, 1.35).from(0.0).set_trans(Tween.TRANS_LINEAR)
	var wait_label := Label.new()
	wait_label.text = "در صف حریف‌یابی هستی. این صفحه را باز نگه دار.\nبه‌محض پیدا شدن بازیکن، مسابقه شروع می‌شود."
	wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wait_label.add_theme_font_size_override("font_size", 17)
	wait_label.add_theme_color_override("font_color", CREAM)
	wait_body.add_child(wait_label)
	var cancel := _make_button("لغو جست‌وجو", Color("#713e3b"), CREAM)
	cancel.custom_minimum_size.y = 50
	_set_icons8_home_button_icon(cancel, "icons8_matchmaking_cancel", "https://img.icons8.com/3d-fluency/96/cancel.png")
	cancel.pressed.connect(_cancel_random_matchmaking)
	content_box.add_child(cancel)
	while is_inside_tree() and current_page == "matchmaking_wait":
		await get_tree().create_timer(2.0).timeout
		if current_page != "matchmaking_wait":
			return
		var state: Dictionary = await CloudAccount.matchmaking_status()
		if not state.get("ok", false):
			_set_status(str(state.get("error", "بررسی وضعیت حریف‌یابی ناموفق بود.")), RED)
			return
		var status := str(state.get("status", "idle"))
		if status == "matched":
			_show_duel_game(str(state.get("match_id", "")))
			return
		if status == "expired" or status == "idle":
			_set_status("زمان انتظار تمام شد. دوباره حریف‌یابی را شروع کن.", GOLD)
			_show_matchmaking()
			return

func _cancel_random_matchmaking() -> void:
	await CloudAccount.matchmaking_cancel()
	_show_matchmaking()
func _show_duel_hub() -> void:
	current_page = "duel_hub"
	_clear_content()
	_add_section_art("assets/backgrounds/letter-wheel.svg", 118)
	_add_page_heading("میدان رقابت آنلاین", "رو‌در‌رو با بازیکنان واقعی رقابت کن")
	var hero := _panel(GOLD)
	content_box.add_child(hero)
	var hero_stack := VBoxContainer.new()
	hero_stack.add_theme_constant_override("separation", 7)
	hero.add_child(hero_stack)
	var hero_title := Label.new()
	hero_title.text = "آماده‌ای قهرمان؟"
	hero_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_title.add_theme_font_size_override("font_size", 23)
	hero_title.add_theme_color_override("font_color", GOLD)
	hero_stack.add_child(hero_title)
	var hero_subtitle := Label.new()
	hero_subtitle.text = "۱۰ مرحله واژه‌یابی؛ سرعت و دقتت را به حریف ثابت کن."
	hero_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_subtitle.add_theme_color_override("font_color", CREAM)
	hero_stack.add_child(hero_subtitle)
	var stats := GridContainer.new()
	stats.columns = 3
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("h_separation", 7)
	stats.add_theme_constant_override("v_separation", 7)
	content_box.add_child(stats)
	_add_profile_stat(stats, "برد", str(wins), GREEN)
	_add_profile_stat(stats, "باخت", str(losses), RED)
	var total := wins + losses
	_add_profile_stat(stats, "نرخ برد", "%d٪" % int(round(float(wins) * 100.0 / float(total))) if total > 0 else "۰٪", GOLD)
	var active_result: Dictionary = await CloudAccount.get_active_duel()
	if not is_inside_tree() or current_page != "duel_hub":
		return
	var active_match_id := str(active_result.get("match_id", "")) if active_result.get("ok", false) else ""
	var active_card := _panel(TEAL if not active_match_id.is_empty() else PANEL_ALT)
	content_box.add_child(active_card)
	var active_stack := VBoxContainer.new()
	active_stack.add_theme_constant_override("separation", 7)
	active_card.add_child(active_stack)
	var active_title := Label.new()
	active_title.text = "مسابقه در جریان" if not active_match_id.is_empty() else "مسابقه فعالی نداری"
	active_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	active_title.add_theme_font_size_override("font_size", 18)
	active_title.add_theme_color_override("font_color", TEAL if not active_match_id.is_empty() else CREAM)
	active_stack.add_child(active_title)
	var active_button := _make_button("ادامه مسابقه" if not active_match_id.is_empty() else "بررسی مسابقه فعال", Color("#287c68"), CREAM)
	active_button.pressed.connect(_resume_active_duel)
	active_stack.add_child(active_button)
	var invites_button := _make_button("درخواست‌های دریافتی", Color("#385b75"), CREAM)
	_set_icons8_home_button_icon(invites_button, "icons8_duel_history_invites", "https://img.icons8.com/3d-fluency/96/mail.png")
	invites_button.pressed.connect(_show_duel_invites)
	content_box.add_child(invites_button)
	var history_button := _make_button("تاریخچه مسابقات دونفره\nمشاهده نتایج و جزئیات کامل", Color("#254c45"), CREAM)
	history_button.custom_minimum_size.y = 68
	history_button.add_theme_font_size_override("font_size", 14)
	_set_icons8_home_button_icon(history_button, "icons8_duel_match_history", "https://img.icons8.com/3d-fluency/96/time-machine.png")
	history_button.pressed.connect(_show_duel_history)
	content_box.add_child(history_button)
	var leaderboard_button := _make_button("پیدا کردن حریف از جدول بازیکنان", Color("#765a31"), CREAM)
	leaderboard_button.pressed.connect(_show_leaderboard)
	content_box.add_child(leaderboard_button)
	var refresh_button := _make_button("به‌روزرسانی وضعیت رقابت", PANEL_ALT, CREAM)
	refresh_button.pressed.connect(_show_duel_hub)
	content_box.add_child(refresh_button)
	var back := _make_button("بازگشت به پروفایل", Color("#203e38"), CREAM)
	back.pressed.connect(_show_profile)
	content_box.add_child(back)

func _current_letters() -> Array:
	if duel_mode:
		return duel_current_letters
	return levels[level_index].get("letters", [])

func _show_duel_game(match_id: String) -> void:
	current_page = "duel_game"
	duel_mode = true
	duel_match_id = match_id
	duel_submission_pending = false
	var entry_result: Dictionary = await CloudAccount.enter_duel(match_id)
	if not entry_result.get("ok", false):
		duel_mode = false
		_set_status(str(entry_result.get("error", "ورود به مسابقه ثبت نشد.")), RED)
		_show_duel_hub()
		return
	await _refresh_duel_round()
	if duel_mode:
		if current_page != "duel_waiting":
			_show_game()
			_update_duel_game_timer_label()
		if duel_poll_timer == null:
			duel_poll_timer = Timer.new()
			duel_poll_timer.wait_time = 2.5
			duel_poll_timer.timeout.connect(_poll_duel_status)
			add_child(duel_poll_timer)
		duel_poll_timer.start()

func _refresh_duel_round() -> void:
	var result: Dictionary = await CloudAccount.get_duel_state(duel_match_id)
	if not result.get("ok", false):
		duel_mode = false
		_set_status(str(result.get("error", "وضعیت مسابقه دریافت نشد.")), RED)
		_show_map()
		return
	var state: Dictionary = result.get("state", {})
	duel_opponent_profile = result.get("opponent_profile", {})
	duel_personal_timeout = bool(state.get("player_time_expired", false))
	duel_remaining_seconds = int(state.get("remaining_wait_seconds", state.get("remaining_match_seconds", 600))) if bool(state.get("waiting_for_opponent", false)) else int(state.get("remaining_match_seconds", 600))
	_apply_cloud_profile(result.get("profile", {}))
	if str(state.get("status", "")) == "completed":
		_show_duel_result(_duel_winner_id(state), int(state.get("winner_elapsed_ms", 0)))
		return
	if bool(state.get("waiting_for_opponent", false)):
		_show_duel_waiting(int(state.get("remaining_wait_seconds", 600)))
		return
	duel_round_number = int(state.get("current_round", 1))
	duel_current_letters = state.get("letters", [])
	duel_answer_count = int(state.get("answer_count", 0))
	duel_found_words = state.get("found_words", [])
	if level_label != null and is_instance_valid(level_label):
		level_label.text = "رقابت %02d از ۱۰" % duel_round_number
	_update_duel_game_timer_label()
	if board_box != null and is_instance_valid(board_box):
		_render_board()
	if letters_grid != null and is_instance_valid(letters_grid):
		_render_letters()

func _poll_duel_status() -> void:
	if not duel_mode or duel_poll_busy or duel_match_id.is_empty():
		return
	duel_poll_busy = true
	var result: Dictionary = await CloudAccount.get_duel_state(duel_match_id)
	if result.get("ok", false):
		_apply_cloud_profile(result.get("profile", {}))
		var state: Dictionary = result.get("state", {})
		duel_opponent_profile = result.get("opponent_profile", {})
		duel_personal_timeout = bool(state.get("player_time_expired", false))
		duel_remaining_seconds = int(state.get("remaining_wait_seconds", state.get("remaining_match_seconds", 0))) if bool(state.get("waiting_for_opponent", false)) else int(state.get("remaining_match_seconds", 0))
		if str(state.get("status", "")) == "completed":
			_show_duel_result(_duel_winner_id(state), int(state.get("winner_elapsed_ms", 0)))
		elif bool(state.get("waiting_for_opponent", false)):
			if current_page != "duel_waiting":
				_show_duel_waiting(duel_remaining_seconds)
			else:
				_update_duel_waiting_countdown(duel_remaining_seconds)
		elif current_page == "duel_game":
			_update_duel_game_timer_label()
	duel_poll_busy = false

func _show_duel_waiting(remaining_seconds: int = 600) -> void:
	current_page = "duel_waiting"
	_clear_content()
	var waiting_card := _panel(GOLD)
	content_box.add_child(waiting_card)
	var waiting_stack := VBoxContainer.new()
	waiting_stack.add_theme_constant_override("separation", 12)
	waiting_card.add_child(waiting_stack)
	var title := Label.new()
	title.text = "زمان تو تمام شد" if duel_personal_timeout else "نوبت حریف است"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", GOLD)
	waiting_stack.add_child(title)
	duel_waiting_message_label = Label.new()
	duel_waiting_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	duel_waiting_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	duel_waiting_message_label.add_theme_color_override("font_color", CREAM)
	waiting_stack.add_child(duel_waiting_message_label)
	_update_duel_waiting_countdown(remaining_seconds)
	var back := _make_button("بازگشت به نقشه", Color("#203e38"), CREAM)
	back.pressed.connect(_leave_duel_to_map)
	content_box.add_child(back)

func _update_duel_waiting_countdown(remaining_seconds: int) -> void:
	if duel_waiting_message_label == null or not is_instance_valid(duel_waiting_message_label):
		return
	var safe_seconds := maxi(0, remaining_seconds)
	var minutes := int(safe_seconds / 60)
	var seconds := safe_seconds % 60
	if duel_personal_timeout:
		duel_waiting_message_label.text = "مهلت ۱۰ دقیقه‌ای تو به پایان رسیده است.\nزمان باقی‌مانده برای حریف: %02d:%02d\nپس از پایان زمان حریف، نتیجه بر اساس پیشرفت هر دو نفر ثبت می‌شود." % [minutes, seconds]
	else:
		duel_waiting_message_label.text = "زمان هر بازیکن از لحظه ورود خودش محاسبه می‌شود.\nتا تعیین نتیجه: %02d:%02d\nاگر حریف بیش از یک ثانیه از زمان ثبت‌شده تو عبور کند، نتیجه به سود تو ثبت می‌شود." % [minutes, seconds]

func _update_duel_game_timer_label() -> void:
	if subtitle_label == null or not is_instance_valid(subtitle_label):
		return
	var safe_seconds := maxi(0, duel_remaining_seconds)
	var minutes := int(safe_seconds / 60)
	var seconds := safe_seconds % 60
	subtitle_label.text = "زمان اختصاصی تو: ۱۰ دقیقه  ·  باقی‌مانده: %02d:%02d" % [minutes, seconds]

func _show_duel_history() -> void:
	current_page = "duel_history"
	_clear_content()
	_add_page_heading("تاریخچه مسابقات دونفره", "نتایج، زمان‌ها و عملکردت در تمام رقابت‌ها")
	var loading := Label.new()
	loading.text = "در حال دریافت تاریخچه مسابقات..."
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_theme_color_override("font_color", MUTED)
	content_box.add_child(loading)
	var result: Dictionary = await CloudAccount.get_duel_history()
	if not is_inside_tree() or current_page != "duel_history":
		return
	_clear_content()
	_add_page_heading("تاریخچه مسابقات دونفره", "جزئیات کامل رقابت‌های ثبت‌شده")
	if not result.get("ok", false):
		_set_status(str(result.get("error", "دریافت تاریخچه ناموفق بود.")), RED)
	else:
		var history: Array = result.get("history", [])
		if history.is_empty():
			var empty := Label.new()
			empty.text = "هنوز مسابقه دونفره‌ای در تاریخچه‌ات ثبت نشده است."
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.add_theme_color_override("font_color", MUTED)
			content_box.add_child(empty)
		else:
			for item_value in history:
				if not item_value is Dictionary:
					continue
				var item: Dictionary = item_value
				var result_key := str(item.get("result", "unknown"))
				var result_text := "پیروزی" if result_key == "win" else ("شکست" if result_key == "loss" else ("مساوی" if result_key == "draw" else "در انتظار نتیجه"))
				var result_color := GREEN if result_key == "win" else (RED if result_key == "loss" else GOLD)
				var card := _panel(result_color)
				content_box.add_child(card)
				var stack := VBoxContainer.new()
				stack.add_theme_constant_override("separation", 6)
				card.add_child(stack)
				var heading := Label.new()
				heading.text = "%s  ·  %s" % [result_text, str(item.get("opponent_name", "بازیکن"))]
				heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				heading.add_theme_font_size_override("font_size", 17)
				heading.add_theme_color_override("font_color", result_color)
				stack.add_child(heading)
				var tag := str(item.get("opponent_tag", ""))
				var match_type := str(item.get("match_type", ""))
				var type_text := "چت گروهی" if match_type == "group_chat" else ("دعوت مستقیم" if match_type == "direct_invite" else "حریف‌یابی تصادفی")
				var date_text := _format_duel_history_date(str(item.get("started_at", "")))
				var duration := int(item.get("duration_seconds", 0))
				var details := Label.new()
				var finish_date_text := _format_duel_history_date(str(item.get("finished_at", "")))
				details.text = "شناسه مسابقه: %s\nشناسه حریف: %s\nروش شروع: %s\nشروع: %s\nپایان: %s\nمدت مسابقه: %s\nپیشرفت تو: مرحله %s از ۱۰ · %s واژه · %s\nپیشرفت حریف: مرحله %s از ۱۰ · %s واژه · %s\nراهنماهای مصرف‌شده: تو %s، حریف %s" % [
					str(item.get("match_id", "")), tag if not tag.is_empty() else "ثبت نشده", type_text,
					date_text, finish_date_text,
					("%d دقیقه و %02d ثانیه" % [int(duration / 60), duration % 60]) if duration > 0 else "نامشخص",
					str(item.get("my_round", 1)), str(item.get("my_words_found", 0)), "تکمیل شد" if bool(item.get("my_completed", false)) else "ناتمام",
					str(item.get("opponent_round", 1)), str(item.get("opponent_words_found", 0)), "تکمیل شد" if bool(item.get("opponent_completed", false)) else "ناتمام",
					str(item.get("my_hints_used", 0)), str(item.get("opponent_hints_used", 0))
				]
				details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				details.add_theme_color_override("font_color", CREAM)
				stack.add_child(details)
				var times := Label.new()
				times.text = "زمان تو: %s  ·  زمان حریف: %s" % [
					_format_duel_elapsed(int(item.get("my_elapsed_ms", 0))),
					_format_duel_elapsed(int(item.get("opponent_elapsed_ms", 0)))
				]
				times.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				times.add_theme_color_override("font_color", GOLD)
				stack.add_child(times)
	var back := _make_button("بازگشت به میدان رقابت", Color("#203e38"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_duel_history_back", "https://img.icons8.com/3d-fluency/96/left.png")
	back.pressed.connect(_show_duel_hub)
	content_box.add_child(back)

func _format_duel_history_date(value: String) -> String:
	if value.is_empty():
		return "نامشخص"
	var date_parts := Time.get_datetime_dict_from_datetime_string(value, true)
	if date_parts.is_empty():
		return value
	return "%04d/%02d/%02d  %02d:%02d" % [
		int(date_parts.get("year", 0)), int(date_parts.get("month", 0)),
		int(date_parts.get("day", 0)), int(date_parts.get("hour", 0)),
		int(date_parts.get("minute", 0))
	]

func _format_duel_elapsed(milliseconds: int) -> String:
	if milliseconds <= 0:
		return "ثبت نشده"
	var total_seconds := int(milliseconds / 1000)
	return "%d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _duel_winner_id(result: Dictionary) -> String:
	if bool(result.get("is_draw", false)):
		return ""
	var value = result.get("winner_id", "")
	return "" if value == null else str(value)

func _show_duel_result(winner_id: String, elapsed_ms: int) -> void:
	current_page = "duel_result"
	if duel_poll_timer != null:
		duel_poll_timer.stop()
	duel_mode = false
	_clear_content()
	var is_draw := winner_id.is_empty()
	var won := not is_draw and winner_id == CloudAccount.user_id
	var reward_xp := 20 if is_draw else (50 if won else 5)
	var result_card := _panel(GOLD if won or is_draw else RED)
	content_box.add_child(result_card)
	var result_stack := VBoxContainer.new()
	result_stack.add_theme_constant_override("separation", 10)
	result_card.add_child(result_stack)
	var result_art := TextureRect.new()
	result_art.texture = load("res://assets/rewards/treasure-chest.svg") if won else load("res://assets/characters/mascot.svg")
	result_art.custom_minimum_size = Vector2(150, 126)
	result_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_stack.add_child(result_art)
	var heading := Label.new()
	heading.text = "رقابت پایاپای، مساوی!" if is_draw else ("پیروزی در میدان!" if won else "رقابت به پایان رسید")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", GOLD if won else CREAM)
	result_stack.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "عملکرد دو بازیکن تا پایان مهلت ۱۰ دقیقه‌ای برابر بود." if is_draw else ("تبریک! این مسابقه را با موفقیت پشت سر گذاشتی." if won else "این بار حریف عملکرد بهتری داشت؛ برای مسابقه بعدی آماده شو.")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", MUTED)
	result_stack.add_child(subtitle)
	var xp_label := Label.new()
	xp_label.text = "+%d XP" % reward_xp
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.add_theme_font_size_override("font_size", 24)
	xp_label.add_theme_color_override("font_color", GOLD)
	result_stack.add_child(xp_label)
	var time_label := Label.new()
	time_label.text = "نتیجه بر اساس پیشرفت برابر در پایان ۱۰ دقیقه، مساوی شد." if is_draw and elapsed_ms <= 0 else ("اختلاف زمان کمتر از یک ثانیه بود." if is_draw else ("برنده بر اساس بیشترین پیشرفت در مهلت ۱۰ دقیقه‌ای مشخص شد." if elapsed_ms <= 0 else "زمان ثبت‌شده برنده: %.1f ثانیه" % (float(elapsed_ms) / 1000.0)))
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", 18)
	time_label.add_theme_color_override("font_color", CREAM)
	result_stack.add_child(time_label)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("h_separation", 8)
	result_stack.add_child(stats)
	_add_profile_stat(stats, "بردهای ثبت‌شده", str(wins), GREEN)
	_add_profile_stat(stats, "باخت‌های ثبت‌شده", str(losses), RED)
	var arena := _make_button("بازگشت به میدان رقابت", Color("#765a31"), CREAM)
	arena.pressed.connect(_show_duel_hub)
	content_box.add_child(arena)
	var back := _make_button("بازگشت به نقشه", Color("#203e38"), CREAM)
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _leave_duel_to_map() -> void:
	duel_mode = false
	duel_match_id = ""
	_show_map()

func _send_duel_invite_to(target_user_id: String) -> void:
	if guest_mode or target_user_id.is_empty() or target_user_id == CloudAccount.user_id:
		return
	var result: Dictionary = await CloudAccount.send_duel_invite(target_user_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال دعوت مسابقه انجام نشد.")), RED)
		return
	_set_status("دعوت مسابقهٔ ۱۰مرحله‌ای ارسال شد.", GREEN)

func _resume_active_duel() -> void:
	var result: Dictionary = await CloudAccount.get_active_duel()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "مسابقه فعال پیدا نشد.")), RED)
		return
	var match_id := str(result.get("match_id", ""))
	if match_id.is_empty():
		_set_status("در حال حاضر مسابقه فعالی نداری.", MUTED)
		return
	_show_duel_game(match_id)

func _show_duel_invites() -> void:
	current_page = "duel_invites"
	_clear_content()
	_add_section_art("assets/backgrounds/letter-wheel.svg", 92)
	_add_page_heading("درخواست‌های مسابقه", "دعوت بازیکنان را بررسی کن و وارد رقابت شو")
	var result: Dictionary = await CloudAccount.get_duel_invites()
	if not is_inside_tree() or current_page != "duel_invites":
		return
	if not result.get("ok", false):
		_set_status(str(result.get("error", "درخواست‌ها بارگذاری نشدند.")), RED)
	else:
		var invites: Array = result.get("invites", [])
		var count_label := Label.new()
		count_label.text = "%d درخواست در انتظار پاسخ" % invites.size()
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_label.add_theme_color_override("font_color", GOLD)
		content_box.add_child(count_label)
		if invites.is_empty():
			var empty_card := _panel(PANEL_ALT)
			content_box.add_child(empty_card)
			var empty := Label.new()
			empty.text = "فعلاً دعوتی نداری. از جدول بازیکنان می‌توانی دوستانت را به مسابقه دعوت کنی."
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty.add_theme_color_override("font_color", MUTED)
			empty_card.add_child(empty)
		for invite in invites:
			var invite_id := str(invite.get("id", ""))
			var sender: Dictionary = invite.get("sender", {})
			var card := _panel(GOLD)
			content_box.add_child(card)
			var body := VBoxContainer.new()
			body.add_theme_constant_override("separation", 8)
			card.add_child(body)
			var identity := HBoxContainer.new()
			identity.add_theme_constant_override("separation", 10)
			body.add_child(identity)
			var avatar := _build_avatar_widget(str(sender.get("avatar_path", "")), str(sender.get("equipped_frame_id", "")), 62, str(sender.get("equipped_avatar_id", "")))
			identity.add_child(avatar)
			var identity_text := VBoxContainer.new()
			identity_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			identity_text.alignment = BoxContainer.ALIGNMENT_CENTER
			identity.add_child(identity_text)
			var name := Label.new()
			name.text = _player_name_with_badges(sender)
			name.add_theme_font_size_override("font_size", 17)
			name.add_theme_color_override("font_color", CREAM)
			identity_text.add_child(name)
			var level := Label.new()
			level.text = "سطح %d · دعوت به رقابت ۱۰ مرحله‌ای" % maxi(1, int(ceil(float(sender.get("current_level", 1)) / 20.0)))
			level.add_theme_font_size_override("font_size", 12)
			level.add_theme_color_override("font_color", GOLD)
			identity_text.add_child(level)
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 8)
			body.add_child(actions)
			var accept := _make_button("پذیرش و شروع", Color("#287c68"), CREAM)
			_set_icons8_home_button_icon(accept, "icons8_duel_invite_accept", "https://img.icons8.com/3d-fluency/96/checked-checkbox.png")
			accept.add_theme_constant_override("icon_max_width", 34)
			accept.pressed.connect(func(): _accept_duel_invite(invite_id))
			actions.add_child(accept)
			var decline := _make_button("رد دعوت", Color("#713e3b"), CREAM)
			_set_icons8_home_button_icon(decline, "icons8_duel_invite_decline", "https://img.icons8.com/3d-fluency/96/cancel.png")
			decline.add_theme_constant_override("icon_max_width", 34)
			decline.pressed.connect(func(): _decline_duel_invite(invite_id))
			actions.add_child(decline)
	var refresh := _make_button("به‌روزرسانی درخواست‌ها", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(refresh, "icons8_duel_invites_refresh", "https://img.icons8.com/3d-fluency/96/refresh.png")
	refresh.add_theme_constant_override("icon_max_width", 34)
	refresh.pressed.connect(_show_duel_invites)
	content_box.add_child(refresh)
	var back := _make_button("بازگشت به میدان رقابت", Color("#203e38"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_duel_invites_back", "https://img.icons8.com/3d-fluency/96/home.png")
	back.add_theme_constant_override("icon_max_width", 34)
	back.pressed.connect(_show_duel_hub)
	content_box.add_child(back)

func _accept_duel_invite(invite_id: String) -> void:
	var result: Dictionary = await CloudAccount.accept_duel_invite(invite_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "شروع مسابقه انجام نشد.")), RED)
		return
	_show_duel_game(str(result.get("match_id", "")))

func _decline_duel_invite(invite_id: String) -> void:
	var result: Dictionary = await CloudAccount.decline_duel_invite(invite_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "رد دعوت انجام نشد.")), RED)
		return
	_show_duel_invites()

func _show_global_chat() -> void:
	current_page = "global_chat"
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	active_group_chat_id = ""
	active_group_chat_name = ""
	daily_wheel_busy = false
	_clear_content()
	_add_page_heading("گفت‌وگوی عمومی Alishams", "انجمن زنده کاربران، با امکانات کامل پیام‌رسانی")
	var intro_panel := _panel(Color("#8d7548"))
	content_box.add_child(intro_panel)
	var intro := Label.new()
	intro.text = "گفت‌وگوی عمومی بازی اکنون از انجمن رسمی Alishams استفاده می‌کند. پیام متنی، تصویر، فایل، پیام صوتی، واکنش، پاسخ و جست‌وجوی پیام‌ها در همان محیط در دسترس است."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", CREAM)
	intro_panel.add_child(intro)
	var open_chat := _make_button("ورود به انجمن گفت‌وگو", Color("#a8d84b"), Color("#10200e"))
	open_chat.custom_minimum_size = Vector2(0, 58)
	open_chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_chat.add_theme_font_size_override("font_size", 17)
	open_chat.pressed.connect(_launch_community_chat)
	content_box.add_child(open_chat)
	chat_status_label = Label.new()
	chat_status_label.text = "برای استفاده از انجمن، با حساب بازی وارد شو." if guest_mode or not CloudAccount.is_authenticated() else "ورود با نشست فعلی بازی انجام می‌شود؛ نیازی به ورود دوباره نیست."
	chat_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chat_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_status_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(chat_status_label)
	open_chat.disabled = guest_mode or not CloudAccount.is_authenticated()

	var wheel_panel := _panel(Color("#d8b15c"))
	var wheel_style := StyleBoxFlat.new()
	wheel_style.bg_color = Color("#153b32")
	wheel_style.border_color = Color("#d8b15c")
	wheel_style.set_border_width_all(2)
	wheel_style.set_corner_radius_all(22)
	wheel_style.shadow_color = Color(0.82, 0.57, 0.18, 0.24)
	wheel_style.shadow_size = 10
	wheel_style.shadow_offset = Vector2(0, 4)
	wheel_style.content_margin_left = 12
	wheel_style.content_margin_right = 12
	wheel_style.content_margin_top = 14
	wheel_style.content_margin_bottom = 14
	wheel_panel.add_theme_stylebox_override("panel", wheel_style)
	wheel_panel.add_theme_constant_override("separation", 8)
	content_box.add_child(wheel_panel)
	var wheel_content := VBoxContainer.new()
	wheel_content.add_theme_constant_override("separation", 8)
	wheel_panel.add_child(wheel_content)
	var wheel_title := Label.new()
	wheel_title.text = "گردونه شانس روزانه"
	wheel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wheel_title.add_theme_font_size_override("font_size", 20)
	wheel_title.add_theme_color_override("font_color", GOLD)
	wheel_content.add_child(wheel_title)
	var wheel_subtitle := Label.new()
	wheel_subtitle.text = "هر روز یک بار بچرخون و از ۱۰ تا ۱۰۰ سکه جایزه بگیر!"
	wheel_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wheel_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wheel_subtitle.add_theme_font_size_override("font_size", 13)
	wheel_subtitle.add_theme_color_override("font_color", CREAM)
	wheel_content.add_child(wheel_subtitle)

	var wheel_center := CenterContainer.new()
	wheel_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wheel_content.add_child(wheel_center)
	# اندازه گردونه با عرض واقعی صفحه هماهنگ می‌شود تا در گوشی‌های باریک
	# هیچ‌کدام از اجزای آن از محدوده کارت بیرون نزند.
	var wheel_size := clampf(get_viewport_rect().size.x - 96.0, 200.0, 270.0)
	var wheel_stage := Control.new()
	wheel_stage.custom_minimum_size = Vector2(wheel_size, wheel_size)
	wheel_center.add_child(wheel_stage)
	daily_wheel_graphic = LuckyWheelGraphic.new()
	daily_wheel_graphic.custom_minimum_size = Vector2(wheel_size, wheel_size)
	daily_wheel_graphic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel_stage.add_child(daily_wheel_graphic)
	daily_wheel_pointer = Polygon2D.new()
	daily_wheel_pointer.color = Color("#ffe39a")
	var wheel_center_point := Vector2(wheel_size * 0.5, wheel_size * 0.5)
	var wheel_scale := wheel_size / 270.0
	daily_wheel_pointer.position = wheel_center_point
	daily_wheel_pointer.polygon = PackedVector2Array([
		Vector2(0, -133 * wheel_scale),
		Vector2(-16 * wheel_scale, -108 * wheel_scale),
		Vector2(16 * wheel_scale, -108 * wheel_scale)
	])
	daily_wheel_pointer.z_index = 3
	wheel_stage.add_child(daily_wheel_pointer)
	daily_wheel_spin_button = _make_button("بچرخون", Color("#f0cf79"), Color("#17352b"))
	var spin_button_size := Vector2(minf(112.0, wheel_size * 0.46), 58.0)
	daily_wheel_spin_button.custom_minimum_size = spin_button_size
	daily_wheel_spin_button.size = spin_button_size
	daily_wheel_spin_button.position = (Vector2(wheel_size, wheel_size) - spin_button_size) * 0.5
	daily_wheel_spin_button.add_theme_font_size_override("font_size", 16)
	daily_wheel_spin_button.add_theme_constant_override("icon_max_width", 30)
	_set_icons8_home_button_icon(daily_wheel_spin_button, "icons8_daily_wheel_spin", "https://img.icons8.com/3d-fluency/96/roulette.png")
	daily_wheel_spin_button.pressed.connect(_on_daily_wheel_spin_pressed)
	wheel_stage.add_child(daily_wheel_spin_button)

	var wheel_reward_row := HBoxContainer.new()
	wheel_reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wheel_reward_row.add_theme_constant_override("separation", 7)
	wheel_content.add_child(wheel_reward_row)
	var wheel_coin_icon := TextureRect.new()
	wheel_coin_icon.custom_minimum_size = Vector2(29, 29)
	wheel_coin_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	wheel_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wheel_reward_row.add_child(wheel_coin_icon)
	_set_icons8_texture_rect_icon(wheel_coin_icon, "icons8_daily_wheel_coins", "https://img.icons8.com/3d-fluency/96/coins.png")
	daily_wheel_reward_label = Label.new()
	daily_wheel_reward_label.text = "جایزه این چرخش: هنوز مشخص نشده"
	daily_wheel_reward_label.add_theme_font_size_override("font_size", 15)
	daily_wheel_reward_label.add_theme_color_override("font_color", GOLD)
	wheel_reward_row.add_child(daily_wheel_reward_label)
	daily_wheel_status_label = Label.new()
	daily_wheel_status_label.text = "برای دریافت جایزه، وارد حساب بازی شو."
	daily_wheel_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	daily_wheel_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	daily_wheel_status_label.add_theme_font_size_override("font_size", 12)
	daily_wheel_status_label.add_theme_color_override("font_color", MUTED)
	wheel_content.add_child(daily_wheel_status_label)
	daily_wheel_spin_button.disabled = guest_mode or not CloudAccount.is_authenticated()
	if not guest_mode and CloudAccount.is_authenticated():
		_load_daily_wheel_status()

	var game_actions := HBoxContainer.new()
	game_actions.add_theme_constant_override("separation", 8)
	content_box.add_child(game_actions)
	var invites := _make_button("دعوت‌های بازی", Color("#294c43"), GOLD)
	_set_icons8_home_button_icon(invites, "icons8_global_chat_game_invites", "https://img.icons8.com/3d-fluency/96/mail.png")
	invites.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	invites.pressed.connect(_show_duel_invites)
	game_actions.add_child(invites)
	var back := _make_button("بازگشت به نقشه مراحل", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_global_chat_back_to_map", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _daily_wheel_digits(value: int) -> String:
	var result := str(value)
	for pair in [["0", "۰"], ["1", "۱"], ["2", "۲"], ["3", "۳"], ["4", "۴"], ["5", "۵"], ["6", "۶"], ["7", "۷"], ["8", "۸"], ["9", "۹"]]:
		result = result.replace(pair[0], pair[1])
	return result

func _load_daily_wheel_status() -> void:
	if daily_wheel_status_label == null or not is_instance_valid(daily_wheel_status_label):
		return
	daily_wheel_status_label.text = "در حال بررسی شانس امروز…"
	var result: Dictionary = await CloudAccount.daily_wheel(false)
	if current_page != "global_chat" or daily_wheel_status_label == null or not is_instance_valid(daily_wheel_status_label):
		return
	if not result.get("ok", false):
		daily_wheel_status_label.text = str(result.get("error", "وضعیت گردونه دریافت نشد."))
		return
	var profile: Variant = result.get("profile", {})
	if profile is Dictionary:
		_apply_cloud_profile(profile)
	daily_wheel_claimed_today = bool(result.get("already_claimed", false))
	if daily_wheel_claimed_today:
		var previous_reward := int(result.get("reward", 0))
		daily_wheel_reward_label.text = "جایزه امروز: %s سکه" % _daily_wheel_digits(previous_reward)
		daily_wheel_status_label.text = "امروز گردونه را چرخانده‌ای. فردا دوباره شانس داری."
		daily_wheel_spin_button.disabled = true
		_set_daily_wheel_resting_angle(previous_reward)
	else:
		daily_wheel_reward_label.text = "جایزه این چرخش: ۱۰ تا ۱۰۰ سکه"
		daily_wheel_status_label.text = "آماده‌ای؟ شانس امروزت منتظرته!"
		daily_wheel_spin_button.disabled = false

func _set_daily_wheel_resting_angle(reward: int) -> void:
	if daily_wheel_graphic == null or not is_instance_valid(daily_wheel_graphic):
		return
	var prizes: Array[int] = [10, 20, 30, 40, 50, 60, 80, 100]
	var index := prizes.find(reward)
	if index < 0:
		return
	var middle_angle := -PI / 2.0 + TAU * (float(index) + 0.5) / float(prizes.size())
	daily_wheel_pointer.rotation = fposmod(-PI / 2.0 - middle_angle, TAU)

func _on_daily_wheel_spin_pressed() -> void:
	if daily_wheel_busy or daily_wheel_claimed_today:
		return
	if guest_mode or not CloudAccount.is_authenticated():
		if daily_wheel_status_label != null:
			daily_wheel_status_label.text = "برای چرخاندن گردونه ابتدا وارد حساب بازی شو."
		return
	daily_wheel_busy = true
	daily_wheel_spin_button.disabled = true
	daily_wheel_status_label.text = "گردونه در حال چرخش است…"
	var result: Dictionary = await CloudAccount.daily_wheel(true)
	if current_page != "global_chat":
		daily_wheel_busy = false
		return
	if not result.get("ok", false):
		daily_wheel_busy = false
		daily_wheel_spin_button.disabled = false
		daily_wheel_status_label.text = str(result.get("error", "چرخاندن گردونه انجام نشد."))
		return
	var reward := int(result.get("reward", 0))
	var profile: Variant = result.get("profile", {})
	if profile is Dictionary:
		_apply_cloud_profile(profile)
	if bool(result.get("already_claimed", false)) and reward > 0:
		daily_wheel_claimed_today = true
		daily_wheel_reward_label.text = "جایزه امروز: %s سکه" % _daily_wheel_digits(reward)
		daily_wheel_status_label.text = "جایزه امروزت قبلاً دریافت شده است."
		_set_daily_wheel_resting_angle(reward)
		daily_wheel_busy = false
		daily_wheel_spin_button.disabled = true
		return
	if reward <= 0:
		daily_wheel_busy = false
		daily_wheel_spin_button.disabled = false
		daily_wheel_status_label.text = "جایزه معتبر از سرور دریافت نشد. دوباره تلاش کن."
		return
	var prizes: Array[int] = [10, 20, 30, 40, 50, 60, 80, 100]
	var prize_index := prizes.find(reward)
	if prize_index < 0:
		daily_wheel_busy = false
		daily_wheel_spin_button.disabled = false
		daily_wheel_status_label.text = "مقدار جایزه نامعتبر است."
		return
	var segment_middle := -PI / 2.0 + TAU * (float(prize_index) + 0.5) / float(prizes.size())
	var desired_rotation := fposmod(-PI / 2.0 - segment_middle, TAU)
	var current_rotation := daily_wheel_pointer.rotation
	var rotation_delta := fposmod(desired_rotation - fposmod(current_rotation, TAU), TAU)
	var tween := create_tween()
	tween.tween_property(daily_wheel_pointer, "rotation", current_rotation + TAU * 6.0 + rotation_delta, 4.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	if current_page != "global_chat":
		daily_wheel_busy = false
		return
	daily_wheel_claimed_today = true
	daily_wheel_busy = false
	daily_wheel_reward_label.text = "برنده شدی: %s سکه" % _daily_wheel_digits(reward)
	daily_wheel_status_label.text = "تبریک! %s سکه به موجودی حسابت اضافه شد. فردا دوباره امتحان کن." % _daily_wheel_digits(reward)
	daily_wheel_spin_button.disabled = true


func _open_game_guide() -> void:
	var guide_plugin = Engine.get_singleton("BaladiCommunityWebView")
	if guide_plugin == null:
		OS.shell_open("https://alishams.ir/baladi-guide.html")
		return
	guide_plugin.call("openGameGuide")

func _launch_community_chat() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = "برای ورود به انجمن، ابتدا وارد حساب بازی شو."
		return
	var session_valid: bool = await CloudAccount._refresh_if_needed()
	if not session_valid:
		_set_status("نشست بازی منقضی شده است. دوباره وارد حساب شو.", RED)
		return
	var webview = Engine.get_singleton("BaladiCommunityWebView")
	if webview == null:
		_set_status("ماژول انجمن در این نسخه نصب نشده است. نسخه جدید بازی را دریافت کن.", RED)
		return
	var session_callback := Callable(self, "_on_community_session_updated")
	if webview.has_signal("session_updated") and not webview.is_connected("session_updated", session_callback):
		webview.connect("session_updated", session_callback)
	var user_payload := {
		"id": CloudAccount.user_id,
		"email": CloudAccount.user_email,
		"aud": "authenticated",
		"role": "authenticated",
		"app_metadata": {"provider": "email", "providers": ["email"]},
		"user_metadata": {"full_name": CloudAccount.display_name}
	}
	webview.call(
		"openCommunityChat",
		CloudAccount.access_token,
		CloudAccount.refresh_token,
		float(CloudAccount.expires_at),
		JSON.stringify(user_payload)
	)

func _on_community_session_updated(session_json: String) -> void:
	CloudAccount.accept_external_session(session_json)

func _unlock_global_chat() -> void:
	# Legacy entry point retained for older UI references; public chat has no purchase gate.
	chat_unlocked = true
	_show_global_chat()

func _refresh_global_chat() -> void:
	if current_page not in ["global_chat", "group_chat"]:
		return
	if chat_poll_busy or chat_messages_box == null or not is_instance_valid(chat_messages_box):
		return
	chat_poll_busy = true
	var requested_page := current_page
	var requested_group_id := active_group_chat_id
	var should_keep_bottom := chat_scroll_to_bottom
	if chat_scroll_container != null and is_instance_valid(chat_scroll_container):
		var scroll_bar := chat_scroll_container.get_v_scroll_bar()
		should_keep_bottom = should_keep_bottom or scroll_bar.value >= scroll_bar.max_value - 48
	var result: Dictionary
	if requested_page == "group_chat" and not requested_group_id.is_empty():
		result = await CloudAccount.get_group_chat_messages(requested_group_id)
	else:
		result = await CloudAccount.get_global_chat_messages()
	# Never rebuild chat controls while the player is pressing the accept button.
	if group_duel_accepting or group_chat_interaction_active:
		chat_poll_busy = false
		return
	var still_same_chat := current_page == requested_page and active_group_chat_id == requested_group_id
	if result.get("ok", false) and still_same_chat and requested_page == "group_chat":
		# Both participants enter the same match automatically once the server confirms acceptance.
		for chat_message in result.get("messages", []):
			var accepted_request: Variant = chat_message.get("group_duel_request", null)
			if accepted_request is Dictionary and str(accepted_request.get("status", "")) == "accepted":
				var accepted_participants := [str(accepted_request.get("requester_id", "")), str(accepted_request.get("accepted_by", ""))]
				var accepted_match_id := str(accepted_request.get("match_id", ""))
				if CloudAccount.user_id in accepted_participants and not accepted_match_id.is_empty():
					chat_poll_busy = false
					_show_duel_game(accepted_match_id)
					return
	if result.get("ok", false) and still_same_chat and chat_messages_box != null and is_instance_valid(chat_messages_box):
		if requested_page == "group_chat":
			active_group_role = str(result.get("role", "")).strip_edges().to_lower()
		for child in chat_messages_box.get_children():
			child.queue_free()
		var visible_messages: Array = result.get("messages", [])
		print("[Baladi][Chat] page=", requested_page, " messages=", visible_messages.size())
		if visible_messages.is_empty():
			var empty_panel := _panel(Color("#547c6b"))
			chat_messages_box.add_child(empty_panel)
			var empty_label := Label.new()
			empty_label.text = "هنوز پیامی در این گفت‌وگو نیست. اولین پیام را تو بفرست!"
			empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_label.add_theme_color_override("font_color", MUTED)
			empty_panel.add_child(empty_label)
		for message in visible_messages:
			var player: Dictionary = message.get("player", {})
			var player_id := str(message.get("user_id", ""))
			var is_own_message := player_id == CloudAccount.user_id
			var card := _panel(Color("#c5a35e") if is_own_message else Color("#31594d"))
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bubble_style := StyleBoxFlat.new()
			bubble_style.bg_color = Color("#245747") if is_own_message else Color("#173a33")
			bubble_style.border_color = Color("#b99755") if is_own_message else Color("#31594d")
			bubble_style.set_border_width_all(1)
			bubble_style.set_corner_radius_all(18)
			bubble_style.set_corner_radius(CORNER_BOTTOM_RIGHT, 5 if is_own_message else 18)
			bubble_style.set_corner_radius(CORNER_BOTTOM_LEFT, 18 if is_own_message else 5)
			bubble_style.shadow_color = Color(0, 0, 0, 0.24)
			bubble_style.shadow_size = 6
			bubble_style.shadow_offset = Vector2(0, 3)
			bubble_style.content_margin_left = 13
			bubble_style.content_margin_right = 13
			bubble_style.content_margin_top = 11
			bubble_style.content_margin_bottom = 11
			card.add_theme_stylebox_override("panel", bubble_style)
			chat_messages_box.add_child(card)
			var body := VBoxContainer.new()
			body.mouse_filter = Control.MOUSE_FILTER_PASS
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			body.add_theme_constant_override("separation", 9)
			card.add_child(body)
			if not requested_group_id.is_empty():
				_ensure_chat_long_press_timer()
				var long_press_message_id := int(message.get("id", 0))
				var long_press_text := str(message.get("body", message.get("content", message.get("message", message.get("text", "")))))
				var long_press_is_own := is_own_message
				card.gui_input.connect(_on_chat_message_gui_input.bind(long_press_message_id, player_id, long_press_is_own, long_press_text))

			# Keep the RTL avatar safely inset from the screen edge on narrow phones.
			var sender_margin := MarginContainer.new()
			sender_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Keep extra physical padding on the right edge for RTL layouts on narrow devices.
			sender_margin.add_theme_constant_override("margin_left", 10)
			sender_margin.add_theme_constant_override("margin_right", 20)
			body.add_child(sender_margin)
			var sender_row := HBoxContainer.new()
			sender_row.mouse_filter = Control.MOUSE_FILTER_PASS
			sender_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sender_row.add_theme_constant_override("separation", 8)
			sender_margin.add_child(sender_row)
			var avatar_button := Button.new()
			avatar_button.flat = true
			avatar_button.custom_minimum_size = Vector2(44, 44)
			avatar_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			avatar_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			avatar_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			avatar_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
			avatar_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
			avatar_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			var message_avatar := _build_avatar_widget(str(player.get("avatar_path", "")), str(player.get("equipped_frame_id", "frame_default")), 38, str(player.get("equipped_avatar_id", "")))
			message_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			avatar_button.add_child(message_avatar)
			avatar_button.pressed.connect(_open_chat_public_profile.bind(player_id))
			sender_row.add_child(avatar_button)
			var sender_info := VBoxContainer.new()
			sender_info.mouse_filter = Control.MOUSE_FILTER_PASS
			sender_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sender_row.add_child(sender_info)
			var name_label := _make_button(_player_name_with_badges(player), Color("#294c43"), GOLD)
			name_label.custom_minimum_size = Vector2(0, 30)
			name_label.add_theme_font_size_override("font_size", 13)
			if player_id == CloudAccount.user_id:
				name_label.disabled = true
			else:
				name_label.pressed.connect(_open_chat_public_profile.bind(player_id))
			sender_info.add_child(name_label)
			var created_at := str(message.get("created_at", ""))
			var time_label := Label.new()
			time_label.text = created_at.substr(11, 5) if created_at.length() >= 16 else ""
			time_label.mouse_filter = Control.MOUSE_FILTER_PASS
			time_label.add_theme_font_size_override("font_size", 10)
			time_label.add_theme_color_override("font_color", MUTED)
			sender_info.add_child(time_label)

			var sticker_value: Variant = message.get("sticker_id", null)
			var sticker_id := "" if sticker_value == null else str(sticker_value).strip_edges()
			if not sticker_id.is_empty():
				var sticker_panel := PanelContainer.new()
				sticker_panel.mouse_filter = Control.MOUSE_FILTER_PASS
				sticker_panel.custom_minimum_size = Vector2(0, 166)
				sticker_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				var sticker_style := StyleBoxFlat.new()
				sticker_style.bg_color = Color("#102f29")
				sticker_style.border_color = Color("#b99755", 0.72)
				sticker_style.set_border_width_all(1)
				sticker_style.set_corner_radius_all(18)
				sticker_style.content_margin_left = 8
				sticker_style.content_margin_right = 8
				sticker_style.content_margin_top = 8
				sticker_style.content_margin_bottom = 8
				sticker_panel.add_theme_stylebox_override("panel", sticker_style)
				var sticker_asset_path := "assets/stickers/%s.svg" % sticker_id.trim_prefix("sticker_")
				var sticker_key := ""
				if sticker_id.begins_with("sticker_premium_"):
					sticker_key = sticker_id.trim_prefix("sticker_premium_")
					sticker_asset_path = "assets/stickers/premium/%s.svg" % sticker_key
				var sticker_art := _create_sticker_art(sticker_key, _load_sticker_texture(sticker_asset_path), Vector2(148, 148))
				sticker_panel.add_child(sticker_art)
				body.add_child(sticker_panel)
			else:
				var message_text := ""
				for text_key in ["body", "content", "message", "text"]:
					var message_value = message.get(text_key, null)
					if message_value != null and not str(message_value).strip_edges().is_empty():
						message_text = str(message_value).strip_edges()
						break
				var message_label := RichTextLabel.new()
				message_label.mouse_filter = Control.MOUSE_FILTER_PASS
				message_label.bbcode_enabled = false
				message_label.fit_content = true
				message_label.scroll_active = false
				message_label.selection_enabled = false
				message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				message_label.layout_direction = Control.LAYOUT_DIRECTION_RTL
				message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				message_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
				message_label.custom_minimum_size = Vector2(0, 44)
				message_label.add_theme_font_size_override("normal_font_size", 16)
				message_label.add_theme_color_override("default_color", CREAM)
				message_label.text = message_text if not message_text.is_empty() else "پیام متنی خالی است"
				body.add_child(message_label)
				print("[Baladi][Chat] message_id=", message.get("id", 0), " body_chars=", message_text.length(), " keys=", message.keys())

			if not requested_group_id.is_empty():
				var group_request_value: Variant = message.get("group_duel_request", null)
				if group_request_value is Dictionary:
					var group_request: Dictionary = group_request_value
					var request_status := str(group_request.get("status", "pending"))
					var request_id := str(group_request.get("id", ""))
					var request_panel := _panel(Color("#c99b45") if request_status == "completed" else Color("#547c6b"))
					request_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					body.add_child(request_panel)
					var request_box := VBoxContainer.new()
					request_box.add_theme_constant_override("separation", 6)
					request_panel.add_child(request_box)
					var request_heading := Label.new()
					request_heading.text = "مسابقه دونفره · ۱۰ مرحله"
					request_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					request_heading.add_theme_font_size_override("font_size", 17)
					request_heading.add_theme_color_override("font_color", GOLD)
					request_box.add_child(request_heading)
					if request_status == "pending":
						var pending_label := Label.new()
						pending_label.text = "در انتظار پذیرش یکی از اعضای گروه" if str(group_request.get("requester_id", "")) == CloudAccount.user_id else "یکی از اعضای گروه این مسابقه را پیشنهاد داده است."
						pending_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						pending_label.add_theme_color_override("font_color", CREAM)
						request_box.add_child(pending_label)
						if str(group_request.get("requester_id", "")) != CloudAccount.user_id:
							var accept_button := _make_button("پذیرش و شروع مسابقه", Color("#287c68"), CREAM)
							accept_button.button_down.connect(func():
								group_chat_interaction_active = true
								if chat_poll_timer != null and is_instance_valid(chat_poll_timer):
									chat_poll_timer.stop()
							)
							accept_button.button_up.connect(func():
								group_chat_interaction_active = false
								if not group_duel_accepting and chat_poll_timer != null and is_instance_valid(chat_poll_timer) and current_page == "group_chat":
									chat_poll_timer.start()
							)
							accept_button.pressed.connect(_accept_group_duel_request.bind(request_id))
							request_box.add_child(accept_button)
					elif request_status == "accepted":
						var accepted_label := Label.new()
						accepted_label.text = "درخواست پذیرفته شد · مسابقه در جریان است"
						accepted_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						accepted_label.add_theme_color_override("font_color", TEAL)
						request_box.add_child(accepted_label)
						var participant_ids := [str(group_request.get("requester_id", "")), str(group_request.get("accepted_by", ""))]
						if CloudAccount.user_id in participant_ids:
							var enter_match := _make_button("ورود به مسابقه", Color("#287c68"), CREAM)
							enter_match.pressed.connect(_show_duel_game.bind(str(group_request.get("match_id", ""))))
							request_box.add_child(enter_match)
					elif request_status == "completed":
						var duel_result: Dictionary = group_request.get("result", {})
						var result_label := Label.new()
						if bool(duel_result.get("is_draw", false)):
							result_label.text = "نتیجه مسابقه: مساوی"
						else:
							result_label.text = "برنده مسابقه: %s" % str(duel_result.get("winner_name", "بازیکن"))
						result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						result_label.add_theme_font_size_override("font_size", 16)
						result_label.add_theme_color_override("font_color", GOLD)
						request_box.add_child(result_label)
						var players_result := Label.new()
						players_result.text = "%s  مقابل  %s" % [str(duel_result.get("player_one_name", "بازیکن")), str(duel_result.get("player_two_name", "بازیکن"))]
						players_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						players_result.add_theme_color_override("font_color", CREAM)
						request_box.add_child(players_result)
					else:
						var closed_label := Label.new()
						closed_label.text = "این درخواست دیگر فعال نیست."
						closed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						closed_label.add_theme_color_override("font_color", MUTED)
						request_box.add_child(closed_label)
				var actions := HBoxContainer.new()
				actions.mouse_filter = Control.MOUSE_FILTER_PASS
				actions.add_theme_constant_override("separation", 6)
				body.add_child(actions)
				if not is_own_message:
					var invite_button := _make_button("دعوت به بازی دونفره", Color("#287c68"), CREAM)
					invite_button.custom_minimum_size = Vector2(0, 34)
					invite_button.pressed.connect(_send_duel_invite_to.bind(player_id))
					actions.add_child(invite_button)
				var more := _make_button("عملیات پیام  ⋮", Color("#294c43"), GOLD)
				more.custom_minimum_size = Vector2(0, 34)
				var group_message_id := int(message.get("id", 0))
				var action_message_text := str(message.get("body", message.get("content", message.get("message", message.get("text", "")))))
				if action_message_text.is_empty():
					action_message_text = str(message.get("sticker_id", ""))
				more.pressed.connect(_show_group_message_menu.bind(group_message_id, player_id, is_own_message, action_message_text))
				actions.add_child(more)
				if active_group_role == "leader":
					var delete_button := _make_button("حذف پیام", Color("#713e3b"), CREAM)
					delete_button.custom_minimum_size = Vector2(0, 34)
					var delete_message_id := int(message.get("id", 0))
					delete_button.pressed.connect(_delete_group_chat_message.bind(requested_group_id, delete_message_id))
					actions.add_child(delete_button)
				if bool(message.get("is_pinned", false)):
					var pinned_label := Label.new()
					pinned_label.text = "سنجاق‌شده"
					pinned_label.add_theme_color_override("font_color", GOLD)
					actions.add_child(pinned_label)
				if active_group_role in ["veteran", "deputy", "leader"]:
					var pin_button := _make_button("برداشتن سنجاق" if bool(message.get("is_pinned", false)) else "سنجاق پیام", Color("#765a31"), CREAM)
					var pin_message_id := int(message.get("id", 0))
					var should_pin := not bool(message.get("is_pinned", false))
					pin_button.pressed.connect(_toggle_group_message_pin.bind(requested_group_id, pin_message_id, should_pin))
					actions.add_child(pin_button)
			elif not is_own_message:
				var report_button := _make_button("گزارش پیام", Color("#713e3b"), CREAM)
				report_button.custom_minimum_size = Vector2(0, 34)
				var report_message_id := int(message.get("id", 0))
				report_button.pressed.connect(_show_chat_report_menu.bind(report_message_id))
				body.add_child(report_button)
	if not result.get("ok", false) and still_same_chat and chat_status_label != null and is_instance_valid(chat_status_label):
		chat_status_label.text = str(result.get("error", "دریافت پیام‌ها انجام نشد."))
	if still_same_chat and should_keep_bottom:
		chat_scroll_to_bottom = true
		call_deferred("_scroll_chat_to_bottom")
	else:
		chat_scroll_to_bottom = false
	chat_poll_busy = false

func _scroll_chat_to_bottom() -> void:
	if chat_scroll_container == null or not is_instance_valid(chat_scroll_container):
		return
	await get_tree().process_frame
	var scroll_bar := chat_scroll_container.get_v_scroll_bar()
	scroll_bar.value = scroll_bar.max_value
	chat_scroll_to_bottom = false

func _ensure_chat_long_press_timer() -> void:
	if chat_long_press_timer != null and is_instance_valid(chat_long_press_timer):
		return
	chat_long_press_timer = Timer.new()
	chat_long_press_timer.one_shot = true
	chat_long_press_timer.wait_time = 0.55
	chat_long_press_timer.timeout.connect(_open_pending_chat_message_menu)
	add_child(chat_long_press_timer)

func _on_chat_message_gui_input(event: InputEvent, message_id: int, player_id: String, is_own_message: bool, message_text: String) -> void:
	if chat_long_press_timer == null or not is_instance_valid(chat_long_press_timer):
		return
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
	if pressed:
		pending_chat_message_id = message_id
		pending_chat_player_id = player_id
		pending_chat_is_own = is_own_message
		pending_chat_message_text = message_text
		chat_long_press_timer.start()
	elif released:
		chat_long_press_timer.stop()

func _open_pending_chat_message_menu() -> void:
	if current_page != "group_chat" or pending_chat_message_id <= 0 or pending_chat_player_id.is_empty():
		return
	_show_group_message_menu(pending_chat_message_id, pending_chat_player_id, pending_chat_is_own, pending_chat_message_text)

func _show_group_message_menu(message_id: int, player_id: String, is_own_message: bool = false, message_text: String = "") -> void:
	if message_id <= 0 or player_id.is_empty():
		return
	var popup := PopupMenu.new()
	if is_own_message:
		popup.add_item("کپی متن پیام", 3)
	else:
		popup.add_item("مشاهده پروفایل", 0)
		popup.add_item("دعوت به بازی دونفره", 1)
		popup.add_separator()
		popup.add_item("گزارش این پیام", 2)
	add_child(popup)
	popup.id_pressed.connect(_on_group_message_action.bind(message_id, player_id, popup, message_text))
	popup.popup_centered(Vector2i(300, 190))

func _on_group_message_action(action_id: int, message_id: int, player_id: String, popup: PopupMenu, message_text: String = "") -> void:
	if is_instance_valid(popup):
		popup.queue_free()
	match action_id:
		0:
			_show_public_profile(player_id)
		1:
			_send_duel_invite_to(player_id)
		2:
			_show_group_chat_report_menu(message_id)
		3:
			if not message_text.is_empty():
				DisplayServer.clipboard_set(message_text)
				_set_status("متن پیام کپی شد.", GOLD)
			else:
				_set_status("متن قابل کپی برای این پیام وجود ندارد.", RED)

func _show_group_chat_report_menu(message_id: int) -> void:
	if message_id <= 0:
		return
	var popup := PopupMenu.new()
	popup.add_item("تبلیغات و هرزنامه", 0)
	popup.add_item("توهین و آزار", 1)
	popup.add_item("محتوای نامناسب", 2)
	popup.add_item("تهدید یا کلاهبرداری", 3)
	popup.add_item("سایر موارد", 4)
	add_child(popup)
	popup.id_pressed.connect(_on_group_report_reason_selected.bind(message_id, active_group_chat_id, popup))
	popup.popup_centered(Vector2i(300, 250))

func _on_group_report_reason_selected(reason_index: int, message_id: int, group_id: String, popup: PopupMenu) -> void:
	if is_instance_valid(popup):
		popup.queue_free()
	var reasons := ["تبلیغات و هرزنامه", "توهین و آزار", "محتوای نامناسب", "تهدید یا کلاهبرداری", "سایر موارد"]
	if reason_index < 0 or reason_index >= reasons.size():
		return
	var result: Dictionary = await CloudAccount.report_group_chat_message(group_id, message_id, reasons[reason_index])
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ثبت گزارش پیام گروه انجام نشد.")), RED)
	else:
		_set_status("گزارش پیام گروه برای بررسی ثبت شد.", GREEN)


func _show_chat_report_menu(message_id: int) -> void:
	if message_id <= 0:
		return
	var popup := PopupMenu.new()
	popup.add_item("تبلیغات و هرزنامه", 0)
	popup.add_item("توهین و آزار", 1)
	popup.add_item("محتوای نامناسب", 2)
	popup.add_item("تهدید یا کلاهبرداری", 3)
	popup.add_item("سایر موارد", 4)
	add_child(popup)
	popup.id_pressed.connect(_on_chat_report_reason_selected.bind(message_id, popup))
	popup.popup_centered(Vector2i(300, 250))

func _on_chat_report_reason_selected(reason_index: int, message_id: int, popup: PopupMenu) -> void:
	if is_instance_valid(popup):
		popup.queue_free()
	await _submit_chat_report(reason_index, message_id)

func _submit_chat_report(reason_index: int, message_id: int) -> void:
	var reasons := ["تبلیغات و هرزنامه", "توهین و آزار", "محتوای نامناسب", "تهدید یا کلاهبرداری", "سایر موارد"]
	if reason_index < 0 or reason_index >= reasons.size():
		return
	var result: Dictionary = await CloudAccount.report_global_chat_message(message_id, reasons[reason_index])
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ثبت گزارش انجام نشد.")), RED)
	else:
		_set_status("گزارش پیام برای بررسی ثبت شد.", GREEN)

func _delete_group_chat_message(group_id: String, message_id: int) -> void:
	if group_id.is_empty() or message_id <= 0:
		return
	if active_group_role.strip_edges().to_lower() != "leader":
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = "حذف پیام فقط برای رهبر گروه فعال است. نقش فعلی: " + active_group_role
		return
	var confirm := ConfirmationDialog.new()
	confirm.title = "حذف پیام گروه"
	confirm.dialog_text = "این پیام برای همه اعضای گروه حذف شود؟"
	confirm.ok_button_text = "حذف پیام"
	confirm.cancel_button_text = "انصراف"
	add_child(confirm)
	confirm.confirmed.connect(_confirm_group_message_delete.bind(confirm, group_id, message_id))
	confirm.canceled.connect(func():
		if is_instance_valid(confirm):
			confirm.queue_free()
	)
	confirm.popup_centered(Vector2i(360, 180))

func _confirm_group_message_delete(confirm: ConfirmationDialog, group_id: String, message_id: int) -> void:
	if chat_status_label != null and is_instance_valid(chat_status_label):
		chat_status_label.text = "در حال حذف پیام..."
	var result: Dictionary = await CloudAccount.delete_group_chat_message(group_id, message_id)
	if not result.get("ok", false):
		var error_text := str(result.get("error", "حذف پیام انجام نشد."))
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = error_text
		_set_status(error_text, RED)
	else:
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = "پیام از گفت‌وگوی گروه حذف شد."
		_set_status("پیام از گفت‌وگوی گروه حذف شد.", GREEN)
		while chat_poll_busy:
			await get_tree().process_frame
		if current_page == "group_chat" and active_group_chat_id == group_id:
			await _refresh_global_chat()
	if is_instance_valid(confirm):
		confirm.queue_free()

func _toggle_group_message_pin(group_id: String, message_id: int, pinned: bool) -> void:
	var result: Dictionary = await CloudAccount.pin_group_chat_message(group_id, message_id, pinned)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "تغییر وضعیت پیام انجام نشد.")), RED)
		return
	await _refresh_global_chat()

func _send_global_chat_message() -> void:
	if chat_input == null or not is_instance_valid(chat_input):
		return
	var message := chat_input.text.strip_edges()
	if message.is_empty():
		return
	if current_page == "group_chat":
		await _send_group_chat_message(active_group_chat_id, message)
		return
	if current_page == "friend_chat":
		await _send_friend_chat_message()
		return
	var result: Dictionary = await CloudAccount.send_global_chat_message(message)
	if not result.get("ok", false):
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = str(result.get("error", "ارسال پیام انجام نشد."))
		return
	chat_input.clear()
	await _refresh_global_chat()

func _reveal_group_chat_composer() -> void:
	if chat_input == null or not is_instance_valid(chat_input):
		return
	# Android opens the soft keyboard after the focus signal. Wait for the
	# window/layout to settle, then bring the editor above the keyboard.
	await get_tree().process_frame
	await get_tree().create_timer(0.28).timeout
	await get_tree().process_frame
	if chat_input == null or not is_instance_valid(chat_input) or not chat_input.has_focus():
		return
	var node: Node = chat_input
	while node != null:
		if node is ScrollContainer:
			var scroll := node as ScrollContainer
			var bar := scroll.get_v_scroll_bar()
			if bar != null:
				var bottom := int(ceil(bar.max_value))
				scroll.scroll_vertical = bottom
				bar.value = bottom
			return
		node = node.get_parent()

func _send_group_chat_message(group_id: String, message: String) -> void:
	if group_id.is_empty() or message.is_empty():
		return
	if chat_status_label != null and is_instance_valid(chat_status_label):
		chat_status_label.text = "در حال ارسال پیام..."
	var result: Dictionary = await CloudAccount.send_group_chat_message(group_id, message)
	if not result.get("ok", false):
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = str(result.get("error", "ارسال پیام گروه انجام نشد."))
		return
	if chat_input != null and is_instance_valid(chat_input):
		chat_input.clear()
	if chat_status_label != null and is_instance_valid(chat_status_label):
		chat_status_label.text = "پیامت با موفقیت ارسال شد."
	chat_scroll_to_bottom = true
	await _refresh_global_chat()

func _load_sticker_texture(asset_path: String) -> Texture2D:
	var clean_path := asset_path.trim_prefix("res://")
	if clean_path.begins_with("assets/stickers/premium/"):
		var sticker_key := clean_path.get_file().get_basename()
		if premium_sticker_texture_cache.has(sticker_key):
			return premium_sticker_texture_cache[sticker_key]
		if premium_sticker_bundle.is_empty():
			var bundle_file := FileAccess.open("res://assets/stickers/premium_stickers.json", FileAccess.READ)
			if bundle_file == null:
				return null
			var parsed_bundle: Variant = JSON.parse_string(bundle_file.get_as_text())
			if typeof(parsed_bundle) != TYPE_DICTIONARY:
				return null
			premium_sticker_bundle = parsed_bundle
		var entry: Dictionary = premium_sticker_bundle.get(sticker_key, {})
		var svg_source := str(entry.get("svg", ""))
		if svg_source.is_empty():
			return null
		var sticker_image := Image.new()
		if sticker_image.load_svg_from_string(svg_source, 1.0) != OK:
			return null
		var sticker_texture := ImageTexture.create_from_image(sticker_image)
		premium_sticker_texture_cache[sticker_key] = sticker_texture
		return sticker_texture
	var resource_path := "res://" + clean_path
	if ResourceLoader.exists(resource_path):
		return load(resource_path)
	return null

func _create_sticker_art(sticker_key: String, fallback: Texture2D, minimum_size: Vector2) -> TextureRect:
	var sticker_script: Script = load("res://scripts/animated_sticker.gd")
	var art := sticker_script.new() as TextureRect
	art.custom_minimum_size = minimum_size
	art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.call("setup_sticker", sticker_key, fallback)
	return art

func _show_sticker_picker() -> void:
	if active_group_chat_id.is_empty():
		_show_global_sticker_picker()
		return
	if guest_mode:
		_set_status("برای ارسال استیکر باید وارد حساب کاربری شوی.", GOLD)
		return
	var popup := PopupPanel.new()
	popup.name = "GroupOwnedStickerPicker"
	popup.size = Vector2i(340, 460)
	var shell := VBoxContainer.new()
	shell.custom_minimum_size = Vector2(320, 430)
	shell.add_theme_constant_override("separation", 10)
	popup.add_child(shell)
	var title := Label.new()
	title.text = "استیکرهای خریداری‌شده من"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", GOLD)
	shell.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "برای ارسال، استیکر دلخواهت را انتخاب کن."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", MUTED)
	shell.add_child(subtitle)
	var premium_shop_button := _make_button("✦ فروشگاه استیکرهای ویژه", Color("#765a31"), GOLD)
	premium_shop_button.custom_minimum_size = Vector2(0, 40)
	premium_shop_button.pressed.connect(_show_global_sticker_picker)
	shell.add_child(premium_shop_button)
	var scroll := ScrollContainer.new()
	sticker_picker_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	shell.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	scroll.add_child(grid)
	var loading := Label.new()
	loading.text = "در حال دریافت استیکرها..."
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_theme_color_override("font_color", MUTED)
	shell.add_child(loading)
	var close := _make_button("بستن", PANEL_ALT, CREAM)
	close.pressed.connect(popup.hide)
	shell.add_child(close)
	add_child(popup)
	popup.popup_centered()
	var result: Dictionary = await CloudAccount.get_cosmetics_catalog()
	if not is_instance_valid(popup):
		return
	loading.queue_free()
	if not result.get("ok", false):
		var error_label := Label.new()
		error_label.text = str(result.get("error", "دریافت استیکرها ناموفق بود."))
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(error_label)
		return
	var owned: Dictionary = {}
	for entry in result.get("owned", []):
		owned[str(entry.get("cosmetic_id", ""))] = true
	var count := 0
	for item in result.get("catalog", []):
		if str(item.get("kind", "")) != "sticker":
			continue
		var sticker_id := str(item.get("id", ""))
		if not owned.has(sticker_id):
			continue
		count += 1
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(142, 158)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		# Let touch-drag events bubble to the ScrollContainer while keeping taps clickable.
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color("#183b34")
		tile_style.border_color = Color("#b99755")
		tile_style.set_border_width_all(1)
		tile_style.set_corner_radius_all(14)
		tile.add_theme_stylebox_override("normal", tile_style)
		var hover_style := tile_style.duplicate()
		hover_style.bg_color = Color("#245747")
		tile.add_theme_stylebox_override("hover", hover_style)
		var tile_body := VBoxContainer.new()
		tile_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile_body.add_theme_constant_override("separation", 4)
		tile.add_child(tile_body)
		var asset_path := str(item.get("asset_path", ""))
		var sticker_key := sticker_id.trim_prefix("sticker_premium_") if sticker_id.begins_with("sticker_premium_") else ""
		var art := _create_sticker_art(sticker_key, _load_sticker_texture(asset_path), Vector2(0, 112))
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile_body.add_child(art)
		var name_label := Label.new()
		name_label.text = str(item.get("display_name", "استیکر"))
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color", CREAM)
		tile_body.add_child(name_label)
		tile.pressed.connect(_on_group_sticker_selected.bind(sticker_id, popup))
		grid.add_child(tile)
	if count == 0:
		var empty := Label.new()
		empty.text = "هنوز استیکری خریداری نکرده‌ای."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", MUTED)
		grid.add_child(empty)

func _on_group_sticker_selected(sticker_id: String, popup: PopupPanel) -> void:
	if is_instance_valid(popup):
		popup.hide()
		popup.queue_free()
	if active_group_chat_id.is_empty() or sticker_id.is_empty():
		return
	var target_group := active_group_chat_id
	var result: Dictionary = await CloudAccount.send_group_chat_sticker(target_group, sticker_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال استیکر انجام نشد.")), RED)
		return
	_set_status("استیکر با موفقیت ارسال شد.", GREEN)
	chat_scroll_to_bottom = true
	await _refresh_global_chat()

func _show_global_sticker_picker() -> void:
	current_page = "sticker_picker"
	_clear_content()
	var heading := Label.new()
	heading.text = "گالری استیکرهای بلدی؟"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var coin_topup := _make_button("خرید سکه از بازار", Color("#765a31"), CREAM)
	coin_topup.custom_minimum_size = Vector2(0, 52)
	coin_topup.pressed.connect(func(): _show_coin_shop("sticker_picker"))
	content_box.add_child(coin_topup)
	if guest_mode:
		_set_status("برای خرید یا ارسال استیکر، وارد حساب کاربری شو.", GOLD)
	else:
		var result: Dictionary = await CloudAccount.get_cosmetics_catalog()
		if result.get("ok", false):
			var owned: Dictionary = {}
			for entry in result.get("owned", []):
				owned[str(entry.get("cosmetic_id", ""))] = true
			var premium_banner := _panel(Color("#c99b45"))
			var premium_banner_label := Label.new()
			premium_banner_label.text = "کالکشن ویژه  ·  ۵۰ استیکر جدید  ·  از ۱۰۰٬۰۰۰ تا ۷۰۰٬۰۰۰ سکه"
			premium_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			premium_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			premium_banner_label.add_theme_color_override("font_color", GOLD)
			premium_banner_label.add_theme_font_size_override("font_size", 14)
			premium_banner.add_child(premium_banner_label)
			content_box.add_child(premium_banner)
			var sticker_grid := GridContainer.new()
			sticker_grid.columns = 2
			sticker_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sticker_grid.add_theme_constant_override("h_separation", 9)
			sticker_grid.add_theme_constant_override("v_separation", 9)
			content_box.add_child(sticker_grid)
			for item in result.get("catalog", []):
				if str(item.get("kind", "")) != "sticker":
					continue
				var sticker_id := str(item.get("id", ""))
				var is_premium_sticker := sticker_id.begins_with("sticker_premium_")
				var card := _panel(Color("#d4a84e") if is_premium_sticker else GOLD)
				card.custom_minimum_size = Vector2(0, 244)
				sticker_grid.add_child(card)
				var card_body := VBoxContainer.new()
				card_body.add_theme_constant_override("separation", 8)
				card.add_child(card_body)
				var title := Label.new()
				title.text = str(item.get("display_name", "استیکر"))
				title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				title.add_theme_font_size_override("font_size", 14)
				title.add_theme_color_override("font_color", CREAM)
				card_body.add_child(title)
				if is_premium_sticker:
					var premium_tag := Label.new()
					premium_tag.text = "✦ استیکر ویژه"
					premium_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					premium_tag.add_theme_font_size_override("font_size", 11)
					premium_tag.add_theme_color_override("font_color", GOLD)
					card_body.add_child(premium_tag)
				var preview_panel := PanelContainer.new()
				preview_panel.custom_minimum_size = Vector2(0, 112)
				var preview_style := StyleBoxFlat.new()
				preview_style.bg_color = Color("#183b34")
				preview_style.set_corner_radius_all(14)
				preview_panel.add_theme_stylebox_override("panel", preview_style)
				card_body.add_child(preview_panel)
				var sticker_asset_path := str(item.get("asset_path", ""))
				var sticker_key := sticker_id.trim_prefix("sticker_premium_") if is_premium_sticker else ""
				var sticker_art := _create_sticker_art(sticker_key, _load_sticker_texture(sticker_asset_path), Vector2(0, 100))
				sticker_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				preview_panel.add_child(sticker_art)
				var price_label := Label.new()
				price_label.text = "خریداری شده" if owned.has(sticker_id) else "%s سکه" % _format_coin_price(item.get("price_coins", 0))
				price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				price_label.add_theme_color_override("font_color", GOLD)
				card_body.add_child(price_label)
				var sticker_price := int(item.get("price_coins", 0))
				var action_text := "ارسال استیکر" if owned.has(sticker_id) else "خرید · %s سکه" % _format_coin_price(sticker_price)
				var action := _make_button(action_text, Color("#765a31"), CREAM)
				action.pressed.connect(func():
					if owned.has(sticker_id):
						_send_global_chat_sticker(sticker_id)
					else:
						_purchase_sticker(sticker_id, sticker_price)
				)
				card_body.add_child(action)
		else:
			_set_status(str(result.get("error", "فروشگاه استیکر بارگذاری نشد.")), RED)
	var back_text := "بازگشت به گفت‌وگوی گروه" if not active_group_chat_id.is_empty() else "بازگشت به چت"
	var back := _make_button(back_text, PANEL_ALT, CREAM)
	back.pressed.connect(func():
		if not active_group_chat_id.is_empty():
			_show_group_chat(active_group_chat_id, active_group_chat_name)
		else:
			_show_global_chat()
	)
	content_box.add_child(back)

func _show_insufficient_coins_popup(return_page: String) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.04, 0.035, 0.82)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 220
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 20
	center.offset_right = -20
	overlay.add_child(center)
	var card := _panel(GOLD)
	card.custom_minimum_size = Vector2(300, 0)
	center.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	card.add_child(body)
	var title := Label.new()
	title.text = "سکه‌ات کافی نیست!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GOLD)
	body.add_child(title)
	var message := Label.new()
	message.text = "برای خرید این آیتم به سکه بیشتری نیاز داری. می‌توانی از فروشگاه، بسته سکه تهیه کنی."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_color", CREAM)
	body.add_child(message)
	var topup := _make_button("رفتن به صفحه خرید سکه", Color("#765a31"), CREAM)
	topup.pressed.connect(func():
		overlay.queue_free()
		_show_coin_shop(return_page)
	)
	body.add_child(topup)
	var close := _make_button("فعلاً نه", PANEL_ALT, CREAM)
	close.pressed.connect(overlay.queue_free)
	body.add_child(close)

func _is_insufficient_coins_error(message: String) -> bool:
	var normalized := message.to_lower()
	return normalized.contains("insufficient") or normalized.contains("not enough coins") or normalized.contains("سکه کافی") or normalized.contains("موجودی سکه")

func _purchase_sticker(sticker_id: String, price_coins: int) -> void:
	if coins < price_coins:
		_show_insufficient_coins_popup("sticker_picker")
		return
	var result: Dictionary = await CloudAccount.purchase_cosmetic(sticker_id)
	if not result.get("ok", false):
		var error_message := str(result.get("error", "خرید استیکر انجام نشد."))
		if _is_insufficient_coins_error(error_message):
			_show_insufficient_coins_popup("sticker_picker")
		else:
			_set_status(error_message, RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	_show_global_sticker_picker()

func _send_global_chat_sticker(sticker_id: String) -> void:
	var result: Dictionary
	if active_group_chat_id.is_empty():
		result = await CloudAccount.send_global_chat_sticker(sticker_id)
	else:
		result = await CloudAccount.send_group_chat_sticker(active_group_chat_id, sticker_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال استیکر انجام نشد.")), RED)
		return
	if active_group_chat_id.is_empty():
		_show_global_chat()
	else:
		_show_group_chat(active_group_chat_id, active_group_chat_name)

func _show_groups() -> void:
	current_page = "groups"
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	active_group_chat_id = ""
	active_group_chat_name = ""
	active_group_role = ""
	_clear_content()
	_add_section_art("assets/backgrounds/chapter-caravanserai.svg", 92)
	_add_page_heading("باشگاه گروه‌ها", "گروه بساز، عضو شو و با هم پیشرفت کن")
	if guest_mode:
		var note := Label.new()
		note.text = "برای ساخت گروه یا عضویت در گروه‌ها، وارد حساب کاربری شو."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_color_override("font_color", MUTED)
		content_box.add_child(note)
	else:
		var mine: Dictionary = await CloudAccount.get_my_group()
		if mine.get("ok", false) and mine.get("group", null) != null:
			_render_my_group(mine.get("group", {}), mine.get("members", []))
		else:
			_render_group_discovery()
	var back := _make_button("بازگشت به نقشه", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_groups_back_home", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _render_group_discovery() -> void:
	var create_panel := _panel(GOLD)
	content_box.add_child(create_panel)
	var create_box := VBoxContainer.new()
	create_box.add_theme_constant_override("separation", 7)
	create_panel.add_child(create_box)
	var create_title := Label.new()
	create_title.text = "ساخت گروه جدید"
	create_title.add_theme_font_size_override("font_size", 18)
	create_title.add_theme_color_override("font_color", GOLD)
	create_box.add_child(create_title)
	group_name_input = LineEdit.new()
	group_name_input.placeholder_text = "نام گروه، ۳ تا ۲۸ نویسه"
	group_name_input.custom_minimum_size.y = 46
	_style_input(group_name_input)
	create_box.add_child(group_name_input)
	group_description_input = TextEdit.new()
	group_description_input.placeholder_text = "معرفی باشگاه، قوانین، هدف‌ها و شرایط عضویت (حداکثر ۵۰۰ نویسه)"
	group_description_input.custom_minimum_size = Vector2(0, 96)
	group_description_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_description_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_style_group_description_editor(group_description_input)
	create_box.add_child(group_description_input)
	var create_button := _make_button("ساخت گروه · رایگان", Color("#287c68"), CREAM)
	_set_icons8_home_button_icon(create_button, "icons8_group_create", "https://img.icons8.com/3d-fluency/96/add-user-group-man-man.png")
	create_button.pressed.connect(_create_group_from_form)
	create_box.add_child(create_button)
	_render_group_directory(false, "")

func _render_group_directory(is_member: bool, current_group_id: String) -> void:
	var directory_title := Label.new()
	directory_title.text = "جست‌وجو و مشاهدهٔ گروه‌های دیگر"
	directory_title.add_theme_font_size_override("font_size", 19)
	directory_title.add_theme_color_override("font_color", GOLD)
	content_box.add_child(directory_title)
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 6)
	content_box.add_child(search_row)
	var search_input := LineEdit.new()
	search_input.placeholder_text = "نام گروه یا کد آن مثل #A1B2C3D4"
	search_input.custom_minimum_size.y = 46
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_input(search_input)
	search_row.add_child(search_input)
	var search_button := _make_button("جست‌وجو", Color("#294c43"), GOLD)
	_set_icons8_home_button_icon(search_button, "icons8_group_search", "https://img.icons8.com/3d-fluency/96/search.png")
	search_button.custom_minimum_size = Vector2(108, 46)
	search_row.add_child(search_button)
	var results_box := VBoxContainer.new()
	results_box.add_theme_constant_override("separation", 8)
	content_box.add_child(results_box)
	search_button.pressed.connect(func(): _load_group_directory(search_input.text.strip_edges(), results_box, is_member, current_group_id))
	search_input.text_submitted.connect(func(value: String): _load_group_directory(value.strip_edges(), results_box, is_member, current_group_id))
	_load_group_directory("", results_box, is_member, current_group_id)

func _load_group_directory(search_text: String, results_box: VBoxContainer, is_member: bool, current_group_id: String) -> void:
	if not is_instance_valid(results_box):
		return
	for child in results_box.get_children():
		child.queue_free()
	var result: Dictionary = await CloudAccount.fetch_groups(search_text)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "فهرست گروه‌ها بارگذاری نشد.")), RED)
		return
	var found := 0
	var groups: Array = result.get("groups", [])
	var promoted_count := 0
	for candidate in groups:
		if str(candidate.get("id", "")) != current_group_id and bool(candidate.get("is_promoted", false)):
			promoted_count += 1
	var promoted_heading_added := false
	var regular_heading_added := false
	for group in groups:
		var group_id := str(group.get("id", ""))
		if group_id == current_group_id:
			continue
		var is_promoted := bool(group.get("is_promoted", false))
		if is_promoted and not promoted_heading_added:
			var suggested_heading := Label.new()
			suggested_heading.text = "گروه‌های پیشنهادی · تبلیغ فعال با سکه"
			suggested_heading.add_theme_font_size_override("font_size", 19)
			suggested_heading.add_theme_color_override("font_color", GOLD)
			results_box.add_child(suggested_heading)
			promoted_heading_added = true
		elif not is_promoted and not regular_heading_added and promoted_count > 0:
			var regular_heading := Label.new()
			regular_heading.text = "سایر گروه‌ها"
			regular_heading.add_theme_font_size_override("font_size", 18)
			regular_heading.add_theme_color_override("font_color", MUTED)
			results_box.add_child(regular_heading)
			regular_heading_added = true
		found += 1
		var promotion_color := str(group.get("promotion_color", "#1F8A70"))
		var card := _panel(Color(promotion_color) if is_promoted else TEAL)
		if is_promoted:
			var card_style := StyleBoxFlat.new()
			card_style.bg_color = Color(promotion_color).darkened(0.52)
			card_style.border_color = Color(promotion_color)
			card_style.set_border_width_all(2)
			card_style.set_corner_radius_all(14)
			card_style.set_content_margin_all(10)
			card.add_theme_stylebox_override("panel", card_style)
		results_box.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 5)
		card.add_child(body)
		if is_promoted:
			var promoted := _make_button("تبلیغ ویژه · گروه پیشنهادی", Color(promotion_color), CREAM)
			_set_icons8_home_button_icon(promoted, "icons8_group_promoted_badge", "https://img.icons8.com/fluency/96/advertising.png")
			promoted.disabled = true
			body.add_child(promoted)
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 9)
		body.add_child(title_row)
		title_row.add_child(_make_group_flag_badge(int(group.get("flag_id", 1)), 52))
		var title := Label.new()
		var promotion_title := str(group.get("promotion_title", "")).strip_edges()
		title.text = promotion_title if is_promoted and not promotion_title.is_empty() else _safe_player_name(group.get("name", null), "گروه")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 18 if is_promoted else 17)
		title.add_theme_color_override("font_color", CREAM)
		title_row.add_child(title)
		if is_promoted:
			var ad_description := str(group.get("promotion_description", "")).strip_edges()
			if not ad_description.is_empty():
				var ad_copy := Label.new()
				ad_copy.text = ad_description
				ad_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ad_copy.add_theme_color_override("font_color", CREAM)
				body.add_child(ad_copy)
		var group_tag := str(group.get("tag", "#--------"))
		var tag := _make_button("کد اختصاصی: " + group_tag, Color("#385b75"), GOLD)
		_set_icons8_home_button_icon(tag, "icons8_group_directory_copy_tag", "https://img.icons8.com/3d-fluency/96/copy.png")
		tag.pressed.connect(func():
			DisplayServer.clipboard_set(group_tag)
			_set_status("کد گروه کپی شد: " + group_tag, GOLD)
		)
		body.add_child(tag)
		var info := Label.new()
		info.text = "رهبر: %s%s%s  ·  اعضا: %d / %d  ·  سطح %d" % [_safe_player_name(group.get("leader_name", null)), ("  ⭐" if bool(group.get("leader_has_gold_star", false)) else ""), ("  ✓" if bool(group.get("leader_is_verified", false)) else ""), int(group.get("member_count", 0)), int(group.get("capacity", 20)), int(group.get("group_level", 1))]
		if is_promoted:
			info.text += "\nپیشنهاد ویژه تا: " + _format_group_ad_expiry(str(group.get("promotion_ends_at", "")))
		info.add_theme_color_override("font_color", MUTED)
		body.add_child(info)
		var preview := _make_button("مشاهده مشخصات و اعضای باشگاه", Color("#294c43"), GOLD)
		_set_icons8_home_button_icon(preview, "icons8_group_directory_details", "https://img.icons8.com/fluency/96/info.png")
		preview.pressed.connect(func(): _show_group_preview(group_id, is_member))
		body.add_child(preview)
		if is_member:
			var note := Label.new()
			note.text = "برای عضویت در این گروه، ابتدا باید از گروه فعلی خارج شوی."
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.add_theme_color_override("font_color", MUTED)
			body.add_child(note)
	if found == 0:
		var empty := Label.new()
		empty.text = "گروهی با این نام یا کد پیدا نشد."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", MUTED)
		results_box.add_child(empty)

func _show_group_preview(group_id: String, already_member: bool) -> void:
	current_page = "group_preview"
	_clear_content()
	_add_page_heading("معرفی باشگاه", "پیش از عضویت، توضیحات و اعضای گروه را بررسی کن")
	var result: Dictionary = await CloudAccount.get_group_details(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "مشخصات باشگاه بارگذاری نشد.")), RED)
		return
	var group: Dictionary = result.get("group", {})
	var members: Array = result.get("members", [])
	var panel := _panel(GOLD)
	content_box.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	panel.add_child(body)
	var flag_header := HBoxContainer.new()
	flag_header.alignment = BoxContainer.ALIGNMENT_CENTER
	flag_header.add_theme_constant_override("separation", 10)
	body.add_child(flag_header)
	flag_header.add_child(_make_group_flag_badge(int(group.get("flag_id", 1)), 64))
	var name := Label.new()
	name.text = str(group.get("name", "باشگاه"))
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", 23)
	name.add_theme_color_override("font_color", GOLD)
	flag_header.add_child(name)
	var tag := Label.new()
	tag.text = "کد اختصاصی  %s" % str(group.get("tag", "#--------"))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", TEAL)
	body.add_child(tag)
	var description_heading := _make_button("معرفی و توضیحات باشگاه", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(description_heading, "icons8_group_description_heading", "https://img.icons8.com/fluency/96/info.png")
	description_heading.disabled = true
	body.add_child(description_heading)
	var description := Label.new()
	description.text = str(group.get("description", "")).strip_edges()
	if description.text.is_empty():
		description.text = "مدیر این باشگاه هنوز توضیحی ثبت نکرده است."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", CREAM)
	body.add_child(description)
	var meta := Label.new()
	meta.text = "سطح %d از ۳  ·  اعضا %d از %d نفر" % [int(group.get("group_level", 1)), members.size(), int(group.get("capacity", 20))]
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_color_override("font_color", MUTED)
	body.add_child(meta)
	var members_heading := Label.new()
	members_heading.text = "اعضای باشگاه (%d)" % members.size()
	members_heading.add_theme_font_size_override("font_size", 19)
	members_heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(members_heading)
	var leader_id := str(group.get("leader_id", ""))
	for member in members:
		var player: Dictionary = member.get("player", {})
		var member_id := str(member.get("user_id", ""))
		var member_role := str(member.get("role", "member"))
		var member_panel := _panel(TEAL if member_id == leader_id else PANEL_ALT)
		content_box.add_child(member_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		member_panel.add_child(row)
		var avatar_button := Button.new()
		avatar_button.flat = true
		avatar_button.custom_minimum_size = Vector2(48, 48)
		var avatar := _build_avatar_widget(str(player.get("avatar_path", "")), str(player.get("equipped_frame_id", "frame_default")), 46, str(player.get("equipped_avatar_id", "")))
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_button.add_child(avatar)
		avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_child(avatar_button)
		var member_name := _make_button("%s  ·  %s" % [_player_name_with_badges(player), _group_role_label(member_role)], Color("#294c43"), CREAM)
		member_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		member_name.custom_minimum_size.y = 48
		row.add_child(member_name)
		var open_profile := func():
			public_profile_return_page = "group_preview"
			_show_public_profile(member_id)
		avatar_button.pressed.connect(open_profile)
		member_name.pressed.connect(open_profile)
	if already_member:
		var blocked_join := _make_button("عضویت غیرفعال · عضو یک گروه هستی", Color("#4b4030"), MUTED)
		_set_icons8_home_button_icon(blocked_join, "icons8_group_join_blocked", "https://img.icons8.com/fluency/96/lock.png")
		blocked_join.disabled = true
		content_box.add_child(blocked_join)
		var member_note := Label.new()
		member_note.text = "تو خودت عضو یک گروهی هستی. برای عضویت در این گروه، ابتدا باید از گروه فعلی خارج شوی."
		member_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		member_note.add_theme_color_override("font_color", RED)
		content_box.add_child(member_note)
	elif members.size() < int(group.get("capacity", 20)):
		var join := _make_button("عضویت در این باشگاه", Color("#287c68"), CREAM)
		_set_icons8_home_button_icon(join, "icons8_group_preview_join", "https://img.icons8.com/3d-fluency/96/add-user-male.png")
		join.pressed.connect(func(): _join_group_now(group_id))
		content_box.add_child(join)
	else:
		var full := Label.new()
		full.text = "ظرفیت این باشگاه تکمیل است."
		full.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		full.add_theme_color_override("font_color", RED)
		content_box.add_child(full)
	var back := _make_button("بازگشت به فهرست باشگاه‌ها", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_group_preview_back", "https://img.icons8.com/3d-fluency/96/home.png")
	back.pressed.connect(_show_groups)
	content_box.add_child(back)

func _create_group_from_form() -> void:
	if group_name_input == null or not is_instance_valid(group_name_input):
		return
	var description_text := group_description_input.text.strip_edges() if group_description_input != null else ""
	if description_text.length() > 500:
		_set_status("توضیحات باشگاه حداکثر ۵۰۰ نویسه است.", RED)
		return
	var result: Dictionary = await CloudAccount.create_group(group_name_input.text.strip_edges(), description_text)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ساخت گروه انجام نشد.")), RED)
		return
	_show_groups()

func _format_group_ad_expiry(value: String) -> String:
	if value.is_empty():
		return "نامشخص"
	var parsed := Time.get_datetime_dict_from_datetime_string(value, false)
	if parsed.is_empty():
		return value
	return "%02d:%02d  ·  %04d/%02d/%02d" % [parsed.hour, parsed.minute, parsed.year, parsed.month, parsed.day]

func _show_group_ad_shop(group_id: String, group_name: String) -> void:
	current_page = "group_ad_shop"
	_clear_content()
	_add_page_heading("تبلیغ باشگاه", "ظاهر و پیام تبلیغ را پیش از خرید شخصی‌سازی کن")

	var balance := Label.new()
	balance.text = "موجودی فعلی: %s سکه" % _format_coin_price(coins)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.add_theme_color_override("font_color", GOLD)
	balance.add_theme_font_size_override("font_size", 17)
	content_box.add_child(balance)

	var info := Label.new()
	info.text = "نام و توضیحات تبلیغ فقط در آگهی نمایش داده می‌شوند و نام اصلی باشگاه را تغییر نمی‌دهند."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", MUTED)
	content_box.add_child(info)

	var title_heading := _make_button("نام نمایشی تبلیغ", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(title_heading, "icons8_group_ad_title", "https://img.icons8.com/fluency/96/edit.png")
	title_heading.disabled = true
	content_box.add_child(title_heading)
	var ad_title_input := LineEdit.new()
	ad_title_input.text = group_name.substr(0, 32)
	ad_title_input.max_length = 32
	ad_title_input.placeholder_text = "مثلاً: باشگاه حرفه‌ای واژه‌بازها"
	ad_title_input.custom_minimum_size.y = 46
	content_box.add_child(ad_title_input)

	var description_heading := _make_button("توضیحات تبلیغ · حداکثر ۲۲۰ نویسه", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(description_heading, "icons8_group_ad_description", "https://img.icons8.com/fluency/96/feedback.png")
	description_heading.disabled = true
	content_box.add_child(description_heading)
	var ad_description_input := TextEdit.new()
	ad_description_input.placeholder_text = "در چند جمله کوتاه، باشگاه و دلیل عضویت در آن را معرفی کن..."
	ad_description_input.custom_minimum_size = Vector2(0, 104)
	ad_description_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	content_box.add_child(ad_description_input)
	var description_counter := Label.new()
	description_counter.text = "۰ / ۲۲۰ نویسه"
	description_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	description_counter.add_theme_color_override("font_color", MUTED)
	content_box.add_child(description_counter)

	var color_heading := _make_button("رنگ نمایش تبلیغ", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(color_heading, "icons8_group_ad_color", "https://img.icons8.com/fluency/96/color-palette.png")
	color_heading.disabled = true
	content_box.add_child(color_heading)
	var color_option := OptionButton.new()
	color_option.custom_minimum_size.y = 44
	var palettes := [
		{"name": "زمردی", "hex": "#1F8A70"},
		{"name": "آبی اقیانوسی", "hex": "#2673C9"},
		{"name": "بنفش", "hex": "#7956B8"},
		{"name": "زرشکی", "hex": "#B83D52"},
		{"name": "کهربایی", "hex": "#B7791F"},
		{"name": "دودی", "hex": "#455A64"},
		{"name": "صورتی", "hex": "#C04E78"}
	]
	for palette in palettes:
		color_option.add_item(str(palette.name))
		color_option.set_item_metadata(color_option.item_count - 1, str(palette.hex))
	color_option.select(0)
	content_box.add_child(color_option)

	var preview_heading := _make_button("پیش‌نمایش زنده تبلیغ", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(preview_heading, "icons8_group_ad_preview", "https://img.icons8.com/fluency/96/preview.png")
	preview_heading.disabled = true
	content_box.add_child(preview_heading)
	var preview_panel := PanelContainer.new()
	content_box.add_child(preview_panel)
	var preview_body := VBoxContainer.new()
	preview_body.add_theme_constant_override("separation", 7)
	preview_panel.add_child(preview_body)
	var preview_title := Label.new()
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 19)
	preview_title.add_theme_color_override("font_color", CREAM)
	preview_body.add_child(preview_title)
	var preview_description := Label.new()
	preview_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_description.add_theme_color_override("font_color", CREAM)
	preview_body.add_child(preview_description)

	ad_title_input.text_changed.connect(func(_value: String):
		_update_group_ad_preview(ad_title_input, ad_description_input, color_option, preview_panel, preview_title, preview_description, description_counter)
	)
	ad_description_input.text_changed.connect(func():
		_update_group_ad_preview(ad_title_input, ad_description_input, color_option, preview_panel, preview_title, preview_description, description_counter)
	)
	color_option.item_selected.connect(func(_index: int):
		_update_group_ad_preview(ad_title_input, ad_description_input, color_option, preview_panel, preview_title, preview_description, description_counter)
	)
	_update_group_ad_preview(ad_title_input, ad_description_input, color_option, preview_panel, preview_title, preview_description, description_counter)

	var prices := [
		[12, 10000], [24, 19000], [36, 28000], [48, 36000], [60, 42000],
		[72, 47000], [100, 50000], [200, 105000], [300, 200000], [400, 295000]
	]
	var offers_heading := _make_button("مدت و هزینه انتشار", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(offers_heading, "icons8_group_ad_duration", "https://img.icons8.com/fluency/96/clock.png")
	offers_heading.disabled = true
	content_box.add_child(offers_heading)
	for offer in prices:
		var hours := int(offer[0])
		var price := int(offer[1])
		var offer_button := _make_button("%d ساعت  ·  %s سکه" % [hours, _format_coin_price(price)], Color("#294c43") if coins >= price else PANEL_ALT, CREAM)
		_set_icons8_home_button_icon(offer_button, "icons8_group_ad_offer_%d" % hours, "https://img.icons8.com/fluency/96/megaphone.png")
		offer_button.disabled = coins < price
		offer_button.custom_minimum_size.y = 48
		offer_button.pressed.connect(func():
			var selected_color := str(color_option.get_item_metadata(color_option.selected))
			_confirm_group_ad_purchase(group_id, group_name, hours, price, ad_title_input.text.strip_edges(), ad_description_input.text.strip_edges(), selected_color)
		)
		content_box.add_child(offer_button)

	var back := _make_button("بازگشت به گروه", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_group_ad_back", "https://img.icons8.com/3d-fluency/96/group.png")
	back.pressed.connect(func(): _show_groups())
	content_box.add_child(back)


func _update_group_ad_preview(title_input: LineEdit, description_input: TextEdit, color_option: OptionButton, preview_panel: PanelContainer, preview_title: Label, preview_description: Label, counter: Label) -> void:
	if not is_instance_valid(title_input) or not is_instance_valid(description_input) or not is_instance_valid(color_option):
		return
	if description_input.text.length() > 220:
		description_input.text = description_input.text.substr(0, 220)
	var title_text := title_input.text.strip_edges()
	var description_text := description_input.text.strip_edges()
	preview_title.text = title_text if not title_text.is_empty() else "نام تبلیغ شما"
	preview_description.text = description_text if not description_text.is_empty() else "توضیحات تبلیغ شما اینجا نمایش داده می‌شود."
	counter.text = "%d / ۲۲۰ نویسه" % description_input.text.length()
	var selected_color := str(color_option.get_item_metadata(color_option.selected))
	if selected_color.is_empty():
		selected_color = "#1F8A70"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(selected_color).darkened(0.38)
	style.border_color = Color(selected_color)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(12)
	preview_panel.add_theme_stylebox_override("panel", style)


func _confirm_group_ad_purchase(group_id: String, group_name: String, hours: int, price: int, ad_title: String, ad_description: String, ad_color: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "تأیید خرید تبلیغ باشگاه"
	dialog.dialog_text = "تبلیغ «%s» برای گروه «%s» به مدت %d ساعت منتشر می‌شود. %s سکه کسر خواهد شد." % [ad_title, group_name, hours, _format_coin_price(price)]
	dialog.ok_button_text = "خرید و ثبت تبلیغ"
	dialog.cancel_button_text = "انصراف"
	dialog.confirmed.connect(func(): _purchase_group_ad(group_id, hours, ad_title, ad_description, ad_color))
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func _purchase_group_ad(group_id: String, hours: int, ad_title: String, ad_description: String, ad_color: String) -> void:
	if group_ad_purchase_busy:
		return
	group_ad_purchase_busy = true
	var result: Dictionary = await CloudAccount.purchase_group_ad(group_id, hours, ad_title, ad_description, ad_color)
	group_ad_purchase_busy = false
	if not result.get("ok", false):
		_set_status(str(result.get("error", "خرید تبلیغ باشگاه انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	var ad: Dictionary = result.get("ad", {})
	_set_status("تبلیغ باشگاه ثبت شد و %s سکه کسر شد. پایان تبلیغ: %s" % [_format_coin_price(int(result.get("coins_spent", 0))), _format_group_ad_expiry(str(ad.get("ends_at", "")))], GREEN)
	_show_groups()

func _join_group_now(group_id: String) -> void:
	var current_membership: Dictionary = await CloudAccount.get_my_group()
	if current_membership.get("ok", false) and current_membership.get("group", null) != null:
		_set_status("تو خودت عضو یک گروهی هستی. برای عضویت در گروه جدید، ابتدا باید از گروه فعلی خارج شوی.", RED)
		return
	var result: Dictionary = await CloudAccount.join_group(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "عضویت انجام نشد.")), RED)
		return
	_show_groups()

func _render_my_group(group: Dictionary, members: Array) -> void:
	var group_id := str(group.get("id", ""))
	var safe_group_name := _safe_player_name(group.get("name", null), "گروه من")
	var role := str(group.get("my_role", "member"))
	active_group_role = role
	var card := _panel(GOLD)
	content_box.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	card.add_child(body)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 9)
	body.add_child(title_row)
	title_row.add_child(_make_group_flag_badge(int(group.get("flag_id", 1)), 52))
	var title := _make_button(safe_group_name + " · اطلاعات گروه", Color("#294c43"), GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.custom_minimum_size.y = 48
	title.pressed.connect(func(): _show_group_chat_info(group_id))
	title_row.add_child(title)
	var capacity := int(group.get("capacity", 20))
	var count := members.size()
	var summary := Label.new()
	summary.text = "مقام تو: %s  ·  اعضا: %d / %d" % [_group_role_label(role), count, capacity]
	summary.add_theme_color_override("font_color", CREAM)
	body.add_child(summary)
	var group_tag := str(group.get("tag", ""))
	if not group_tag.is_empty():
		var tag_button := _make_button("کد اختصاصی گروه: " + group_tag, Color("#385b75"), CREAM)
		_set_icons8_home_button_icon(tag_button, "icons8_group_tag_copy_fluency", "https://img.icons8.com/fluency/96/copy.png")
		tag_button.pressed.connect(func():
			DisplayServer.clipboard_set(group_tag)
			_set_status("کد گروه کپی شد: " + group_tag, GOLD)
		)
		body.add_child(tag_button)
	var group_level := int(group.get("group_level", 1))
	var upgrade_progress := int(group.get("upgrade_progress", 0))
	var target_cost := 40000 if group_level == 1 else 200000
	var reward_per_day := 120 if group_level == 2 else (500 if group_level == 3 else 0)
	var level_panel := _panel(Color("#8d7548"))
	content_box.add_child(level_panel)
	var level_box := VBoxContainer.new()
	level_box.add_theme_constant_override("separation", 7)
	level_panel.add_child(level_box)
	var level_title := Label.new()
	level_title.text = "سطح باشگاه: %d از ۳" % group_level
	level_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_title.add_theme_font_size_override("font_size", 20)
	level_title.add_theme_color_override("font_color", GOLD)
	level_box.add_child(level_title)
	var benefit := Label.new()
	benefit.text = "پاداش روزانه هر عضو: %s سکه" % ("بدون پاداش" if reward_per_day == 0 else _format_coin_price(reward_per_day))
	benefit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	benefit.add_theme_color_override("font_color", CREAM)
	level_box.add_child(benefit)
	if group_level < 3:
		var progress_label := Label.new()
		progress_label.text = "پیشرفت ارتقا: %s از %s سکه" % [_format_coin_price(upgrade_progress), _format_coin_price(target_cost)]
		progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		progress_label.add_theme_color_override("font_color", MUTED)
		level_box.add_child(progress_label)
		var progress := ProgressBar.new()
		progress.min_value = 0
		progress.max_value = target_cost
		progress.value = upgrade_progress
		progress.show_percentage = false
		progress.custom_minimum_size.y = 16
		level_box.add_child(progress)
		var contribution_row := HBoxContainer.new()
		contribution_row.add_theme_constant_override("separation", 6)
		level_box.add_child(contribution_row)
		var amount_input := LineEdit.new()
		amount_input.placeholder_text = "مقدار مشارکت به سکه"
		amount_input.custom_minimum_size.y = 44
		amount_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_input(amount_input)
		contribution_row.add_child(amount_input)
		var contribute := _make_button("مشارکت", Color("#765a31"), CREAM)
		_set_icons8_home_button_icon(contribute, "icons8_group_contribute_coins", "https://img.icons8.com/3d-fluency/96/coins.png")
		contribute.add_theme_constant_override("icon_max_width", 26)
		contribute.custom_minimum_size = Vector2(95, 44)
		contribute.pressed.connect(func(): _contribute_to_group(group_id, amount_input.text))
		contribution_row.add_child(contribute)
	else:
		var max_level := Label.new()
		max_level.text = "باشگاه به بالاترین سطح رسیده است."
		max_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		max_level.add_theme_color_override("font_color", GOLD)
		level_box.add_child(max_level)
	if group_level >= 2:
		var already_claimed := bool(group.get("daily_reward_claimed", false))
		var claim_label := "پاداش امروز دریافت شد" if already_claimed else "برداشت پاداش امروز · %s سکه" % _format_coin_price(reward_per_day)
		var claim_reward := _make_button(claim_label, Color("#287c68"), CREAM)
		_set_icons8_home_button_icon(claim_reward, "icons8_group_daily_reward", "https://img.icons8.com/3d-fluency/96/gift.png")
		claim_reward.disabled = already_claimed
		claim_reward.pressed.connect(func(): _claim_group_daily_reward(group_id))
		level_box.add_child(claim_reward)
	else:
		var locked_reward := Label.new()
		locked_reward.text = "با ارتقا به سطح ۲، هر عضو روزانه ۱۲۰ سکه قابل برداشت می‌گیرد."
		locked_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		locked_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		locked_reward.add_theme_color_override("font_color", MUTED)
		level_box.add_child(locked_reward)

	var chat := _make_button("ورود به گفت‌وگوی گروه", Color("#287c68"), CREAM)
	_set_icons8_home_button_icon(chat, "icons8_group_chat", "https://img.icons8.com/3d-fluency/96/chat.png")
	chat.pressed.connect(func(): _show_group_chat(group_id, safe_group_name))
	body.add_child(chat)
	if role in ["leader", "deputy"]:
		var promote := _make_button("تبلیغ باشگاه و جذب عضو", Color("#765a31"), GOLD)
		_set_icons8_home_button_icon(promote, "icons8_group_advertising_megaphone", "https://img.icons8.com/3d-fluency/96/megaphone.png")
		promote.pressed.connect(func(): _show_group_ad_shop(group_id, safe_group_name))
		body.add_child(promote)
	if role == "leader":
		var delete_group := _make_button("حذف کامل گروه", Color("#713e3b"), CREAM)
		_set_icons8_home_button_icon(delete_group, "icons8_group_delete_fluency", "https://img.icons8.com/fluency/96/delete.png")
		delete_group.pressed.connect(func(): _confirm_group_delete(group_id, safe_group_name))
		body.add_child(delete_group)
		var upgrade := _make_button("افزایش ظرفیت به %d نفر · ۵۰٬۰۰۰ سکه" % (capacity + 5), Color("#765a31"), CREAM)
		_set_icons8_home_button_icon(upgrade, "icons8_group_capacity_upgrade", "https://img.icons8.com/3d-fluency/96/conference.png")
		upgrade.disabled = coins < 50000
		upgrade.pressed.connect(func(): _upgrade_my_group(group_id, capacity + 5))
		body.add_child(upgrade)
	if role != "leader":
		var leave := _make_button("ترک گروه", Color("#713e3b"), CREAM)
		_set_icons8_home_button_icon(leave, "icons8_group_leave", "https://img.icons8.com/3d-fluency/96/exit.png")
		leave.pressed.connect(func(): _confirm_group_leave(group_id, safe_group_name))
		body.add_child(leave)

	var members_title := Label.new()
	members_title.text = "اعضای گروه"
	members_title.add_theme_font_size_override("font_size", 18)
	members_title.add_theme_color_override("font_color", GOLD)
	content_box.add_child(members_title)
	for member in members:
		var player: Dictionary = member.get("player", {})
		var member_id := str(member.get("user_id", ""))
		var member_role := str(member.get("role", "member"))
		var row := _panel(TEAL if member_role == "leader" else PANEL_ALT)
		content_box.add_child(row)
		var row_box := VBoxContainer.new()
		row_box.add_theme_constant_override("separation", 4)
		row.add_child(row_box)
		var member_top := HBoxContainer.new()
		member_top.add_theme_constant_override("separation", 8)
		row_box.add_child(member_top)
		var member_avatar_button := Button.new()
		member_avatar_button.flat = true
		member_avatar_button.custom_minimum_size = Vector2(48, 48)
		var member_avatar := _build_avatar_widget(str(player.get("avatar_path", "")), str(player.get("equipped_frame_id", "frame_default")), 48, str(player.get("equipped_avatar_id", "")))
		member_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		member_avatar_button.add_child(member_avatar)
		member_avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		member_avatar_button.pressed.connect(func():
			public_profile_return_page = "groups"
			_show_public_profile(member_id)
		)
		member_top.add_child(member_avatar_button)
		var name := _make_button("%s  ·  %s" % [_player_name_with_badges(player), _group_role_label(member_role)], Color("#294c43"), CREAM)
		_set_icons8_home_button_icon(name, "icons8_group_member_profile", "https://img.icons8.com/3d-fluency/96/user.png")
		name.custom_minimum_size = Vector2(0, 42)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if member_id == CloudAccount.user_id:
			name.disabled = true
		else:
			name.pressed.connect(func():
				public_profile_return_page = "groups"
				_show_public_profile(member_id)
			)
		member_top.add_child(name)
		if member_id != CloudAccount.user_id and (role == "leader" or role == "deputy"):
			var target_roles: Array = ["member", "veteran", "deputy"] if role == "leader" else (["veteran"] if member_role == "member" else ["member"] if member_role == "veteran" else [])
			for target_role in target_roles:
				if target_role == member_role:
					continue
				var selected_role := str(target_role)
				var role_button := _make_button("تعیین مقام: %s" % _group_role_label(selected_role), Color("#385b75"), CREAM)
				_set_icons8_home_button_icon(role_button, "icons8_group_member_role", "https://img.icons8.com/3d-fluency/96/medal.png")
				role_button.pressed.connect(func(): _change_group_role(group_id, member_id, selected_role))
				row_box.add_child(role_button)
			if role == "leader":
				var transfer := _make_button("واگذاری رهبری", Color("#765a31"), CREAM)
				_set_icons8_home_button_icon(transfer, "icons8_group_transfer_leadership", "https://img.icons8.com/3d-fluency/96/crown.png")
				transfer.pressed.connect(func(): _confirm_group_leadership_transfer(group_id, member_id, _player_name_with_badges(player)))
				row_box.add_child(transfer)
			if role == "leader" or member_role in ["member", "veteran"]:
				var remove := _make_button("حذف از گروه", Color("#713e3b"), CREAM)
				_set_icons8_home_button_icon(remove, "icons8_group_remove_member", "https://img.icons8.com/3d-fluency/96/remove-user-male.png")
				remove.pressed.connect(func(): _remove_group_member_now(group_id, member_id))
				row_box.add_child(remove)

	_render_group_directory(true, group_id)

func _group_role_label(role: String) -> String:
	match role:
		"leader": return "رهبر"
		"deputy": return "قائم‌مقام"
		"veteran": return "پیشکسوت"
		_: return "عضو"

func _contribute_to_group(group_id: String, amount_text: String) -> void:
	var amount := int(amount_text.strip_edges())
	if amount <= 0:
		_set_status("مقدار مشارکت را به‌صورت عدد مثبت وارد کن.", RED)
		return
	var result: Dictionary = await CloudAccount.contribute_to_group(group_id, amount)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "مشارکت در ارتقای گروه انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	_set_status("مشارکت ثبت شد. سطح جدید گروه: %d" % int(result.get("group", {}).get("group_level", 1)), GREEN)
	_show_groups()

func _claim_group_daily_reward(group_id: String) -> void:
	var result: Dictionary = await CloudAccount.claim_group_daily_reward(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "برداشت پاداش روزانه انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	var reward := int(result.get("reward_coins", 0))
	_animate_coin_reward(reward)
	_set_status("پاداش روزانه گروه: %s سکه به حسابت اضافه شد." % _format_coin_price(reward), GREEN)
	_show_groups()

func _upgrade_my_group(group_id: String, capacity: int) -> void:
	var result: Dictionary = await CloudAccount.upgrade_group_capacity(group_id, capacity)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "افزایش ظرفیت انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	_show_groups()

func _change_group_role(group_id: String, target_id: String, role: String) -> void:
	var result: Dictionary = await CloudAccount.set_group_role(group_id, target_id, role)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "تغییر مقام انجام نشد.")), RED)
		return
	_show_groups()

func _remove_group_member_now(group_id: String, target_id: String) -> void:
	var result: Dictionary = await CloudAccount.remove_group_member(group_id, target_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "حذف عضو انجام نشد.")), RED)
		return
	_show_groups()

func _confirm_group_leadership_transfer(group_id: String, target_id: String, target_name: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "انتقال رهبری گروه"
	dialog.dialog_text = "رهبری گروه به %s منتقل شود؟ مقام تو پس از انتقال، قائم‌مقام خواهد شد." % target_name
	dialog.confirmed.connect(func(): _transfer_group_leadership(group_id, target_id))
	add_child(dialog)
	dialog.popup_centered()

func _transfer_group_leadership(group_id: String, target_id: String) -> void:
	var result: Dictionary = await CloudAccount.transfer_group_leadership(group_id, target_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "انتقال رهبری انجام نشد.")), RED)
		return
	_show_groups()

func _confirm_group_leave(group_id: String, group_name: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "ترک گروه"
	dialog.dialog_text = "از گروه «%s» خارج می‌شوی؟ بعد از خروج می‌توانی گروه دیگری را انتخاب کنی." % group_name
	dialog.ok_button_text = "ترک گروه"
	dialog.cancel_button_text = "انصراف"
	dialog.confirmed.connect(func(): _leave_my_group(group_id))
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func _leave_my_group(group_id: String) -> void:
	var result: Dictionary = await CloudAccount.leave_group(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ترک گروه انجام نشد.")), RED)
		return
	_show_groups()

func _confirm_group_delete(group_id: String, group_name: String) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "حذف کامل گروه"
	dialog.dialog_text = "گروه «%s» و اطلاعات وابسته به آن حذف می‌شود. این عملیات قابل بازگشت نیست. ادامه می‌دهی؟" % group_name
	dialog.ok_button_text = "حذف گروه"
	dialog.cancel_button_text = "انصراف"
	dialog.confirmed.connect(func(): _delete_my_group(group_id))
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()

func _delete_my_group(group_id: String) -> void:
	var result: Dictionary = await CloudAccount.delete_group(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "حذف گروه انجام نشد.")), RED)
		return
	_show_groups()

func _send_group_duel_request(group_id: String) -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_status("برای درخواست بازی گروهی باید وارد حساب شوی.", GOLD)
		return
	var result: Dictionary = await CloudAccount.create_group_duel_request(group_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال درخواست بازی ناموفق بود.")), RED)
		return
	chat_scroll_to_bottom = true
	_set_status("درخواست بازی ۱۰ مرحله‌ای در گفت‌وگوی گروه ارسال شد.", GREEN)
	await _refresh_global_chat()

func _accept_group_duel_request(request_id: String) -> void:
	if guest_mode or request_id.is_empty() or group_duel_accepting:
		return
	group_duel_accepting = true
	group_chat_interaction_active = false
	if chat_poll_timer != null and is_instance_valid(chat_poll_timer):
		chat_poll_timer.stop()
	_set_status("در حال ثبت پذیرش و آماده‌سازی مسابقه…", TEAL)
	var result: Dictionary = await CloudAccount.accept_group_duel_request(request_id)
	group_duel_accepting = false
	if not result.get("ok", false):
		_set_status(str(result.get("error", "پذیرش درخواست بازی ناموفق بود.")), RED)
		await _refresh_global_chat()
		if current_page == "group_chat" and chat_poll_timer != null and is_instance_valid(chat_poll_timer):
			chat_poll_timer.start()
		return
	var match_id := str(result.get("match_id", ""))
	if match_id.is_empty():
		_set_status("پذیرش ثبت شد، اما شناسه مسابقه دریافت نشد. وضعیت درخواست را دوباره بررسی می‌کنیم.", RED)
		await _refresh_global_chat()
		if current_page == "group_chat" and chat_poll_timer != null and is_instance_valid(chat_poll_timer):
			chat_poll_timer.start()
		return
	_show_duel_game(match_id)

func _show_group_chat(group_id: String, group_name: String) -> void:
	current_page = "group_chat"
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	active_group_chat_id = group_id
	active_group_chat_name = group_name
	chat_scroll_to_bottom = true
	var group_flag_id := 1
	var my_group_state: Dictionary = await CloudAccount.get_my_group()
	if my_group_state.get("ok", false):
		var current_group_value: Variant = my_group_state.get("group", null)
		if current_group_value is Dictionary and str(current_group_value.get("id", "")) == group_id:
			group_flag_id = int(current_group_value.get("flag_id", 1))
	_clear_content()
	var header := _panel(GOLD)
	content_box.add_child(header)
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header.add_child(header_row)
	var group_icon := TextureRect.new()
	group_icon.custom_minimum_size = Vector2(48, 48)
	group_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	group_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_set_icons8_texture_rect_icon(group_icon, "icons8_group_flag_%d" % clampi(group_flag_id, 1, 10), _group_flag_icon_url(group_flag_id))
	header_row.add_child(group_icon)
	var header_text := VBoxContainer.new()
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_text)
	var heading := _make_button(group_name, Color("#294c43"), GOLD)
	heading.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_theme_font_size_override("font_size", 20)
	heading.pressed.connect(func(): _show_group_chat_info(group_id))
	header_text.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "گفت‌وگوی اعضای باشگاه · پیام‌ها هر چند ثانیه به‌روزرسانی می‌شوند"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", MUTED)
	header_text.add_child(subtitle)

	var hint := Label.new()
	hint.text = "برای دیدن گزینه‌های هر پیام، چند لحظه روی آن نگه دار یا دکمه عملیات پیام را بزن."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", MUTED)
	content_box.add_child(hint)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 7)
	content_box.add_child(toolbar)
	var sticker_button := _make_button("استیکرهای من", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(sticker_button, "icons8_group_chat_stickers", "https://img.icons8.com/3d-fluency/96/stickers.png")
	sticker_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sticker_button.pressed.connect(_show_sticker_picker)
	toolbar.add_child(sticker_button)
	var invites_button := _make_button("دعوت های بازی", Color("#294c43"), GOLD)
	_set_icons8_home_button_icon(invites_button, "icons8_group_chat_duel_invites", "https://img.icons8.com/3d-fluency/96/mail.png")
	invites_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	invites_button.add_theme_font_size_override("font_size", 13)
	invites_button.pressed.connect(_show_duel_invites)
	toolbar.add_child(invites_button)
	var group_duel_button := _make_button("درخواست بازی", Color("#765a31"), CREAM)
	_set_icons8_home_button_icon(group_duel_button, "icons8_group_chat_duel_request", "https://img.icons8.com/3d-fluency/96/trophy.png")
	group_duel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_duel_button.add_theme_font_size_override("font_size", 13)
	group_duel_button.pressed.connect(_send_group_duel_request.bind(group_id))
	toolbar.add_child(group_duel_button)

	chat_scroll_container = ScrollContainer.new()
	chat_scroll_container.custom_minimum_size = Vector2(0, 300)
	chat_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content_box.add_child(chat_scroll_container)
	chat_messages_box = VBoxContainer.new()
	chat_messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_messages_box.add_theme_constant_override("separation", 9)
	chat_scroll_container.add_child(chat_messages_box)

	chat_status_label = Label.new()
	chat_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chat_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_status_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(chat_status_label)

	var composer_panel := _panel(Color("#547c6b"))
	content_box.add_child(composer_panel)
	var composer := HBoxContainer.new()
	composer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composer.add_theme_constant_override("separation", 8)
	composer_panel.add_child(composer)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "پیامت را برای اعضای گروه بنویس..."
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.size_flags_stretch_ratio = 4.0
	chat_input.custom_minimum_size = Vector2(0, 48)
	chat_input.virtual_keyboard_enabled = true
	chat_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	chat_input.select_all_on_focus = false
	_style_input(chat_input)
	chat_input.text_submitted.connect(func(_submitted: String): _send_group_chat_message(group_id, chat_input.text.strip_edges()))
	chat_input.focus_entered.connect(_reveal_group_chat_composer)
	chat_input.text_changed.connect(func(_text: String): _reveal_group_chat_composer())
	composer.add_child(chat_input)
	var send := _make_button("ارسال", Color("#287c68"), CREAM)
	_set_icons8_home_button_icon(send, "icons8_group_chat_send", "https://img.icons8.com/3d-fluency/96/sent.png")
	send.add_theme_constant_override("icon_max_width", 26)
	send.size_flags_horizontal = Control.SIZE_SHRINK_END
	send.custom_minimum_size = Vector2(72, 48)
	send.pressed.connect(func(): _send_group_chat_message(group_id, chat_input.text.strip_edges()))
	composer.add_child(send)

	var back := _make_button("بازگشت به گروه", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_group_chat_back", "https://img.icons8.com/3d-fluency/96/group.png")
	back.pressed.connect(_show_groups)
	content_box.add_child(back)
	await _refresh_global_chat()
	if chat_poll_timer == null:
		chat_poll_timer = Timer.new()
		chat_poll_timer.timeout.connect(_refresh_global_chat)
		add_child(chat_poll_timer)
	chat_poll_timer.wait_time = 3.0
	chat_poll_timer.start()

func _show_group_chat_info(group_id: String) -> void:
	current_page = "group_info"
	if chat_poll_timer != null:
		chat_poll_timer.stop()
	_clear_content()
	_add_page_heading("اطلاعات گروه", "مشخصات باشگاه و اعضای آن")
	var result: Dictionary = await CloudAccount.get_my_group()
	if not result.get("ok", false) or result.get("group", null) == null:
		_set_status(str(result.get("error", "اطلاعات گروه بارگذاری نشد.")), RED)
		return
	var group: Dictionary = result.get("group", {})
	if str(group.get("id", "")) != group_id:
		_set_status("این گروه دیگر در دسترس حساب تو نیست.", RED)
		return
	var members: Array = result.get("members", [])
	var details := _panel(GOLD)
	content_box.add_child(details)
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 7)
	details.add_child(detail_box)
	var group_flag_row := HBoxContainer.new()
	group_flag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	group_flag_row.add_theme_constant_override("separation", 10)
	detail_box.add_child(group_flag_row)
	group_flag_row.add_child(_make_group_flag_badge(int(group.get("flag_id", 1)), 64))
	var group_title := Label.new()
	group_title.text = str(group.get("name", active_group_chat_name))
	group_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	group_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group_title.add_theme_font_size_override("font_size", 22)
	group_title.add_theme_color_override("font_color", GOLD)
	group_flag_row.add_child(group_title)
	var current_role := str(group.get("my_role", "member")).strip_edges().to_lower()
	if current_role in ["leader", "deputy"]:
		_show_group_flag_picker(group_id, int(group.get("flag_id", 1)))
	var description_heading := _make_button("معرفی و توضیحات باشگاه", Color("#294c43"), CREAM)
	_set_icons8_home_button_icon(description_heading, "icons8_group_info_description", "https://img.icons8.com/fluency/96/info.png")
	description_heading.disabled = true
	detail_box.add_child(description_heading)
	if str(group.get("my_role", "")) == "leader":
		var description_editor := TextEdit.new()
		description_editor.text = str(group.get("description", ""))
		description_editor.placeholder_text = "توضیحات باشگاه را بنویس؛ قوانین، هدف‌ها و شرایط عضویت (حداکثر ۵۰۰ نویسه)"
		description_editor.custom_minimum_size = Vector2(0, 112)
		description_editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		_style_group_description_editor(description_editor)
		detail_box.add_child(description_editor)
		var save_description := _make_button("ذخیره توضیحات باشگاه", Color("#287c68"), CREAM)
		_set_icons8_home_button_icon(save_description, "icons8_group_description_save", "https://img.icons8.com/fluency/96/save.png")
		save_description.pressed.connect(func(): _save_group_description(group_id, description_editor.text))
		detail_box.add_child(save_description)
	else:
		var description := Label.new()
		description.text = str(group.get("description", "")).strip_edges()
		if description.text.is_empty():
			description.text = "برای این گروه توضیحی ثبت نشده است."
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.add_theme_color_override("font_color", MUTED)
		detail_box.add_child(description)
	var meta := Label.new()
	meta.text = "سطح %d از ۳ · اعضا %d از %d نفر" % [int(group.get("group_level", 1)), members.size(), int(group.get("capacity", 20))]
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.add_theme_color_override("font_color", CREAM)
	detail_box.add_child(meta)
	var leader_id := str(group.get("leader_id", ""))
	for member in members:
		var player: Dictionary = member.get("player", {})
		if str(member.get("user_id", "")) == leader_id:
			var leader_label := Label.new()
			leader_label.text = "رهبر گروه: " + _player_name_with_badges(player)
			leader_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			leader_label.add_theme_color_override("font_color", GOLD)
			detail_box.add_child(leader_label)
	var members_heading := Label.new()
	members_heading.text = "اعضای گروه (%d)" % members.size()
	members_heading.add_theme_font_size_override("font_size", 19)
	members_heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(members_heading)
	for member in members:
		var player: Dictionary = member.get("player", {})
		var member_id := str(member.get("user_id", ""))
		var member_role := str(member.get("role", "member"))
		var member_row := _panel(TEAL if member_role == "leader" else PANEL_ALT)
		content_box.add_child(member_row)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		member_row.add_child(row)
		var avatar_button := Button.new()
		avatar_button.flat = true
		avatar_button.custom_minimum_size = Vector2(52, 52)
		var avatar := _build_avatar_widget(str(player.get("avatar_path", "")), str(player.get("equipped_frame_id", "frame_default")), 48, str(player.get("equipped_avatar_id", "")))
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_button.add_child(avatar)
		avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_child(avatar_button)
		var profile_button := _make_button("%s · %s" % [_player_name_with_badges(player), _group_role_label(member_role)], Color("#294c43"), CREAM)
		profile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		profile_button.custom_minimum_size.y = 48
		row.add_child(profile_button)
		var open_member_profile := func():
			public_profile_return_page = "group_info"
			_show_public_profile(member_id)
		avatar_button.pressed.connect(open_member_profile)
		profile_button.pressed.connect(open_member_profile)
	var back := _make_button("بازگشت به گفت‌وگوی گروه", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(back, "icons8_group_info_back_chat", "https://img.icons8.com/3d-fluency/96/chat.png")
	back.pressed.connect(func(): _show_group_chat(group_id, active_group_chat_name))
	content_box.add_child(back)

func _load_avatar_texture(avatar_file: String) -> Texture2D:
	var clean_name := avatar_file.trim_prefix("avatar_").get_basename()
	var image_path := "res://assets/avatars/%s.jpg" % clean_name
	# PNGs are imported by Godot into the PCK. Load the imported Texture2D
	# through ResourceLoader instead of reading the source bytes with FileAccess.
	var avatar_texture := ResourceLoader.load(image_path) as Texture2D
	if avatar_texture == null:
		push_warning("Baladi avatar texture could not be loaded from PCK: " + image_path)
	return avatar_texture

func _build_avatar_widget(path: String, frame_id: String, widget_size: int, avatar_id: String = "") -> Control:
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(widget_size, widget_size)
	stack.size = Vector2(widget_size, widget_size)
	stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.clip_contents = true
	var picture := TextureRect.new()
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.custom_minimum_size = Vector2.ZERO
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture = load("res://assets/icons/profile.svg")
	if not avatar_id.is_empty():
		var avatar_texture := _load_avatar_texture(avatar_id)
		if avatar_texture != null:
			picture.texture = avatar_texture
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# TextureRect's KEEP_ASPECT_COVERED fills a square. Mask the avatar itself
	# to a true circle so no corner of the source photo can escape the frame.
	var circular_mask_shader := Shader.new()
	circular_mask_shader.code = """
shader_type canvas_item;

void fragment() {
	float distance_from_center = length(UV - vec2(0.5));
	float edge_width = max(fwidth(distance_from_center), 0.001);
	float circle_alpha = 1.0 - smoothstep(0.5 - edge_width, 0.5 + edge_width, distance_from_center);
	COLOR.a *= circle_alpha;
}
"""
	var circular_mask_material := ShaderMaterial.new()
	circular_mask_material.shader = circular_mask_shader
	picture.material = circular_mask_material
	stack.add_child(picture)
	if not path.is_empty() and avatar_id.is_empty():
		var request := HTTPRequest.new()
		request.timeout = 15.0
		add_child(request)
		request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
			if response_code == 200 and is_instance_valid(picture):
				var image := Image.new()
				var image_error := image.load_jpg_from_buffer(body)
				if image_error != OK:
					image_error = image.load_png_from_buffer(body)
				if image_error == OK:
					picture.texture = ImageTexture.create_from_image(image)
			request.queue_free()
		)
		request.request(CloudAccount.avatar_public_url(path))
	var frame_name := frame_id.trim_prefix("frame_")
	var frame_path := "res://assets/frames/%s.svg" % frame_name
	if not ResourceLoader.exists(frame_path):
		frame_path = "res://assets/frames/default.svg"
	var frame := TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.custom_minimum_size = Vector2.ZERO
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.texture = load(frame_path)
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(frame)
	return stack

func _pick_avatar_from_gallery() -> void:
	if guest_mode or not avatar_unlocked:
		_set_status("ابتدا باید قابلیت عکس پروفایل را با ۷۰۰۰ سکه فعال کنی.", GOLD)
		return
	var picker = Engine.get_singleton("BaladiMediaPicker")
	if picker == null:
		_set_status("انتخاب عکس از گالری در نسخه اندروید فعال می‌شود.", RED)
		return
	var picked_callback := Callable(self, "_on_avatar_image_picked")
	var cancelled_callback := Callable(self, "_on_avatar_picker_cancelled")
	var error_callback := Callable(self, "_on_avatar_picker_error")
	if not picker.is_connected("image_picked", picked_callback):
		picker.connect("image_picked", picked_callback)
	if not picker.is_connected("picker_cancelled", cancelled_callback):
		picker.connect("picker_cancelled", cancelled_callback)
	if not picker.is_connected("picker_error", error_callback):
		picker.connect("picker_error", error_callback)
	picker.call("pickImage")

func _on_avatar_image_picked(image_path: String) -> void:
	crop_source_image = Image.new()
	var error := crop_source_image.load(image_path)
	if error != OK:
		_set_status("خواندن تصویر انتخاب‌شده ناموفق بود.", RED)
		return
	crop_zoom = 1.0
	crop_offset = Vector2.ZERO
	_show_avatar_crop()

func _on_avatar_picker_cancelled() -> void:
	pass

func _on_avatar_picker_error(message: String) -> void:
	_set_status(message, RED)

func _show_avatar_crop() -> void:
	current_page = "avatar_crop"
	_clear_content()
	var heading := Label.new()
	heading.text = "تنظیم عکس پروفایل"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var note := Label.new()
	note.text = "تصویر را جابه‌جا کن و بزرگ‌نمایی را تنظیم کن. خروجی همیشه مربع ۱:۱ است."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", MUTED)
	content_box.add_child(note)
	crop_viewport = Control.new()
	crop_viewport.custom_minimum_size = Vector2(280, 280)
	crop_viewport.size = Vector2(280, 280)
	crop_viewport.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crop_viewport.clip_contents = true
	crop_viewport.mouse_filter = Control.MOUSE_FILTER_STOP
	crop_viewport.gui_input.connect(_on_avatar_crop_input)
	var crop_backdrop := ColorRect.new()
	crop_backdrop.color = Color("#102b25")
	crop_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crop_viewport.add_child(crop_backdrop)
	crop_texture_rect = TextureRect.new()
	crop_texture_rect.texture = ImageTexture.create_from_image(crop_source_image)
	crop_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crop_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crop_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop_viewport.add_child(crop_texture_rect)
	content_box.add_child(crop_viewport)
	crop_zoom_slider = HSlider.new()
	crop_zoom_slider.min_value = 1.0
	crop_zoom_slider.max_value = 3.0
	crop_zoom_slider.step = 0.05
	crop_zoom_slider.value = 1.0
	crop_zoom_slider.value_changed.connect(func(value: float):
		crop_zoom = value
		_update_avatar_crop_preview()
	)
	content_box.add_child(crop_zoom_slider)
	_update_avatar_crop_preview()
	var save := _make_button("تأیید برش و ذخیره عکس", Color("#287c68"), CREAM)
	save.pressed.connect(_confirm_avatar_crop)
	content_box.add_child(save)
	var cancel := _make_button("انصراف", PANEL_ALT, CREAM)
	cancel.pressed.connect(_show_profile)
	content_box.add_child(cancel)

func _update_avatar_crop_preview() -> void:
	if crop_viewport == null or crop_texture_rect == null or crop_source_image == null:
		return
	var view_size := crop_viewport.size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		view_size = Vector2(280, 280)
	var image_size := Vector2(crop_source_image.get_width(), crop_source_image.get_height())
	var base_scale := maxf(view_size.x / image_size.x, view_size.y / image_size.y)
	var rendered_size := image_size * base_scale * crop_zoom
	var centered_position := (view_size - rendered_size) * 0.5
	var position := centered_position + crop_offset
	position.x = clampf(position.x, view_size.x - rendered_size.x, 0.0)
	position.y = clampf(position.y, view_size.y - rendered_size.y, 0.0)
	crop_offset = position - centered_position
	crop_texture_rect.size = rendered_size
	crop_texture_rect.position = position

func _on_avatar_crop_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		crop_dragging = event.pressed
	elif event is InputEventScreenDrag and crop_dragging:
		crop_offset += event.relative
		_update_avatar_crop_preview()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		crop_dragging = event.pressed
	elif event is InputEventMouseMotion and crop_dragging:
		crop_offset += event.relative
		_update_avatar_crop_preview()

func _confirm_avatar_crop() -> void:
	if crop_source_image == null or crop_viewport == null or crop_texture_rect == null:
		return
	var source_width := crop_source_image.get_width()
	var source_height := crop_source_image.get_height()
	var view_size := crop_viewport.size
	var scale_factor := maxf(view_size.x / source_width, view_size.y / source_height) * crop_zoom
	var source_side := int(floor(minf(view_size.x, view_size.y) / scale_factor))
	source_side = clampi(source_side, 1, min(source_width, source_height))
	var source_x := clampi(int(round(-crop_texture_rect.position.x / scale_factor)), 0, source_width - source_side)
	var source_y := clampi(int(round(-crop_texture_rect.position.y / scale_factor)), 0, source_height - source_side)
	var cropped := crop_source_image.get_region(Rect2i(source_x, source_y, source_side, source_side))
	cropped.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var result: Dictionary = await CloudAccount.upload_avatar(cropped)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ذخیره عکس پروفایل ناموفق بود.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	avatar_path = str(result.get("avatar_path", avatar_path))
	crop_source_image = null
	_show_profile()

func _show_cosmetic_shop() -> void:
	current_page = "cosmetic_shop"
	_clear_content()
	_add_section_art("assets/backgrounds/chapter-palace.svg", 92)
	_add_page_heading("فروشگاه شخصی‌سازی", "قاب‌ها، آواتارها و آیتم‌های ویژه برای پروفایلت")
	if guest_mode:
		_set_status("خریدهای فروشگاه برای حساب‌های ثبت‌شده فعال است.", GOLD)
		var guest_back := _make_button("بازگشت", PANEL_ALT, CREAM)
		guest_back.pressed.connect(_show_profile)
		content_box.add_child(guest_back)
		return
	var result: Dictionary = await CloudAccount.get_cosmetics_catalog()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "فروشگاه بارگذاری نشد.")), RED)
		return
	var owned_ids: Dictionary = {}
	for owned in result.get("owned", []):
		owned_ids[str(owned.get("cosmetic_id", ""))] = true
	var shop_grid := GridContainer.new()
	# A single full-width column avoids horizontal overflow on narrow Android screens.
	shop_grid.columns = 1
	shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_grid.add_theme_constant_override("h_separation", 0)
	shop_grid.add_theme_constant_override("v_separation", 12)
	content_box.add_child(shop_grid)
	for item in result.get("catalog", []):
		var item_id := str(item.get("id", ""))
		var item_kind := str(item.get("kind", ""))
		# Gallery-photo activation is no longer offered in the customization shop.
		if item_kind == "avatar_unlock":
			continue
		var card := _panel(GOLD if item_kind == "gold_star" else (Color("#b18a4d") if item_kind == "sticker" else TEAL))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 268)
		shop_grid.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 6)
		card.add_child(body)
		var title := Label.new()
		title.text = str(item.get("display_name", ""))
		title.add_theme_font_size_override("font_size", 17)
		title.add_theme_color_override("font_color", CREAM)
		body.add_child(title)
		if item_id.begins_with("sticker_premium_"):
			var special_tag := Label.new()
			special_tag.text = "✦ کالکشن ویژه"
			special_tag.add_theme_color_override("font_color", GOLD)
			special_tag.add_theme_font_size_override("font_size", 11)
			body.add_child(special_tag)
		var asset_path := str(item.get("asset_path", ""))
		if item_kind == "gold_star":
			var badge_art_row := HBoxContainer.new()
			badge_art_row.alignment = BoxContainer.ALIGNMENT_CENTER
			badge_art_row.add_theme_constant_override("separation", 8)
			body.add_child(badge_art_row)
			var star_preview := TextureRect.new()
			star_preview.custom_minimum_size = Vector2(76, 76)
			star_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			star_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge_art_row.add_child(star_preview)
			_set_icons8_texture_rect_icon(star_preview, "icons8_gold_name_star", "https://img.icons8.com/3d-fluency/96/star.png")
			var gold_coin_preview := TextureRect.new()
			gold_coin_preview.custom_minimum_size = Vector2(52, 52)
			gold_coin_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			gold_coin_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge_art_row.add_child(gold_coin_preview)
			_set_icons8_texture_rect_icon(gold_coin_preview, "icons8_gold_name_coin", "https://img.icons8.com/3d-fluency/96/coins.png")
		elif item_kind == "frame":
			var frame_preview := _build_avatar_widget("", item_id, 108)
			body.add_child(frame_preview)
		elif item_kind == "avatar":
			var avatar_preview := TextureRect.new()
			var avatar_file := item_id.trim_prefix("avatar_")
			var avatar_texture := _load_avatar_texture(avatar_file)
			avatar_preview.texture = avatar_texture if avatar_texture != null else load("res://assets/icons/profile.svg")
			avatar_preview.custom_minimum_size = Vector2(108, 108)
			avatar_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			avatar_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			avatar_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			body.add_child(avatar_preview)
		elif item_kind == "avatar_unlock":
			var avatar_preview := TextureRect.new()
			avatar_preview.texture = load("res://assets/icons/profile.svg")
			avatar_preview.custom_minimum_size = Vector2(108, 108)
			avatar_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			avatar_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			avatar_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			body.add_child(avatar_preview)
		elif not asset_path.is_empty() and asset_path.begins_with("assets/stickers/"):
			var sticker_key := item_id.trim_prefix("sticker_premium_") if item_id.begins_with("sticker_premium_") else ""
			var item_art := _create_sticker_art(sticker_key, _load_sticker_texture(asset_path), Vector2(104, 104))
			item_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			body.add_child(item_art)
		var price := Label.new()
		if item_kind == "gold_star":
			price.text = "۵۰ الماس"
		else:
			price.text = "رایگان" if int(item.get("price_coins", 0)) == 0 else "%s سکه" % _format_coin_price(item.get("price_coins", 0))
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price.add_theme_font_size_override("font_size", 15)
		price.add_theme_color_override("font_color", GOLD)
		body.add_child(price)
		if item_kind == "gold_star":
			var diamond_icon := TextureRect.new()
			diamond_icon.custom_minimum_size = Vector2(25, 25)
			diamond_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			diamond_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			diamond_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			body.add_child(diamond_icon)
			_set_icons8_texture_rect_icon(diamond_icon, "icons8_gold_star_price_diamond", "https://img.icons8.com/3d-fluency/96/diamond.png")
		if owned_ids.has(item_id):
			if item_kind == "gold_star":
				var owned_star := Label.new()
				owned_star.text = "★ فعال است، کنار نامت نمایش داده می‌شود"
				owned_star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				owned_star.add_theme_color_override("font_color", GOLD)
				body.add_child(owned_star)
			elif item_kind == "frame":
				var equip := _make_button("استفاده از این قاب" if equipped_frame_id != item_id else "قاب فعال", Color("#287c68"), CREAM)
				equip.disabled = equipped_frame_id == item_id
				equip.pressed.connect(func(): _equip_cosmetic_frame(item_id))
				body.add_child(equip)
			elif item_kind == "avatar_unlock":
				var choose_photo := _make_button("انتخاب عکس از گالری", Color("#287c68"), CREAM)
				choose_photo.pressed.connect(_pick_avatar_from_gallery)
				body.add_child(choose_photo)
			elif item_kind == "avatar":
				var equip_avatar := _make_button("انتخاب این تصویر" if equipped_avatar_id != item_id else "تصویر فعال", Color("#287c68"), CREAM)
				equip_avatar.disabled = equipped_avatar_id == item_id
				equip_avatar.pressed.connect(func(): _equip_cosmetic_avatar(item_id))
				body.add_child(equip_avatar)
			else:
				var bought := Label.new()
				bought.text = "خریداری شده"
				bought.add_theme_color_override("font_color", GREEN)
				body.add_child(bought)
		else:
			var buy := _make_button("خرید با ۵۰ الماس" if item_kind == "gold_star" else "خرید", Color("#765a31"), CREAM)
			if item_kind == "gold_star":
				buy.disabled = diamonds < 50
				buy.pressed.connect(_purchase_gold_name_star)
			else:
				var item_price := int(item.get("price_coins", 0))
				buy.pressed.connect(func(): _purchase_cosmetic(item_id, item_price))
			body.add_child(buy)
	var back := _make_button("بازگشت به پروفایل", PANEL_ALT, CREAM)
	back.pressed.connect(_show_profile)
	content_box.add_child(back)

func _purchase_gold_name_star() -> void:
	if diamonds < 50:
		_set_status("برای خرید ستاره طلایی به ۵۰ الماس نیاز داری.", GOLD)
		return
	var result: Dictionary = await CloudAccount.purchase_gold_star()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "خرید ستاره طلایی انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	has_gold_star = true
	_set_status("ستاره طلایی خریداری شد و کنار نامت در بازی نمایش داده می‌شود.", GREEN)
	_show_profile()


func _purchase_cosmetic(cosmetic_id: String, price_coins: int) -> void:
	if coins < price_coins:
		_show_insufficient_coins_popup("cosmetic_shop")
		return
	var result: Dictionary = await CloudAccount.purchase_cosmetic(cosmetic_id)
	if not result.get("ok", false):
		var error_message := str(result.get("error", "خرید انجام نشد."))
		if _is_insufficient_coins_error(error_message):
			_show_insufficient_coins_popup("cosmetic_shop")
		else:
			_set_status(error_message, RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	_animate_coin_reward(-int(result.get("item", {}).get("price_coins", 0)))
	_show_cosmetic_shop()

func _equip_cosmetic_avatar(avatar_id: String) -> void:
	var result: Dictionary = await CloudAccount.equip_avatar(avatar_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "انتخاب تصویر پروفایل انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	equipped_avatar_id = avatar_id
	_show_profile()

func _equip_cosmetic_frame(frame_id: String) -> void:
	var result: Dictionary = await CloudAccount.equip_frame(frame_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "تغییر قاب انجام نشد.")), RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	equipped_frame_id = frame_id
	_show_cosmetic_shop()

func _set_icons8_leaderboard_button_icon(button: Button, cache_name: String, icon_url: String) -> void:
	if not is_instance_valid(button):
		return
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", 22)
	var cache_path := "user://%s.png" % cache_name
	if FileAccess.file_exists(cache_path):
		var cached_image := Image.new()
		if cached_image.load(cache_path) == OK:
			button.icon = ImageTexture.create_from_image(cached_image)
			return
	var request := HTTPRequest.new()
	request.timeout = 15.0
	add_child(request)
	request.request_completed.connect(func(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
		if response_code == 200 and is_instance_valid(button):
			var image := Image.new()
			if image.load_png_from_buffer(body) == OK:
				button.icon = ImageTexture.create_from_image(image)
				var cache_file := FileAccess.open(cache_path, FileAccess.WRITE)
				if cache_file != null:
					cache_file.store_buffer(body)
		request.queue_free()
	)
	var request_error := request.request(icon_url)
	if request_error != OK:
		request.queue_free()


func _add_leaderboard_icon_text(parent: Control, text_value: String, cache_name: String, icon_url: String, font_size: int = 15, text_color: Color = CREAM) -> void:
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 5)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	_set_icons8_texture_rect_icon(icon, cache_name, icon_url)
	var label := Label.new()
	label.text = text_value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	line.add_child(label)
	parent.add_child(line)


func _show_leaderboard(view: String = "monthly") -> void:
	leaderboard_render_id += 1
	var this_render_id := leaderboard_render_id
	current_page = "leaderboard"
	_clear_content()
	_add_section_art("assets/backgrounds/chapter-mountains.svg", 92)
	_add_page_heading("رتبه‌بندی بازیکنان", "جایگاهت را در رقابت ماهانه و جدول کلی بازی ببین")
	var ranking_tabs := HBoxContainer.new()
	ranking_tabs.add_theme_constant_override("separation", 8)
	content_box.add_child(ranking_tabs)
	var monthly_tab := _make_button("رتبه‌بندی ماهانه", Color("#765a31") if view == "monthly" else PANEL_ALT, CREAM)
	monthly_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	monthly_tab.custom_minimum_size.y = 54
	_set_icons8_leaderboard_button_icon(monthly_tab, "icons8_leaderboard_monthly_tab", "https://img.icons8.com/3d-fluency/96/calendar.png")
	monthly_tab.pressed.connect(func(): _show_leaderboard("monthly"))
	ranking_tabs.add_child(monthly_tab)
	var alltime_tab := _make_button("رتبه‌بندی کلی", Color("#765a31") if view == "alltime" else PANEL_ALT, CREAM)
	alltime_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alltime_tab.custom_minimum_size.y = 54
	_set_icons8_leaderboard_button_icon(alltime_tab, "icons8_leaderboard_alltime_tab", "https://img.icons8.com/3d-fluency/96/trophy.png")
	alltime_tab.pressed.connect(func(): _show_leaderboard("alltime"))
	ranking_tabs.add_child(alltime_tab)
	if not guest_mode:
		var refresh_button := _make_button("به‌روزرسانی رتبه‌بندی", Color("#245448"), CREAM)
		refresh_button.custom_minimum_size.y = 44
		_set_icons8_leaderboard_button_icon(refresh_button, "icons8_leaderboard_refresh", "https://img.icons8.com/3d-fluency/96/refresh.png")
		refresh_button.pressed.connect(func(): _show_leaderboard(view))
		content_box.add_child(refresh_button)
	if guest_mode:
		_set_status("برای شرکت در رقابت ماهانه و دریافت جایزه، وارد حساب کاربری شو.", GOLD)
	else:
		var result: Dictionary = await CloudAccount.get_leaderboard()
		if this_render_id != leaderboard_render_id or current_page != "leaderboard":
			return
		if not result.get("ok", false):
			_set_status(str(result.get("error", "جدول رتبه‌بندی بارگذاری نشد.")), RED)
		else:
			if view == "monthly":
				var month_key := str(result.get("monthly_month_key", ""))
				var month_parts := month_key.split("-")
				var month_names := ["", "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
				var month_label := month_key
				if month_parts.size() == 2:
					var month_number := int(month_parts[1])
					if month_number >= 1 and month_number <= 12:
						month_label = "%s %s" % [month_names[month_number], month_parts[0]]
				_add_leaderboard_icon_text(content_box, "جدول امتیازات %s" % month_label, "icons8_leaderboard_calendar", "https://img.icons8.com/3d-fluency/96/calendar.png", 17, TEAL)
				_add_leaderboard_icon_text(content_box, "اولویت رتبه: واژه معتبر ← مرحله ← سکه کسب‌شده ← برد دونفره", "icons8_leaderboard_criteria", "https://img.icons8.com/3d-fluency/96/statistics-report.png", 12, MUTED)
	
				var prize_panel := _panel(GOLD)
				content_box.add_child(prize_panel)
				var prize_stack := VBoxContainer.new()
				prize_stack.add_theme_constant_override("separation", 5)
				prize_panel.add_child(prize_stack)
				_add_leaderboard_icon_text(prize_stack, "جوایز پایان ماه", "icons8_leaderboard_prize_title", "https://img.icons8.com/3d-fluency/96/prize.png", 17, GOLD)
				var prize_specs := [
					["نفر اول: ۷٬۵۰۰ سکه", "icons8_leaderboard_prize_first", "https://img.icons8.com/3d-fluency/96/trophy.png"],
					["نفر دوم: ۴٬۸۰۰ سکه", "icons8_leaderboard_prize_second", "https://img.icons8.com/3d-fluency/96/medal.png"],
					["نفر سوم: ۳٬۰۰۰ سکه", "icons8_leaderboard_prize_third", "https://img.icons8.com/3d-fluency/96/gift.png"]
				]
				for prize_spec in prize_specs:
					_add_leaderboard_icon_text(prize_stack, str(prize_spec[0]), str(prize_spec[1]), str(prize_spec[2]), 15, CREAM)
	
				var monthly_players: Array = result.get("monthly_leaderboard", [])
				if monthly_players.is_empty():
					_set_status("هنوز امتیازی برای این ماه ثبت نشده است. اولین نفری باش که وارد رقابت می‌شود!", TEAL)
				else:
					var seen_monthly_players: Dictionary = {}
					for player in monthly_players:
						var player_id := str(player.get("user_id", ""))
						if player_id != "" and seen_monthly_players.has(player_id):
							continue
						if player_id != "":
							seen_monthly_players[player_id] = true
						content_box.add_child(_make_leaderboard_player_card(player, "monthly"))

				_add_leaderboard_icon_text(content_box, "برندگان ماه گذشته", "icons8_leaderboard_previous_winners", "https://img.icons8.com/3d-fluency/96/medal.png", 18, GOLD)
				var previous_winners: Array = result.get("previous_month_winners", [])
				if previous_winners.is_empty():
					_set_status("هنوز سابقه جایزه ماهانه‌ای ثبت نشده است.", MUTED)
				else:
					for winner in previous_winners:
						var winner_rank := int(winner.get("rank", 0))
						var winner_name := _player_name_with_badges(winner)
						var winner_text := "رتبه %d  ·  %s  ·  %s سکه" % [winner_rank, winner_name, _format_coin_price(int(winner.get("reward_coins", 0)))]
						var winner_icon := "https://img.icons8.com/3d-fluency/96/trophy.png" if winner_rank == 1 else ("https://img.icons8.com/3d-fluency/96/medal.png" if winner_rank == 2 else "https://img.icons8.com/3d-fluency/96/prize.png")
						_add_leaderboard_icon_text(content_box, winner_text, "icons8_leaderboard_previous_%d" % winner_rank, winner_icon, 14, CREAM)
	
	
			elif view == "alltime":
				_add_leaderboard_icon_text(content_box, "رتبه‌بندی کلی بازیکنان", "icons8_leaderboard_alltime_heading", "https://img.icons8.com/3d-fluency/96/statistics-report.png", 19, GOLD)
				var seen_alltime_players: Dictionary = {}
				for player in result.get("leaderboard", []):
					var player_id := str(player.get("user_id", ""))
					if player_id != "" and seen_alltime_players.has(player_id):
						continue
					if player_id != "":
						seen_alltime_players[player_id] = true
					content_box.add_child(_make_leaderboard_player_card(player, "alltime"))

	var back := _make_button("بازگشت به پروفایل", PANEL, CREAM)
	_set_icons8_leaderboard_button_icon(back, "icons8_leaderboard_back_profile", "https://img.icons8.com/3d-fluency/96/profile.png")
	back.pressed.connect(_show_profile)
	content_box.add_child(back)

func _make_leaderboard_player_card(player: Dictionary, board_type: String) -> Button:
	var rank := int(player.get("rank", 0))
	var player_id := str(player.get("user_id", ""))
	var player_name := _player_name_with_badges(player)
	var level := int(player.get("experience_level", 1))
	var current_stage := int(player.get("highest_level", player.get("current_level", 1)))
	var primary_stat := "سطح %d  ·  مرحله %d" % [level, current_stage]
	var secondary_stat := ""
	if board_type == "monthly":
		secondary_stat = "واژه %s  ·  سکه %s  ·  برد %s" % [
			_format_coin_price(int(player.get("valid_words", 0))),
			_format_coin_price(int(player.get("coins_earned", 0))),
			_format_coin_price(int(player.get("duel_wins", 0)))
		]
	else:
		secondary_stat = "سکه %s  ·  برد %s  ·  باخت %s" % [
			_format_coin_price(int(player.get("coins", 0))),
			_format_coin_price(int(player.get("wins", 0))),
			_format_coin_price(int(player.get("losses", 0)))
		]
	var card_color := Color("#5A4828") if rank == 1 else (Color("#39434C") if rank == 2 else (Color("#59402F") if rank == 3 else PANEL_ALT))
	var card := _make_button("", card_color, CREAM)
	card.custom_minimum_size = Vector2(0, 94)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var avatar := _build_avatar_widget(
		str(player.get("avatar_path", "")),
		str(player.get("equipped_frame_id", "")),
		54,
		str(player.get("equipped_avatar_id", ""))
	)
	row.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 4)
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(details)
	var title := Label.new()
	var rank_mark := "🏆" if rank == 1 else ("🥈" if rank == 2 else ("🥉" if rank == 3 else "#%d" % rank))
	title.text = "%s  %s" % [rank_mark, player_name]
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", GOLD if rank <= 3 else CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(title)
	var stats := Label.new()
	stats.text = primary_stat
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", CREAM)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(stats)
	var extra := Label.new()
	extra.text = secondary_stat
	extra.add_theme_font_size_override("font_size", 10)
	extra.add_theme_color_override("font_color", MUTED)
	extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	extra.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(extra)
	card.pressed.connect(func(): _show_public_profile(player_id))
	return card

func _open_chat_public_profile(target_user_id: String) -> void:
	public_profile_return_page = current_page if current_page in ["global_chat", "group_chat"] else "leaderboard"
	_show_public_profile(target_user_id)

func _show_public_profile(target_user_id: String) -> void:
	current_page = "public_profile"
	if guest_mode:
		return
	_clear_content()
	var result: Dictionary = await CloudAccount.get_public_profile(target_user_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "پروفایل بازیکن بارگذاری نشد.")), RED)
		var back_error := _make_button("بازگشت به رتبه‌بندی", PANEL_ALT, CREAM)
		back_error.pressed.connect(_return_from_public_profile)
		content_box.add_child(back_error)
		return
	var player: Dictionary = result.get("profile", {})
	var public_avatar := _build_avatar_widget(str(player.get("avatar_path", "")), str(player.get("equipped_frame_id", "frame_default")), 92, str(player.get("equipped_avatar_id", "")))
	content_box.add_child(public_avatar)
	var heading := Label.new()
	heading.text = _player_name_with_badges(player)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var public_tag := Label.new()
	public_tag.text = "تگ بازیکن: " + str(player.get("player_tag", "نامشخص"))
	public_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	public_tag.add_theme_color_override("font_color", GOLD)
	public_tag.add_theme_font_size_override("font_size", 15)
	content_box.add_child(public_tag)

	# Public experience level is calculated from the server-authoritative XP total.
	var public_xp_total := maxi(0, int(player.get("xp_total", 0)))
	var public_experience_level := mini(500, int(floor(float(public_xp_total) / 1000.0)) + 1)
	var public_xp_into_level := 1000 if public_experience_level >= 500 else public_xp_total % 1000
	var level_panel := _panel(Color("#d2a84d"))
	level_panel.custom_minimum_size.y = 126
	content_box.add_child(level_panel)
	var level_box := VBoxContainer.new()
	level_box.add_theme_constant_override("separation", 9)
	level_panel.add_child(level_box)
	var level_header := HBoxContainer.new()
	level_header.alignment = BoxContainer.ALIGNMENT_CENTER
	level_header.add_theme_constant_override("separation", 8)
	level_box.add_child(level_header)
	var level_icon := TextureRect.new()
	level_icon.custom_minimum_size = Vector2(38, 38)
	level_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	level_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	level_header.add_child(level_icon)
	_set_icons8_texture_rect_icon(level_icon, "icons8_public_profile_experience_level", "https://img.icons8.com/3d-fluency/96/level-up.png")
	var level_title := Label.new()
	level_title.text = "سطح بازیکن  %d" % public_experience_level
	level_title.add_theme_font_size_override("font_size", 21)
	level_title.add_theme_color_override("font_color", GOLD)
	level_header.add_child(level_title)
	var xp_value_label := Label.new()
	xp_value_label.text = "%s XP" % _format_number(public_xp_total)
	xp_value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	xp_value_label.add_theme_font_size_override("font_size", 14)
	xp_value_label.add_theme_color_override("font_color", CREAM)
	level_header.add_child(xp_value_label)
	var level_progress := ProgressBar.new()
	level_progress.min_value = 0
	level_progress.max_value = 1000
	level_progress.value = public_xp_into_level
	level_progress.show_percentage = false
	level_progress.custom_minimum_size.y = 15
	level_box.add_child(level_progress)
	var level_caption := Label.new()
	level_caption.text = "بالاترین سطح تجربه" if public_experience_level >= 500 else "%s از ۱٬۰۰۰ XP تا سطح بعدی" % _format_number(public_xp_into_level)
	level_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_caption.add_theme_font_size_override("font_size", 12)
	level_caption.add_theme_color_override("font_color", CREAM)
	level_box.add_child(level_caption)
	var player_group: Dictionary = {}
	var player_group_value: Variant = result.get("group", null)
	if player_group_value is Dictionary:
		player_group = player_group_value
	if not player_group.is_empty():
		var group_panel := _panel(TEAL)
		content_box.add_child(group_panel)
		var group_box := VBoxContainer.new()
		group_box.add_theme_constant_override("separation", 7)
		group_panel.add_child(group_box)
		var group_heading := Label.new()
		group_heading.text = "عضویت در گروه"
		group_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		group_heading.add_theme_color_override("font_color", GOLD)
		group_heading.add_theme_font_size_override("font_size", 18)
		group_box.add_child(group_heading)
		var group_link := _make_button(str(player_group.get("name", "گروه")) + "  ·  مشاهده اطلاعات گروه", Color("#294c43"), CREAM)
		_set_icons8_home_button_icon(group_link, "icons8_public_profile_group_link", _group_flag_icon_url(int(player_group.get("flag_id", 1))))
		group_link.pressed.connect(func():
			var my_membership: Dictionary = await CloudAccount.get_my_group()
			var already_in_group: bool = bool(my_membership.get("ok", false)) and my_membership.get("group", null) != null
			_show_group_preview(str(player_group.get("id", "")), already_in_group)
		)
		group_box.add_child(group_link)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 8)
	stats.add_theme_constant_override("v_separation", 8)
	content_box.add_child(stats)
	_add_profile_stat(stats, "مرحله فعلی", str(player.get("current_level", 1)), GOLD)
	_add_profile_stat(stats, "مراحل کامل‌شده", str(player.get("levels_completed", 0)), GREEN)
	_add_profile_stat(stats, "واژه‌های پیدا‌شده", str(player.get("words_found", 0)), TEAL)
	_add_profile_stat(stats, "برد دونفره", str(player.get("wins", 0)), GREEN)
	_add_profile_stat(stats, "باخت دونفره", str(player.get("losses", 0)), RED)
	_add_profile_stat(stats, "برد معنی کلمات", str(player.get("meaning_wins", 0)), TEAL)
	_add_profile_stat(stats, "باخت معنی کلمات", str(player.get("meaning_losses", 0)), RED)
	if target_user_id != CloudAccount.user_id:
		var friendship: Dictionary = result.get("friendship", {})
		var friendship_status := str(friendship.get("status", "none"))
		match friendship_status:
			"accepted":
				var friend_chat_button := _make_button("ارسال پیام به دوست", Color("#287c68"), CREAM)
				friend_chat_button.custom_minimum_size.y = 52
				_set_icons8_home_button_icon(friend_chat_button, "icons8_public_profile_friend_chat", "https://img.icons8.com/3d-fluency/96/chat.png")
				friend_chat_button.pressed.connect(func():
					_open_friend_chat(str(friendship.get("id", "")), target_user_id, player, "public_profile")
				)
				content_box.add_child(friend_chat_button)
			"pending_sent":
				var pending_friend := _make_button("درخواست دوستی ارسال شده", Color("#4b5148"), MUTED)
				pending_friend.disabled = true
				content_box.add_child(pending_friend)
			"pending_received":
				var accept_friend := _make_button("پذیرش درخواست دوستی", Color("#287c68"), CREAM)
				accept_friend.pressed.connect(func(): _respond_to_friend_request(str(friendship.get("id", "")), true, "public_profile", target_user_id))
				content_box.add_child(accept_friend)
			"blocked":
				var blocked_friend := _make_button("امکان ارتباط با این بازیکن وجود ندارد", Color("#4b5148"), MUTED)
				blocked_friend.disabled = true
				content_box.add_child(blocked_friend)
			_:
				var add_friend := _make_button("افزودن به دوستان", Color("#287c68"), CREAM)
				add_friend.custom_minimum_size.y = 52
				_set_icons8_home_button_icon(add_friend, "icons8_public_profile_add_friend", "https://img.icons8.com/3d-fluency/96/add-user-male.png")
				add_friend.pressed.connect(func(): _send_friend_request_from_profile(target_user_id))
				content_box.add_child(add_friend)
	var challenge := _make_button("دعوت به مسابقهٔ دونفره", Color("#765a31"), CREAM)
	challenge.pressed.connect(func(): _send_duel_invite_to(target_user_id))
	content_box.add_child(challenge)
	if target_user_id != CloudAccount.user_id:
		var meaning_challenge := _make_button("چالش معنی کلمات با این بازیکن", Color("#385b75"), CREAM)
		meaning_challenge.custom_minimum_size.y = 54
		_set_icons8_home_button_icon(meaning_challenge, "icons8_meaning_match", "https://img.icons8.com/3d-fluency/96/brain.png")
		meaning_challenge.pressed.connect(func(): _start_meaning_match(target_user_id))
		content_box.add_child(meaning_challenge)
	var back := _make_button("بازگشت به رتبه‌بندی", PANEL_ALT, CREAM)
	back.pressed.connect(_return_from_public_profile)
	content_box.add_child(back)

func _return_from_public_profile() -> void:
	_navigate_back_to(public_profile_return_page)

func _add_profile_stat(parent: GridContainer, caption: String, value: String, accent: Color) -> void:
	var tile := _panel(accent)
	tile.custom_minimum_size = Vector2(0, 82)
	parent.add_child(tile)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.layout_direction = Control.LAYOUT_DIRECTION_RTL
	stack.add_theme_constant_override("separation", 3)
	tile.add_child(stack)
	var number := Label.new()
	var display_value := value.strip_edges()
	if display_value.ends_with(".0"):
		var integer_part := display_value.trim_suffix(".0")
		if integer_part.is_valid_int():
			display_value = integer_part
	number.text = display_value
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 21)
	number.add_theme_color_override("font_color", accent)
	stack.add_child(number)
	var caption_row := HBoxContainer.new()
	caption_row.alignment = BoxContainer.ALIGNMENT_CENTER
	caption_row.add_theme_constant_override("separation", 4)
	stack.add_child(caption_row)
	var icon_map := {
		"مرحله فعلی": ["icons8_profile_current_stage_fluency", "https://img.icons8.com/fluency/96/map.png"],
		"مراحل کامل‌شده": ["icons8_profile_completed_stages", "https://img.icons8.com/3d-fluency/96/checked-checkbox.png"],
		"واژه‌های پیدا‌شده": ["icons8_profile_words_found", "https://img.icons8.com/3d-fluency/96/book.png"],
		"موجودی سکه": ["icons8_profile_coins", "https://img.icons8.com/3d-fluency/96/coins.png"],
		"موجودی الماس": ["icons8_profile_diamonds_fluency", "https://img.icons8.com/fluency/96/diamond.png"],
		"برد دونفره": ["icons8_profile_duel_wins", "https://img.icons8.com/3d-fluency/96/trophy.png"],
		"باخت دونفره": ["icons8_profile_duel_losses", "https://img.icons8.com/3d-fluency/96/cancel.png"]
	}
	var icon_data: Array = icon_map.get(caption, ["icons8_profile_stat", "https://img.icons8.com/3d-fluency/96/statistics.png"])
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(20, 20)
	icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_row.add_child(icon)
	_set_icons8_texture_rect_icon(icon, str(icon_data[0]), str(icon_data[1]))
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", MUTED)
	caption_row.add_child(label)

func _save_profile_name() -> void:
	var new_name := profile_name_input.text.strip_edges()
	if new_name.length() < 2 or new_name.length() > 24:
		profile_status_label.text = "نام نمایشی باید بین ۲ تا ۲۴ نویسه باشد."
		profile_status_label.add_theme_color_override("font_color", RED)
		return
	if guest_mode:
		if new_name == display_name:
			profile_status_label.text = "این نام از قبل روی پروفایل ثبت شده است."
			profile_status_label.add_theme_color_override("font_color", MUTED)
			return
		if name_change_count >= 1:
			if diamonds < 1:
				profile_status_label.text = "برای تغییر دوباره نام، یک الماس لازم داری."
				profile_status_label.add_theme_color_override("font_color", RED)
				return
			diamonds -= 1
		name_change_count += 1
		if profile_rename_button != null:
			profile_rename_button.text = "تغییر نام · ۱ الماس"
		display_name = new_name
		_save()
		profile_status_label.text = "نام پروفایل ذخیره شد." if name_change_count == 1 else "نام تغییر کرد؛ یک الماس مصرف شد."
		profile_status_label.add_theme_color_override("font_color", GREEN)
		return
	var result: Dictionary = await CloudAccount.update_profile_name(new_name)
	if not result.get("ok", false):
		profile_status_label.text = str(result.get("error", "ذخیره نام انجام نشد."))
		profile_status_label.add_theme_color_override("font_color", RED)
		return
	_apply_cloud_profile(result.get("profile", {}))
	if profile_rename_button != null:
		profile_rename_button.text = "تغییر نام · ۱ الماس"
	profile_status_label.text = "نام پروفایل با موفقیت ذخیره شد." if int(result.get("diamonds_spent", 0)) == 0 else "نام تغییر کرد؛ یک الماس مصرف شد."
	profile_status_label.add_theme_color_override("font_color", GREEN)

func _open_level(index: int) -> void:
	if index < 0 or index >= levels.size():
		return
	_reconcile_completed_levels_with_progress()
	var stage_id := int(levels[index].get("id", index + 1))
	# Enforce completion at the entry point as well as in the stage-grid UI.
	# This prevents replay even if _open_level is triggered by another code path.
	if completed_levels.has(stage_id):
		_set_status("این مرحله را قبلاً با موفقیت تکمیل کرده‌ای.", GOLD)
		return
	var previous_stage_id := int(levels[index - 1].get("id", index)) if index > 0 else 0
	var is_unlocked := stage_id <= cloud_current_level or (index > 0 and completed_levels.has(previous_stage_id))
	if not is_unlocked:
		return
	level_index = index
	_save()
	_show_game()
	if _is_level_complete() and not completed_levels.has(stage_id):
		if guest_mode:
			_complete_guest_level()
		else:
			var completion: Dictionary = await CloudAccount.complete_level(stage_id)
			if completion.get("ok", false):
				_apply_cloud_profile(completion.get("profile", {}))
				_show_stage_complete(int(levels[level_index].get("reward", 0)))
			else:
				_set_status(str(completion.get("error", "ثبت مرحله انجام نشد.")), RED)

const CHAPTER_TITLES := [
	"باغ واژه‌ها",
	"بازار رازآلود",
	"کاروانسرای کلمات",
	"قله‌های دانایی",
	"کاخ گنج واژه‌ها",
	"دشت رازها",
	"بندر افق",
	"جنگل اسرار",
	"آسمان ستارگان",
	"قلعه زرین",
	"شهر آینه‌ها",
	"دروازه خورشید",
	"جزیره مرجان",
	"دره آبشارها",
	"کتابخانه کهن",
	"باغ انار",
	"سرزمین بادها",
	"کوهستان سپید",
	"دریای نیلگون",
	"رصدخانه ماه",
	"معبد آتش",
	"راه ابریشم",
	"شهر فیروزه",
	"دشت لاله‌ها",
	"غار بلور",
	"بیشه بلوط",
	"کاخ هزار پنجره",
	"ساحل صدف‌ها",
	"پلنگان کوهسار",
	"باغ نارنج",
	"سرزمین ابرها",
	"قلعه مه‌آلود",
	"دروازه زمان",
	"چشمه زمرد",
	"دریاچه نیلوفر",
	"بازار ادویه",
	"جاده ستاره‌ها",
	"باغ شاه‌توت",
	"جزیره آفتاب",
	"قصر بلورین",
	"دشت کهربا",
	"جنگل باران",
	"بندر مروارید",
	"کوه قاف",
	"شهر قصه‌ها",
	"سرای حکمت",
	"دره رنگین‌کمان",
	"باغ سروستان",
	"قله سپیده‌دم",
	"سرزمین گنج‌ها"
]

const CHAPTER_BACKGROUNDS := [
	"res://assets/backgrounds/chapter-garden.svg",
	"res://assets/backgrounds/chapter-bazaar.svg",
	"res://assets/backgrounds/chapter-caravanserai.svg",
	"res://assets/backgrounds/chapter-mountains.svg",
	"res://assets/backgrounds/chapter-palace.svg",
	"res://assets/backgrounds/chapter-dasht.svg",
	"res://assets/backgrounds/chapter-bandar.svg",
	"res://assets/backgrounds/chapter-jangal.svg",
	"res://assets/backgrounds/chapter-aseman.svg",
	"res://assets/backgrounds/chapter-ghale.svg"
]

func _chapter_title(level_number: int) -> String:
	var chapter_index := clampi(int((level_number - 1) / 20), 0, CHAPTER_TITLES.size() - 1)
	return CHAPTER_TITLES[chapter_index]

func _chapter_background_path(level_number: int) -> String:
	var chapter_index := clampi(int((level_number - 1) / 20), 0, CHAPTER_TITLES.size() - 1)
	return CHAPTER_BACKGROUNDS[chapter_index % CHAPTER_BACKGROUNDS.size()]

func _build_chapter_banner(level_number: int) -> Control:
	var banner := Control.new()
	banner.custom_minimum_size = Vector2(0, 116)
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.clip_contents = true
	var background := TextureRect.new()
	background.texture = load(_chapter_background_path(level_number))
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.08, 0.07, 0.34)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(shade)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	banner.add_child(row)
	var mascot := TextureRect.new()
	mascot.texture = load("res://assets/characters/mascot.svg")
	mascot.custom_minimum_size = Vector2(76, 76)
	mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mascot)
	mascot.pivot_offset = Vector2(38, 38)
	var mascot_tween := create_tween()
	mascot_tween.set_loops()
	mascot_tween.tween_property(mascot, "scale", Vector2(1.045, 1.045), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	mascot_tween.tween_property(mascot, "scale", Vector2.ONE, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var text_box := VBoxContainer.new()
	text_box.alignment = BoxContainer.ALIGNMENT_CENTER
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	var chapter := Label.new()
	chapter.text = _chapter_title(level_number)
	chapter.add_theme_font_size_override("font_size", 18)
	chapter.add_theme_color_override("font_color", GOLD)
	text_box.add_child(chapter)
	var line := Label.new()
	line.text = "هر واژه، یک قدم نزدیک‌تر به گنج"
	line.add_theme_font_size_override("font_size", 12)
	line.add_theme_color_override("font_color", CREAM)
	text_box.add_child(line)
	return banner

func _show_game() -> void:
	current_page = "game"
	_clear_content()
	if exit_button != null:
		exit_button.visible = true
		exit_button.text = "خروج مهمان" if guest_mode else "خروج از حساب"
	if profile_button != null:
		profile_button.visible = true
	coin_panel.visible = true
	if levels.is_empty():
		var error_label := Label.new()
		error_label.text = "داده مراحل بارگذاری نشد."
		content_box.add_child(error_label)
		return

	var data: Dictionary = levels[level_index]
	if duel_mode:
		data = {"id": duel_round_number, "title": "رقابت دونفره"}
	level_label = Label.new()
	level_label.text = ("رقابت %02d از ۱۰  ·  حریف: %s" % [duel_round_number, _player_name_with_badges(duel_opponent_profile)]) if duel_mode and not duel_opponent_profile.is_empty() else ("رقابت %02d از ۱۰" % duel_round_number if duel_mode else "مرحله %02d" % int(data.get("id", level_index + 1)))
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 25)
	level_label.add_theme_color_override("font_color", GOLD)
	content_box.add_child(level_label)

	subtitle_label = Label.new()
	subtitle_label.text = "اولین بازیکنی که ۱۰ مرحله را کامل کند، برنده است." if duel_mode else str(data.get("title", ""))
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_font_size_override("font_size", 13)
	subtitle_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(subtitle_label)
	var chapter_level := duel_round_number * 10 if duel_mode else int(data.get("id", level_index + 1))
	var game_banner := _build_chapter_banner(chapter_level)
	game_banner.custom_minimum_size = Vector2(0, 88)
	content_box.add_child(game_banner)

	var board_panel := _panel(Color("#8f7547"))
	board_panel.custom_minimum_size.y = 168
	content_box.add_child(board_panel)
	board_box = GridContainer.new()
	board_box.columns = 1
	board_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_box.add_theme_constant_override("h_separation", 9)
	board_box.add_theme_constant_override("v_separation", 9)
	board_panel.add_child(board_box)
	_render_board()

	var selection_panel := _panel(Color("#9a7738"))
	selection_panel.custom_minimum_size.y = 76
	content_box.add_child(selection_panel)
	selection_label = Label.new()
	selection_label.text = "حروف را با کشیدن انگشت به هم وصل کن"
	selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selection_label.add_theme_font_size_override("font_size", 19)
	selection_label.add_theme_color_override("font_color", GOLD)
	selection_panel.add_child(selection_label)

	letters_grid = Control.new()
	letters_grid.custom_minimum_size = Vector2(0, 248)
	letters_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(letters_grid)
	letters_grid.resized.connect(_layout_letters)
	_render_letters()

	status_label = Label.new()
	status_label.text = "از روی حروف بکش و یک واژه بساز."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(status_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	content_box.add_child(actions)
	hint_button = _make_button("راهنماها", Color("#765a31"), CREAM)
	hint_button.pressed.connect(_show_hint_menu)
	actions.add_child(hint_button)

	var map_button := _make_button("خروج از رقابت" if duel_mode else "بازگشت به نقشه مراحل", Color("#203e38"), CREAM)
	map_button.pressed.connect(_leave_duel_to_map if duel_mode else _show_map)
	if duel_mode and profile_button != null:
		profile_button.visible = false
	content_box.add_child(map_button)
	_update_controls()

func _init_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -7.0
	add_child(sfx_player)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -19.0
	music_player.bus = "Master"
	music_player.stream = _make_background_music()
	add_child(music_player)
	if sound_enabled:
		music_player.play()
	praise_player = AudioStreamPlayer.new()
	praise_player.name = "PraiseVoicePlayer"
	praise_player.bus = "Master"
	praise_player.volume_db = 0.0
	add_child(praise_player)
	praise_streams.clear()
	for voice_path in ["res://assets/audio/voice/praise_03.mp3"]:
		# Do not use FileAccess.file_exists() here: Android exports contain the
		# imported Godot resource, not necessarily the original source MP3 file.
		# ResourceLoader resolves the import remap and loads the packed resource.
		var voice_resource: Resource = ResourceLoader.load(voice_path)
		if voice_resource == null:
			push_error("[Baladi][Praise] ResourceLoader could not load: " + voice_path)
			continue
		var voice_stream := voice_resource as AudioStreamMP3
		if voice_stream != null and voice_stream.get_length() > 0.0:
			praise_streams.append(voice_stream)
			print("[Baladi][Praise] Imported MP3 ready: %s (%.2f sec)." % [voice_path, voice_stream.get_length()])
		else:
			push_error("[Baladi][Praise] Loaded resource is not a valid AudioStreamMP3: %s (type=%s)." % [voice_path, voice_resource.get_class()])
	if praise_streams.size() != 1:
		push_warning("[Baladi][Praise] Expected exactly 1 clip, loaded %d." % praise_streams.size())
	else:
		print("[Baladi][Praise] The single praise voice clip is ready.")

func _set_background_music_enabled(enabled: bool) -> void:
	if music_player == null or not is_instance_valid(music_player):
		return
	if enabled:
		if not music_player.playing:
			music_player.play()
	elif music_player.playing:
		music_player.stop()

func _make_background_music() -> AudioStreamWAV:
	# Original, gentle instrumental loop: warm sustained chords with a light pentatonic motif.
	var sample_rate := 16000
	var seconds := 12.0
	var total_samples := int(sample_rate * seconds)
	var pcm := PackedByteArray()
	pcm.resize(total_samples * 2)
	var chord_roots := [130.81, 110.0, 174.61, 146.83]
	var melody := [392.0, 440.0, 523.25, 440.0, 392.0, 329.63, 293.66, 329.63,
		349.23, 392.0, 440.0, 392.0, 329.63, 293.66, 261.63, 293.66]
	var beat_seconds := 0.5
	for sample_index in range(total_samples):
		var time := float(sample_index) / float(sample_rate)
		var bar_index := int(time / 3.0) % 4
		var chord_phase := fposmod(time, 3.0)
		var root: float = chord_roots[bar_index]
		var pad := sin(TAU * root * time) * 0.34
		pad += sin(TAU * root * 1.5 * time) * 0.13
		pad += sin(TAU * root * 2.0 * time) * 0.09
		pad += sin(TAU * root * 2.5 * time) * 0.045
		var beat_index := int(time / beat_seconds) % melody.size()
		var note_frequency: float = melody[beat_index]
		var note_phase := fposmod(time, beat_seconds)
		var attack := minf(1.0, note_phase / 0.035)
		var decay := exp(-note_phase * 3.2)
		var pluck := sin(TAU * note_frequency * time) * attack * decay * 0.22
		pluck += sin(TAU * note_frequency * 2.0 * time) * attack * decay * 0.045
		var bass := sin(TAU * root * 0.5 * time) * 0.10
		var edge_fade := minf(1.0, minf(time / 0.12, (seconds - time) / 0.12))
		var sample := clampf((pad + pluck + bass) * edge_fade * 0.48, -0.95, 0.95)
		pcm.encode_s16(sample_index * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total_samples
	return stream

func _play_sfx(kind: String) -> void:
	if sfx_player == null or not sound_enabled:
		return
	var notes: Array[float] = [520.0]
	match kind:
		"found":
			notes = [587.0, 740.0, 880.0]
		"bonus":
			notes = [740.0, 932.0, 1175.0]
		"complete":
			notes = [523.0, 659.0, 784.0, 1046.0]
		"select":
			notes = [620.0]
	sfx_player.stream = _make_chime(notes)
	sfx_player.play()

func _play_praise_voice() -> void:
	if not praise_enabled:
		print("[Baladi][Praise] Playback skipped: disabled in settings.")
		return
	if praise_player == null or not is_instance_valid(praise_player) or not praise_player.is_inside_tree():
		push_warning("[Baladi][Praise] Playback skipped: AudioStreamPlayer is not ready.")
		return
	if praise_streams.is_empty():
		push_error("[Baladi][Praise] Playback skipped: no voice clips were loaded.")
		return
	var candidates: Array[int] = []
	for i in range(praise_streams.size()):
		if i != last_praise_index:
			candidates.append(i)
	if candidates.is_empty():
		return
	var selected_index: int = candidates.pick_random()
	last_praise_index = selected_index
	praise_player.stop()
	praise_player.stream = praise_streams[selected_index]
	praise_player.play()
	print("[Baladi][Praise] Playing clip %d, stream length %.2f sec, bus=%s, volume_db=%.1f." % [selected_index + 1, praise_player.stream.get_length(), praise_player.bus, praise_player.volume_db])

func _make_chime(notes: Array[float]) -> AudioStreamWAV:
	var sample_rate := 22050
	var note_seconds := 0.075
	var samples_per_note := int(sample_rate * note_seconds)
	var pcm := PackedByteArray()
	pcm.resize(samples_per_note * notes.size() * 2)
	for note_index in range(notes.size()):
		for sample_index in range(samples_per_note):
			var progress := float(sample_index) / float(samples_per_note)
			var attack := minf(1.0, progress * 24.0)
			var release := minf(1.0, (1.0 - progress) * 8.0)
			var envelope := minf(attack, release)
			var time := float(sample_index) / float(sample_rate)
			var fundamental := sin(TAU * notes[note_index] * time)
			var harmonic := sin(TAU * notes[note_index] * 2.0 * time) * 0.18
			var sample := (fundamental + harmonic) * 0.22 * envelope
			pcm.encode_s16((note_index * samples_per_note + sample_index) * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	return stream

func _style_group_description_editor(field: TextEdit) -> void:
	field.add_theme_font_size_override("font_size", 14)
	field.add_theme_color_override("font_color", CREAM)
	field.add_theme_color_override("font_placeholder_color", Color("#8ca99d"))
	field.add_theme_color_override("caret_color", GOLD)
	field.add_theme_color_override("selection_color", Color("#4b8876", 0.55))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#0d2925")
	normal.border_color = Color("#345d50")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(15)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	field.add_theme_stylebox_override("normal", normal)
	var focus := normal.duplicate()
	focus.border_color = GOLD
	focus.set_border_width_all(2)
	field.add_theme_stylebox_override("focus", focus)

func _save_group_description(group_id: String, description: String) -> void:
	var clean_description := description.strip_edges()
	if clean_description.length() > 500:
		_set_status("توضیحات باشگاه حداکثر ۵۰۰ نویسه است.", RED)
		return
	var result: Dictionary = await CloudAccount.update_group_description(group_id, clean_description)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ذخیره توضیحات باشگاه انجام نشد.")), RED)
		return
	_set_status("توضیحات باشگاه با موفقیت ذخیره شد.", GREEN)
	_show_group_chat_info(group_id)

func _style_input(field: LineEdit) -> void:
	field.custom_minimum_size.y = maxf(field.custom_minimum_size.y, 52.0)
	field.add_theme_font_size_override("font_size", 15)
	field.add_theme_color_override("font_color", CREAM)
	field.add_theme_color_override("font_placeholder_color", Color("#8ca99d"))
	field.add_theme_color_override("caret_color", GOLD)
	field.add_theme_color_override("selection_color", Color("#4b8876", 0.55))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#0d2925")
	normal.border_color = Color("#345d50")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(15)
	normal.content_margin_left = 15
	normal.content_margin_right = 15
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	field.add_theme_stylebox_override("normal", normal)
	var focus := normal.duplicate()
	focus.border_color = GOLD
	focus.set_border_width_all(2)
	focus.shadow_color = Color(0.93, 0.78, 0.47, 0.16)
	focus.shadow_size = 5
	field.add_theme_stylebox_override("focus", focus)

func _panel(border_color: Color = Color("#31594d")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#112f2a")
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(20)
	style.shadow_color = Color(0, 0, 0, 0.30)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 13
	style.content_margin_bottom = 13
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_button(label_text: String, color: Color, text_color: Color) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_focus_color", text_color)
	button.add_theme_color_override("icon_normal_color", text_color)
	button.add_theme_color_override("icon_hover_color", text_color)
	button.add_theme_color_override("icon_pressed_color", text_color)
	button.add_theme_constant_override("outline_size", 0)
	button.clip_text = true
	var normal := StyleBoxFlat.new()
	normal.bg_color = color
	normal.border_color = color.lightened(0.16)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(15)
	normal.shadow_color = Color(0, 0, 0, 0.22)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 3)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.10)
	hover.border_color = color.lightened(0.24)
	hover.shadow_size = 7
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.10)
	pressed.shadow_size = 1
	pressed.shadow_offset = Vector2(0, 1)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#263d37")
	disabled.border_color = Color("#344e45")
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := normal.duplicate()
	focus.border_color = GOLD
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	return button

func _render_board() -> void:
	for child in board_box.get_children():
		child.queue_free()
	var answers: Array = levels[level_index].get("answers", [])
	var words: Array = _words_for_current_level()
	if duel_mode:
		answers = []
		for _i in range(duel_answer_count):
			answers.append("")

	var journal := VBoxContainer.new()
	journal.add_theme_constant_override("separation", 9)
	board_box.add_child(journal)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	journal.add_child(header)
	var title := Label.new()
	title.text = "واژه‌های رقابت" if duel_mode else "دفتر واژه‌ها"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var progress_percent := int(round(float(words.size()) / float(maxi(1, answers.size())) * 100.0))
	var progress := Label.new()
	progress.text = "%d از %d واژه  ·  %d٪" % [words.size(), answers.size(), progress_percent]
	progress.add_theme_font_size_override("font_size", 13)
	progress.add_theme_color_override("font_color", GOLD if progress_percent >= 100 else MUTED)
	header.add_child(progress)

	var progress_bar := ProgressBar.new()
	progress_bar.min_value = 0
	progress_bar.max_value = max(1, answers.size())
	progress_bar.value = 0
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(298, 10)
	progress_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var progress_center := CenterContainer.new()
	progress_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_center.add_child(progress_bar)
	var progress_track := StyleBoxFlat.new()
	progress_track.bg_color = Color("#0b211f")
	progress_track.set_corner_radius_all(6)
	progress_bar.add_theme_stylebox_override("background", progress_track)
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = Color("#d2ad62") if progress_percent >= 100 else Color("#55b99b")
	progress_fill.set_corner_radius_all(6)
	progress_bar.add_theme_stylebox_override("fill", progress_fill)
	journal.add_child(progress_center)
	if words.size() > 0:
		var progress_tween := create_tween()
		progress_tween.tween_property(progress_bar, "value", words.size(), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if duel_mode:
		var duel_note := Label.new()
		duel_note.text = "واژه‌های پیدا‌شده در رقابت در این بخش نمایش داده می‌شوند."
		duel_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		duel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		duel_note.add_theme_font_size_override("font_size", 13)
		duel_note.add_theme_color_override("font_color", MUTED)
		journal.add_child(duel_note)
		if words.is_empty():
			duel_note.text = "هنوز واژه‌ای در این رقابت پیدا نکرده‌ای."
			return
		for duel_word in words:
			var duel_word_label := Label.new()
			duel_word_label.text = "✦  " + str(duel_word)
			duel_word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			duel_word_label.add_theme_font_size_override("font_size", 17)
			duel_word_label.add_theme_color_override("font_color", CREAM)
			journal.add_child(duel_word_label)
		return

	var answer_center := CenterContainer.new()
	answer_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal.add_child(answer_center)
	var answer_grid := GridContainer.new()
	answer_grid.columns = 2
	answer_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	answer_grid.add_theme_constant_override("h_separation", 8)
	answer_grid.add_theme_constant_override("v_separation", 8)
	answer_center.add_child(answer_grid)

	for answer_index in range(answers.size()):
		var answer := str(answers[answer_index])
		var is_found := words.has(answer)
		var slot := PanelContainer.new()
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color("#1d5145") if is_found else Color("#142f2b")
		slot_style.border_color = Color("#c5a35e") if is_found else Color("#42665b")
		slot_style.set_border_width_all(1)
		slot_style.set_corner_radius_all(13)
		slot_style.content_margin_left = 8
		slot_style.content_margin_right = 8
		slot_style.content_margin_top = 8
		slot_style.content_margin_bottom = 8
		slot.add_theme_stylebox_override("panel", slot_style)
		slot.custom_minimum_size.x = 145

		var slot_box := VBoxContainer.new()
		slot_box.add_theme_constant_override("separation", 5)
		slot.add_child(slot_box)

		var slot_title := Label.new()
		slot_title.text = "واژه %d  ·  %d حرفی" % [answer_index + 1, answer.length()]
		slot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_title.add_theme_font_size_override("font_size", 12)
		slot_title.add_theme_color_override("font_color", GOLD if is_found else MUTED)
		slot_box.add_child(slot_title)

		var slot_answer := Label.new()
		if is_found:
			slot_answer.text = answer
		else:
			var blanks := PackedStringArray()
			for _letter_index in range(answer.length()):
				blanks.append("□")
			slot_answer.text = "  ".join(blanks)
		slot_answer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_answer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_answer.add_theme_font_size_override("font_size", 19)
		slot_answer.add_theme_color_override("font_color", CREAM if is_found else Color("#8da69a"))
		slot_box.add_child(slot_answer)
		answer_grid.add_child(slot)
		if is_found and answer == board_word_animation_target:
			call_deferred("_animate_answer_slot", slot, slot_style, slot_answer)
	board_word_animation_target = ""

func _animate_answer_slot(slot: PanelContainer, slot_style: StyleBoxFlat, answer_label: Label) -> void:
	if not is_instance_valid(slot) or not is_instance_valid(answer_label):
		return
	slot.pivot_offset = slot.size * 0.5
	slot.scale = Vector2(0.82, 0.82)
	slot.modulate.a = 0.55
	answer_label.pivot_offset = answer_label.size * 0.5
	answer_label.scale = Vector2(0.72, 0.72)
	var pop := create_tween()
	pop.set_parallel(true)
	pop.tween_property(slot, "scale", Vector2.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(slot, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pop.tween_property(answer_label, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(slot_style, "border_color", Color("#fff0ad"), 0.18)
	pop.chain().tween_property(slot_style, "border_color", Color("#c5a35e"), 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in range(3):
		var sparkle := Label.new()
		sparkle.text = "✦"
		sparkle.add_theme_font_size_override("font_size", 17 if i == 1 else 13)
		sparkle.add_theme_color_override("font_color", Color("#ffe7a0"))
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(sparkle)
		sparkle.position = Vector2(slot.size.x * (0.25 + float(i) * 0.25), 5.0)
		sparkle.pivot_offset = Vector2(8, 8)
		sparkle.scale = Vector2(0.25, 0.25)
		sparkle.modulate.a = 0.0
		var sparkle_tween := create_tween()
		sparkle_tween.set_parallel(true)
		sparkle_tween.tween_property(sparkle, "position:y", -13.0 - float(i % 2) * 7.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		sparkle_tween.tween_property(sparkle, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sparkle_tween.tween_property(sparkle, "modulate:a", 1.0, 0.12)
		sparkle_tween.tween_property(sparkle, "rotation", 0.45 if i % 2 == 0 else -0.45, 0.42)
		sparkle_tween.chain().tween_property(sparkle, "modulate:a", 0.0, 0.22)
		sparkle_tween.finished.connect(sparkle.queue_free)

func _render_letters() -> void:
	for child in letters_grid.get_children():
		child.queue_free()
	letter_buttons.clear()
	selected_indices.clear()
	selected_word = ""

	var tray := TextureRect.new()
	tray.texture = load("res://assets/backgrounds/letter-wheel.svg")
	tray.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tray.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tray.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letters_grid.add_child(tray)

	var letters: Array = _current_letters()
	for i in range(letters.size()):
		var button := _make_button(str(letters[i]), PANEL_ALT, CREAM)
		button.custom_minimum_size = Vector2(58, 58)
		button.size = Vector2(58, 58)
		button.add_theme_font_size_override("font_size", 25)
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.pivot_offset = Vector2(29, 29)
		var circle_style := StyleBoxFlat.new()
		circle_style.bg_color = Color("#205247")
		circle_style.border_color = Color("#d4b46f")
		circle_style.set_border_width_all(2)
		circle_style.set_corner_radius_all(34)
		circle_style.shadow_color = Color(0, 0, 0, 0.28)
		circle_style.shadow_size = 5
		circle_style.shadow_offset = Vector2(0, 3)
		button.add_theme_stylebox_override("normal", circle_style)
		var hover_style := circle_style.duplicate()
		hover_style.bg_color = Color("#2c6b5b")
		hover_style.border_color = Color("#f0d99d")
		button.add_theme_stylebox_override("hover", hover_style)
		var pressed_style := circle_style.duplicate()
		pressed_style.bg_color = Color("#94743d")
		pressed_style.border_color = Color("#ffe4a5")
		button.add_theme_stylebox_override("pressed", pressed_style)
		var focus_style := circle_style.duplicate()
		focus_style.border_color = GOLD
		focus_style.set_border_width_all(3)
		button.add_theme_stylebox_override("focus", focus_style)
		letters_grid.add_child(button)
		letter_buttons.append(button)
	call_deferred("_layout_letters")
	_update_selection_label()

func _layout_letters() -> void:
	if letters_grid == null or not is_instance_valid(letters_grid) or letter_buttons.is_empty():
		return
	var center := letters_grid.size * 0.5
	var count := letter_buttons.size()
	var button_size := clampf(minf(letters_grid.size.x * 0.19, letters_grid.size.y * 0.25), 50.0, 62.0)
	var radius := minf(letters_grid.size.x * 0.34, letters_grid.size.y * 0.34)
	radius = maxf(0.0, radius)
	for i in range(count):
		var angle := -PI * 0.5 + TAU * float(i) / float(count)
		var target := center + Vector2(cos(angle), sin(angle)) * radius
		var button := letter_buttons[i]
		button.size = Vector2(button_size, button_size)
		button.custom_minimum_size = Vector2(button_size, button_size)
		button.pivot_offset = Vector2(button_size * 0.5, button_size * 0.5)
		button.position = target - button.size * 0.5

func _words_for_current_level() -> Array:
	if duel_mode:
		return duel_found_words
	var key := str(int(levels[level_index].get("id", level_index + 1)))
	var value = level_solved.get(key, [])
	return value if value is Array else []

func _bonus_words_for_current_level() -> Array:
	if duel_mode:
		return []
	var key := str(int(levels[level_index].get("id", level_index + 1)))
	var value = level_bonus_found.get(key, [])
	return value if value is Array else []

func _letter_at(point: Vector2) -> int:
	for i in range(letter_buttons.size()):
		var button := letter_buttons[i]
		if is_instance_valid(button) and button.get_global_rect().has_point(point):
			return i
	return -1

func _begin_trace(point: Vector2, pointer_id: int = -1) -> void:
	var index := _letter_at(point)
	if index < 0:
		return
	is_dragging = true
	active_pointer = pointer_id
	trace_line.clear_points()
	trace_line.visible = true
	_add_trace_letter(index)
	trace_line.add_point(point)

func _continue_trace(point: Vector2) -> void:
	if not is_dragging:
		return
	var index := _letter_at(point)
	if index >= 0 and (selected_indices.is_empty() or selected_indices[-1] != index):
		_add_trace_letter(index)
	var trace_points: Array[Vector2] = []
	for selected_index in selected_indices:
		var rect := letter_buttons[selected_index].get_global_rect()
		trace_points.append(rect.get_center())
	trace_points.append(point)
	var curve := Curve2D.new()
	for i in range(trace_points.size()):
		var previous := trace_points[max(0, i - 1)]
		var following := trace_points[min(trace_points.size() - 1, i + 1)]
		var tangent := (following - previous) * 0.24
		curve.add_point(trace_points[i], -tangent, tangent)
	trace_line.points = curve.get_baked_points()

func _add_trace_letter(index: int) -> void:
	if index < 0 or index >= letter_buttons.size() or selected_indices.has(index):
		return
	selected_indices.append(index)
	var letters: Array = _current_letters()
	selected_word += str(letters[index])
	var button := letter_buttons[index]
	_style_letter_state(button, true)
	_play_sfx("select")
	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2(1.16, 1.16), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_update_selection_label()
	_update_controls()

func _style_letter_state(button: Button, selected: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#94743d") if selected else Color("#205247")
	style.border_color = Color("#ffe3a0") if selected else Color("#d4b46f")
	style.set_border_width_all(3 if selected else 2)
	style.set_corner_radius_all(34)
	style.shadow_color = Color(0.88, 0.68, 0.30, 0.34) if selected else Color(0, 0, 0, 0.28)
	style.shadow_size = 9 if selected else 5
	style.shadow_offset = Vector2(0, 4 if selected else 3)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_color_override("font_color", Color("#fff1c8") if selected else CREAM)
	button.add_theme_color_override("font_hover_color", Color("#fff1c8"))
	button.scale = Vector2(1.08, 1.08) if selected else Vector2.ONE

func _finish_trace() -> void:
	if not is_dragging:
		return
	is_dragging = false
	active_pointer = -1
	trace_line.visible = false
	trace_line.clear_points()
	if not selected_word.is_empty():
		_submit_word()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_BACK):
		call_deferred("_handle_back_request")
		get_viewport().set_input_as_handled()
		return

	# Allow vertical touch-drag scrolling from every child control, not only empty background.
	# Keep custom drag interactions (letter tracing and avatar cropping) in control.
	if current_page != "avatar_crop":
		if event is InputEventScreenTouch:
			if event.pressed:
				# Resolve only the three scroll views owned by the active UI. Walking the
				# entire scene tree for every touch made Release input unnecessarily costly.
				page_touch_scroll = null
				if is_instance_valid(sticker_picker_scroll) and sticker_picker_scroll.is_visible_in_tree() and sticker_picker_scroll.get_global_rect().has_point(event.position):
					page_touch_scroll = sticker_picker_scroll
				elif is_instance_valid(chat_scroll_container) and chat_scroll_container.is_visible_in_tree() and chat_scroll_container.get_global_rect().has_point(event.position):
					page_touch_scroll = chat_scroll_container
				elif is_instance_valid(page_content_scroll) and page_content_scroll.is_visible_in_tree() and page_content_scroll.get_global_rect().has_point(event.position):
					page_touch_scroll = page_content_scroll
				page_touch_active = page_touch_scroll != null
				page_touch_scrolling = false
				page_touch_start = event.position
				page_touch_scroll_start = page_touch_scroll.scroll_vertical if page_touch_active else 0
				if page_touch_active and letters_grid != null and is_instance_valid(letters_grid) and _letter_at(event.position) >= 0:
					page_touch_active = false
					page_touch_scroll = null
			else:
				if page_touch_scrolling:
					get_viewport().set_input_as_handled()
				page_touch_active = false
				page_touch_scrolling = false
				page_touch_scroll = null
		elif event is InputEventScreenDrag and page_touch_active and page_touch_scroll != null and is_instance_valid(page_touch_scroll):
			var drag: Vector2 = event.position - page_touch_start
			if not page_touch_scrolling and absf(drag.y) >= 6.0 and absf(drag.y) > absf(drag.x) * 1.05:
				page_touch_scrolling = true
			if page_touch_scrolling:
				var scroll_bar := page_touch_scroll.get_v_scroll_bar()
				var max_scroll := maxi(0, int(scroll_bar.max_value))
				# Amplify finger movement so long stage lists scroll faster with less effort.
				var scroll_distance := int(round(drag.y * 1.55))
				page_touch_scroll.scroll_vertical = clampi(page_touch_scroll_start - scroll_distance, 0, max_scroll)
				get_viewport().set_input_as_handled()
				return

	if letters_grid == null or not is_instance_valid(letters_grid):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_trace(event.position)
		else:
			_finish_trace()
	elif event is InputEventMouseMotion and is_dragging:
		_continue_trace(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		_begin_trace(event.position)
	elif event is InputEventScreenDrag and is_dragging:
		_continue_trace(event.position)
	elif event is InputEventScreenTouch and not event.pressed:
		_finish_trace()

func _update_selection_label() -> void:
	if selection_label == null or not is_instance_valid(selection_label):
		return
	selection_label.text = selected_word if not selected_word.is_empty() else "حروف را با کشیدن انگشت به هم وصل کن"

func _clear_selection() -> void:
	is_dragging = false
	active_pointer = -1
	trace_line.visible = false
	trace_line.clear_points()
	for index in selected_indices:
		if index < letter_buttons.size() and is_instance_valid(letter_buttons[index]):
			_style_letter_state(letter_buttons[index], false)
	selected_indices.clear()
	selected_word = ""
	_update_selection_label()
	_update_controls()

func _normalize_word(value: String) -> String:
	var result := value.strip_edges().replace("ي", "ی").replace("ك", "ک")
	result = result.replace("‌", "").replace("ـ", "")
	return result

func _submit_word() -> void:
	if selected_word.is_empty():
		return
	var candidate := _normalize_word(selected_word)
	if duel_mode:
		# Clear the highlighted letters immediately while the server validates the word.
		if duel_submission_pending:
			_clear_selection()
			_set_status("واژه قبلی هنوز در حال بررسی است؛ لحظه‌ای صبر کن.", GOLD)
			return
		var submitted_match_id := duel_match_id
		var submitted_round := duel_round_number
		duel_submission_pending = true
		_clear_selection()
		_set_status("در حال بررسی واژه...", GOLD)
		var duel_result: Dictionary = await CloudAccount.submit_duel_word(submitted_match_id, candidate)
		if duel_match_id == submitted_match_id and duel_round_number == submitted_round:
			duel_submission_pending = false
		if not duel_mode or duel_match_id != submitted_match_id or duel_round_number != submitted_round:
			return
		if not duel_result.get("ok", false):
			_set_status(str(duel_result.get("error", "بررسی واژه در مسابقه انجام نشد.")), RED)
		else:
			var duel_data: Dictionary = duel_result.get("result", {})
			var returned_profile: Dictionary = duel_result.get("profile", {})
			if not returned_profile.is_empty():
				_apply_cloud_profile(returned_profile)
			if not duel_data.get("correct", false):
				_set_status("این واژه پاسخ این مرحله نیست.", RED)
			elif duel_data.get("already_found", false):
				_set_status("این واژه را قبلاً پیدا کرده‌ای.", GOLD)
			elif duel_data.get("match_complete", false):
				_play_praise_voice()
				_play_sfx("complete")
				_show_duel_result(_duel_winner_id(duel_data), int(duel_data.get("elapsed_ms", 0)))
			elif duel_data.get("round_complete", false):
				_play_praise_voice()
				_play_sfx("complete")
				await _refresh_duel_round()
			else:
				_play_praise_voice()
				var server_words: Array = duel_data.get("found_words", [])
				for found_word in server_words:
					if not duel_found_words.has(found_word):
						duel_found_words.append(found_word)
				if not duel_found_words.has(candidate):
					duel_found_words.append(candidate)
				_play_sfx("found")
				_set_status("واژه پیدا شد! ادامه بده.", GREEN)
				_render_board()
		return
	var stage_id := int(levels[level_index].get("id", level_index + 1))
	var answers: Array = levels[level_index].get("answers", [])
	var matched := ""
	for answer in answers:
		if _normalize_word(str(answer)) == candidate:
			matched = str(answer)
			break

	if not matched.is_empty():
		if _words_for_current_level().has(matched):
			_set_status("این واژه را قبلاً پیدا کرده‌ای.", GOLD)
		elif guest_mode:
			var guest_words := _words_for_current_level()
			guest_words.append(matched)
			level_solved[str(stage_id)] = guest_words
			coins += 3
			_add_local_experience(5)
			_spawn_floating_text("+5 XP", GOLD)
			_play_praise_voice()
			_play_sfx("found")
			_animate_coin_reward(3)
			if _is_level_complete():
				_complete_guest_level()
			else:
				_set_status("آفرین! واژه پیدا شد و ۳ سکه گرفتی.", GREEN)
				board_word_animation_target = matched
				_render_board()
		else:
			# Show the found word immediately. Cloud persistence runs in the background.
			var member_words := _words_for_current_level()
			member_words.append(matched)
			level_solved[str(stage_id)] = member_words
			pending_word_syncs += 1
			_play_praise_voice()
			_play_sfx("found")
			_clear_selection()
			board_word_animation_target = matched
			_render_board()
			_save()
			_set_status("آفرین! واژه پیدا شد.", GREEN)
			_sync_found_word(matched, stage_id)
			return
	else:
		# Give immediate feedback for a non-answer. Bonus-word validation must never
		# keep the selected letters on screen while waiting for the network.
		_set_status("این واژه پاسخ این مرحله نیست.", RED)
		_clear_selection()
		_update_controls()
		_check_bonus_word(candidate, stage_id)
		return
	_clear_selection()
	_update_controls()

func _check_bonus_word(candidate: String, stage_id: int) -> void:
	if guest_mode:
		if not bonus_word_set.has(candidate):
			_set_status("این واژه در واژه‌نامهٔ جایزه‌ای ثبت نشده است.", RED)
			return
		var guest_bonus_words := _bonus_words_for_current_level()
		if guest_bonus_words.has(candidate):
			_set_status("این واژه را قبلاً پیدا کرده‌ای؛ پاداش آن قبلاً پرداخت شده است.", GOLD)
			return
		guest_bonus_words.append(candidate)
		level_bonus_found[str(stage_id)] = guest_bonus_words
		coins += 7
		_add_local_experience(5)
		_animate_coin_reward(7)
		_spawn_floating_text("+5 XP", GOLD)
		_show_bonus_word_feedback(candidate)
		_save()
		return
	var bonus_result: Dictionary = await CloudAccount.record_word_found(candidate, stage_id)
	if not bonus_result.get("ok", false):
		# The immediate invalid-word feedback has already been shown. Only surface
		# a server error if it is a real connection/validation failure.
		_set_status(str(bonus_result.get("error", "بررسی واژه جایزه‌ای انجام نشد.")), RED)
		return
	if bonus_result.get("already_found", false):
		_set_status("این واژه را قبلاً پیدا کرده‌ای؛ پاداش آن قبلاً پرداخت شده است.", GOLD)
		var existing_bonus := _bonus_words_for_current_level()
		if not existing_bonus.has(candidate):
			existing_bonus.append(candidate)
			level_bonus_found[str(stage_id)] = existing_bonus
	else:
		_apply_cloud_profile(bonus_result.get("profile", {}))
		var member_bonus := _bonus_words_for_current_level()
		member_bonus.append(candidate)
		level_bonus_found[str(stage_id)] = member_bonus
		var bonus_coins := int(bonus_result.get("coins_awarded", 7))
		if bonus_coins > 0:
			_play_sfx("bonus")
			_animate_coin_reward(bonus_coins)
		var bonus_xp := int(bonus_result.get("xp_awarded", 0))
		if bonus_xp > 0 and current_page == "game":
			_spawn_floating_text("+%d XP" % bonus_xp, GOLD)
		_show_bonus_word_feedback(candidate)
		_save()

func _sync_found_word(word: String, stage_id: int) -> void:
	var word_result: Dictionary = await CloudAccount.record_word_found(word, stage_id)
	pending_word_syncs = maxi(0, pending_word_syncs - 1)
	if not word_result.get("ok", false):
		var words = level_solved.get(str(stage_id), [])
		if words is Array and words.has(word):
			words.erase(word)
			level_solved[str(stage_id)] = words
			if current_page == "game" and not levels.is_empty() and int(levels[level_index].get("id", level_index + 1)) == stage_id:
				_render_board()
		_save()
		_set_status(str(word_result.get("error", "ثبت واژه در حساب انجام نشد؛ دوباره تلاش کن.")), RED)
		return
	if word_result.get("already_found", false):
		_set_status("این واژه قبلاً در حسابت ثبت شده است.", GOLD)
	else:
		_apply_cloud_profile(word_result.get("profile", {}))
		var awarded := int(word_result.get("coins_awarded", 3))
		if awarded > 0:
			_animate_coin_reward(awarded)
		var awarded_xp := int(word_result.get("xp_awarded", 0))
		if awarded_xp > 0 and current_page == "game":
			_spawn_floating_text("+%d XP" % awarded_xp, GOLD)
	_save()
	if pending_word_syncs == 0 and current_page == "game" and not duel_mode and not levels.is_empty() and int(levels[level_index].get("id", level_index + 1)) == stage_id and _is_level_complete():
		var completion: Dictionary = await CloudAccount.complete_level(stage_id)
		if completion.get("ok", false):
			_apply_cloud_profile(completion.get("profile", {}))
			var completion_xp := int(completion.get("xp_awarded", 0))
			if completion_xp > 0:
				_spawn_floating_text("+%d XP برای تکمیل مرحله" % completion_xp, GOLD)
			_show_stage_complete(int(levels[level_index].get("reward", 0)))
		else:
			_set_status(str(completion.get("error", "ثبت تکمیل مرحله انجام نشد.")), RED)
			_render_board()

func _complete_guest_level() -> void:
	var stage_id := int(levels[level_index].get("id", level_index + 1))
	if completed_levels.has(stage_id):
		return
	completed_levels.append(stage_id)
	levels_completed_count = maxi(levels_completed_count, completed_levels.size())
	var reward := int(levels[level_index].get("reward", 0))
	coins += reward
	_add_local_experience(20)
	_spawn_floating_text("+20 XP برای تکمیل مرحله", GOLD)
	cloud_current_level = stage_id + 1
	if stage_id % 20 == 0:
		diamonds += 1
		_spawn_floating_text("یک الماس برای عبور از فصل دریافت کردی!", GOLD)
	_save()
	_show_stage_complete(reward)

func _show_bonus_word_feedback(word: String) -> void:
	_set_status("«%s» واژه فارسی معتبری است، اما پاسخ اصلی این مرحله نیست؛ ۷ سکه هدیه گرفتی!" % word, GOLD)

func _spawn_floating_text(message: String, color: Color) -> void:
	var popup := Label.new()
	popup.text = message
	popup.add_theme_font_size_override("font_size", 19)
	popup.add_theme_color_override("font_color", color)
	popup.add_theme_color_override("font_shadow_color", Color("#071613"))
	popup.add_theme_constant_override("shadow_offset_x", 1)
	popup.add_theme_constant_override("shadow_offset_y", 2)
	popup.z_index = 100
	popup.position = Vector2(size.x * 0.5 - 100, size.y * 0.58)
	popup.size = Vector2(200, 38)
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(popup)
	popup.scale = Vector2(0.65, 0.65)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 78, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.85).set_delay(0.22)
	tween.chain().tween_callback(popup.queue_free)

func _animate_coin_reward(amount: int) -> void:
	if amount == 0:
		return
	var display_text := "+%d سکه" % amount if amount > 0 else "−%d سکه" % abs(amount)
	var popup := HBoxContainer.new()
	popup.alignment = BoxContainer.ALIGNMENT_CENTER
	popup.add_theme_constant_override("separation", 6)
	popup.custom_minimum_size = Vector2(150, 42)
	popup.size = Vector2(150, 42)
	popup.z_index = 230
	var popup_icon := TextureRect.new()
	popup_icon.texture = load("res://assets/icons/coin.svg")
	popup_icon.custom_minimum_size = Vector2(30, 30)
	popup_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	popup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	popup.add_child(popup_icon)
	var popup_label := Label.new()
	popup_label.text = display_text
	popup_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	popup_label.add_theme_font_size_override("font_size", 20)
	popup_label.add_theme_color_override("font_color", GOLD if amount > 0 else RED)
	popup.add_child(popup_label)
	add_child(popup)
	var center_position := Vector2(size.x * 0.5 - 75, size.y * 0.56)
	var coin_position := center_position
	if coin_label != null and is_instance_valid(coin_label):
		coin_position = coin_label.get_global_rect().get_center() - Vector2(75, 21)
	popup.position = center_position if amount > 0 else coin_position
	popup.scale = Vector2(0.72, 0.72)
	if coin_label != null and is_instance_valid(coin_label):
		coin_label.text = "%d" % coins
		var pulse := create_tween()
		pulse.tween_property(coin_label, "scale", Vector2(1.28, 1.28), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pulse.tween_property(coin_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var target_position := coin_position if amount > 0 else center_position
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position", target_position, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(popup, "scale", Vector2(0.48, 0.48), 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(popup, "modulate:a", 0.0, 0.68).set_delay(0.18)
	tween.chain().tween_callback(popup.queue_free)

func _show_stage_complete(reward: int) -> void:
	_play_sfx("complete")
	_animate_coin_reward(reward)
	var overlay := ColorRect.new()
	overlay.color = Color("#061512")
	overlay.modulate.a = 0.0
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 200
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := _panel(GOLD)
	card.custom_minimum_size = Vector2(310, 270)
	center.add_child(card)
	card.scale = Vector2(0.72, 0.72)
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 14)
	card.add_child(body)
	var chest_art := TextureRect.new()
	chest_art.texture = load("res://assets/rewards/treasure-chest.svg")
	chest_art.custom_minimum_size = Vector2(118, 78)
	chest_art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chest_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chest_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(chest_art)
	chest_art.pivot_offset = Vector2(59, 39)
	chest_art.scale = Vector2(0.72, 0.72)
	var chest_tween := create_tween()
	chest_tween.tween_property(chest_art, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var title := Label.new()
	title.text = "مرحله با موفقیت کامل شد!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", GOLD)
	body.add_child(title)
	var reward_row := HBoxContainer.new()
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_row.add_theme_constant_override("separation", 8)
	var reward_icon := TextureRect.new()
	reward_icon.texture = load("res://assets/icons/coin.svg")
	reward_icon.custom_minimum_size = Vector2(32, 32)
	reward_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	reward_row.add_child(reward_icon)
	var reward_label := Label.new()
	reward_label.text = "+%d سکه پاداش" % reward
	reward_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reward_label.add_theme_font_size_override("font_size", 21)
	reward_label.add_theme_color_override("font_color", CREAM)
	reward_row.add_child(reward_label)
	body.add_child(reward_row)
	var completed_stage_id := int(levels[level_index].get("id", level_index + 1)) if not duel_mode else 0
	if not duel_mode and completed_stage_id > 0 and completed_stage_id % 20 == 0:
		var diamond_reward_row := HBoxContainer.new()
		diamond_reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
		diamond_reward_row.add_theme_constant_override("separation", 7)
		var diamond_art := TextureRect.new()
		diamond_art.texture = load("res://assets/icons/diamond.svg")
		diamond_art.custom_minimum_size = Vector2(30, 30)
		diamond_art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		diamond_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		diamond_reward_row.add_child(diamond_art)
		var diamond_reward_label := Label.new()
		diamond_reward_label.text = "+۱ الماس · پاداش تکمیل فصل"
		diamond_reward_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		diamond_reward_label.add_theme_font_size_override("font_size", 17)
		diamond_reward_label.add_theme_color_override("font_color", TEAL)
		diamond_reward_row.add_child(diamond_reward_label)
		body.add_child(diamond_reward_row)
	var next_button := _make_button("رفتن به مرحله بعد", Color("#287c68"), CREAM)
	next_button.disabled = cloud_current_level > levels.size()
	next_button.pressed.connect(func():
		overlay.queue_free()
		if level_index + 1 < levels.size():
			_open_level(level_index + 1)
		else:
			_show_map()
	)
	body.add_child(next_button)
	var map_button := _make_button("مشاهده نقشه مراحل", Color("#294c43"), GOLD)
	map_button.pressed.connect(func():
		overlay.queue_free()
		_show_map()
	)
	body.add_child(map_button)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(overlay, "modulate:a", 0.82, 0.22)
	tween.tween_property(card, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _set_status(message: String, color: Color) -> void:
	if status_label != null and is_instance_valid(status_label):
		status_label.text = message
		status_label.add_theme_color_override("font_color", color)
		status_label.pivot_offset = status_label.size * 0.5
		var feedback := create_tween()
		if color == RED:
			var base_position := status_label.position
			feedback.tween_property(status_label, "position:x", base_position.x - 7.0, 0.045)
			feedback.tween_property(status_label, "position:x", base_position.x + 7.0, 0.045)
			feedback.tween_property(status_label, "position:x", base_position.x - 4.0, 0.04)
			feedback.tween_property(status_label, "position:x", base_position.x, 0.05)
			feedback.parallel().tween_property(status_label, "scale", Vector2(1.025, 1.025), 0.10)
			feedback.tween_property(status_label, "scale", Vector2.ONE, 0.12)
		elif color == GREEN:
			feedback.tween_property(status_label, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			feedback.tween_property(status_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _is_level_complete() -> bool:
	if duel_mode:
		return duel_answer_count > 0 and duel_found_words.size() >= duel_answer_count
	if levels.is_empty():
		return false
	var answers: Array = levels[level_index].get("answers", [])
	var words := _words_for_current_level()
	for answer in answers:
		if not words.has(str(answer)):
			return false
	return true

func _show_hint_menu() -> void:
	if hint_button == null or not is_instance_valid(hint_button):
		return
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.04, 0.035, 0.78)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 180
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 18
	center.offset_right = -18
	overlay.add_child(center)
	var card := _panel(GOLD)
	card.custom_minimum_size = Vector2(300, 0)
	center.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	card.add_child(stack)
	var heading := Label.new()
	heading.text = "راهنمای ماجراجویی"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 21)
	heading.add_theme_color_override("font_color", GOLD)
	stack.add_child(heading)
	var note := Label.new()
	note.text = "راهنمایی را انتخاب کن؛ فقط در صورت امکان اجرا، سکه کم می‌شود."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", MUTED)
	stack.add_child(note)
	var reveal_cost := 60 if duel_mode else 20
	var first_cost := 24 if duel_mode else 8
	var highlight_cost := 36 if duel_mode else 12
	var options := [
		{"id": 0, "icon": "res://assets/icons/hint-word.svg", "title": "آشکار کردن یک واژه", "detail": "%d سکه · پاسخ کامل ثبت می‌شود" % reveal_cost, "color": Color("#765a31")},
		{"id": 1, "icon": "res://assets/icons/hint-first.svg", "title": "نمایش حرف اول", "detail": "%d سکه · برای یک پاسخ حل‌نشده" % first_cost, "color": Color("#287c68")},
		{"id": 3, "icon": "res://assets/icons/hint-highlight.svg", "title": "برجسته‌سازی یک حرف", "detail": "%d سکه · روی صفحه حروف" % highlight_cost, "color": Color("#245448")}
	]
	for item in options:
		var option_button := Button.new()
		option_button.custom_minimum_size.y = 64
		option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		option_button.text = "%s  ·  %s" % [str(item.title), str(item.detail)]
		option_button.icon = load(str(item.icon))
		option_button.expand_icon = false
		option_button.add_theme_constant_override("icon_max_width", 34)
		option_button.add_theme_font_size_override("font_size", 15)
		option_button.add_theme_color_override("font_color", CREAM)
		var option_style := StyleBoxFlat.new()
		option_style.bg_color = item.color
		option_style.set_corner_radius_all(13)
		option_style.content_margin_left = 12
		option_style.content_margin_right = 12
		option_button.add_theme_stylebox_override("normal", option_style)
		var option_hover := option_style.duplicate()
		option_hover.bg_color = item.color.lightened(0.1)
		option_button.add_theme_stylebox_override("hover", option_hover)
		var option_id: int = int(item.id)
		option_button.pressed.connect(func():
			overlay.queue_free()
			_on_hint_menu_selected(option_id)
		)
		stack.add_child(option_button)
	var close := _make_button("بستن", PANEL_ALT, CREAM)
	close.pressed.connect(overlay.queue_free)
	stack.add_child(close)

func _on_hint_menu_selected(option: int) -> void:
	if option == 0:
		await _use_hint()
	elif option == 1:
		await _use_hint_clue("first_letter")
	elif option == 3:
		await _use_hint_clue("highlight_letter")

func _use_hint_clue(hint_type: String) -> void:
	if duel_mode:
		var duel_hint: Dictionary = await CloudAccount.spend_duel_hint(duel_match_id, hint_type)
		if not duel_hint.get("ok", false):
			_set_status(str(duel_hint.get("error", "راهنمای مسابقه انجام نشد.")), RED)
			return
		var hint_data: Dictionary = duel_hint.get("result", {})
		_apply_cloud_profile(duel_hint.get("profile", {}))
		var clue := str(hint_data.get("clue", ""))
		_animate_coin_reward(-int(hint_data.get("cost", 0)))
		if hint_type == "first_letter":
			_set_status("حرف اول یکی از پاسخ‌های حل‌نشده: «%s»" % clue, GOLD)
		else:
			for button in letter_buttons:
				if button.text == clue:
					button.modulate = Color("#ffe08a")
					var pulse := create_tween()
					pulse.tween_property(button, "scale", Vector2(1.28, 1.28), 0.18)
					pulse.tween_property(button, "scale", Vector2.ONE, 0.24)
					pulse.tween_property(button, "modulate", Color.WHITE, 0.35)
					break
			_set_status("یک حرف موردنیاز در صفحه مشخص شد.", GOLD)
		if hint_data.get("result", {}).get("match_complete", false):
			_show_duel_result(_duel_winner_id(hint_data.get("result", {})), int(hint_data.get("result", {}).get("elapsed_ms", 0)))
		elif hint_data.get("result", {}).get("round_complete", false):
			await _refresh_duel_round()
		_update_controls()
		return
	var costs := {"first_letter": 8, "highlight_letter": 12}
	var cost := int(costs.get(hint_type, 0))
	if cost <= 0:
		return
	var stage_id := int(levels[level_index].get("id", level_index + 1))
	var solved := _words_for_current_level()
	var remaining: Array[String] = []
	for answer in levels[level_index].get("answers", []):
		var word := str(answer)
		if not solved.has(word):
			remaining.append(word)
	if remaining.is_empty():
		_set_status("همه واژه‌های این مرحله کشف شده‌اند.", GOLD)
		return

	var target := ""
	var target_letter_index := -1
	if hint_type == "first_letter":
		var save_key := "first_letter_%d" % stage_id
		var used_words: Array = hint_history.get(save_key, [])
		var used_initials: Dictionary = {}
		for used_word in used_words:
			if not str(used_word).is_empty():
				used_initials[str(used_word).substr(0, 1)] = true
		for candidate in remaining:
			var initial := candidate.substr(0, 1)
			if not used_initials.has(initial):
				target = candidate
				break
		if target.is_empty():
			_set_status("حرف اول همه پاسخ‌های باقی‌مانده را قبلاً دیده‌ای.", GOLD)
			return
	else:
		var letters: Array = levels[level_index].get("letters", [])
		var save_key := "highlight_%d" % stage_id
		var used_indices: Array = hint_history.get(save_key, [])
		for candidate in remaining:
			for character in candidate:
				for i in range(letters.size()):
					if str(letters[i]) == str(character) and not used_indices.has(i):
						target = candidate
						target_letter_index = i
						break
				if target_letter_index >= 0:
					break
			if target_letter_index >= 0:
				break
		if target_letter_index < 0:
			_set_status("همه حروف قابل استفاده قبلاً برجسته شده‌اند.", GOLD)
			return

	var clue_key := target.substr(0, 1) if hint_type == "first_letter" else ""
	if hint_type == "highlight_letter":
		var hint_letters: Array = levels[level_index].get("letters", [])
		if target_letter_index >= 0 and target_letter_index < hint_letters.size():
			clue_key = str(hint_letters[target_letter_index])
	if coins < cost:
		_set_status("برای این راهنما سکه کافی نداری.", RED)
		return
	if guest_mode:
		coins -= cost
	else:
		var result: Dictionary = await CloudAccount.use_hint_clue(hint_type, stage_id, clue_key)
		if not result.get("ok", false):
			_set_status(str(result.get("error", "استفاده از راهنما انجام نشد.")), RED)
			return
		_apply_cloud_profile(result.get("profile", {}))

	if hint_type == "first_letter":
		var first_key := "first_letter_%d" % stage_id
		var first_used: Array = hint_history.get(first_key, [])
		var revealed_initial := target.substr(0, 1)
		for candidate in remaining:
			if candidate.substr(0, 1) == revealed_initial and not first_used.has(candidate):
				first_used.append(candidate)
		hint_history[first_key] = first_used
		_set_status("حرف اول واژه‌ای که هنوز پیدا نکرده‌ای: «%s»" % target.substr(0, 1), GOLD)
	else:
		var highlight_key := "highlight_%d" % stage_id
		var highlighted: Array = hint_history.get(highlight_key, [])
		var stage_letters: Array = levels[level_index].get("letters", [])
		var chosen_letter := str(stage_letters[target_letter_index])
		for i in range(stage_letters.size()):
			if str(stage_letters[i]) == chosen_letter and not highlighted.has(i):
				highlighted.append(i)
		hint_history[highlight_key] = highlighted
		if target_letter_index >= 0 and target_letter_index < letter_buttons.size():
			var button: Button = letter_buttons[target_letter_index]
			button.modulate = Color("#ffe08a")
			var pulse := create_tween()
			pulse.tween_property(button, "scale", Vector2(1.28, 1.28), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pulse.tween_property(button, "scale", Vector2.ONE, 0.24)
			pulse.tween_property(button, "modulate", Color.WHITE, 0.35)
		_set_status("این حرف در یکی از واژه‌های کشف‌نشده وجود دارد.", GOLD)
	_animate_coin_reward(-cost)
	_save()
	_update_controls()

func _use_hint() -> void:
	if duel_mode:
		var duel_hint: Dictionary = await CloudAccount.spend_duel_hint(duel_match_id, "reveal_word")
		if not duel_hint.get("ok", false):
			_set_status(str(duel_hint.get("error", "راهنمای مسابقه انجام نشد.")), RED)
			return
		var hint_data: Dictionary = duel_hint.get("result", {})
		_apply_cloud_profile(duel_hint.get("profile", {}))
		_animate_coin_reward(-int(hint_data.get("cost", 0)))
		_set_status("یک واژه با راهنمای مسابقه آشکار شد.", GOLD)
		if hint_data.get("result", {}).get("match_complete", false):
			_show_duel_result(_duel_winner_id(hint_data.get("result", {})), int(hint_data.get("result", {}).get("elapsed_ms", 0)))
		else:
			await _refresh_duel_round()
		return
	if coins < 20:
		_set_status("سکه کافی نداری. با حل واژه‌ها سکه جمع کن.", RED)
		return
	var target := ""
	for answer in levels[level_index].get("answers", []):
		if not _words_for_current_level().has(str(answer)):
			target = str(answer)
			break
	if target.is_empty():
		return
	var stage_id := int(levels[level_index].get("id", level_index + 1))
	if guest_mode:
		coins -= 20
		var guest_words := _words_for_current_level()
		guest_words.append(target)
		level_solved[str(stage_id)] = guest_words
		_play_sfx("select")
		_animate_coin_reward(-20)
		if _is_level_complete():
			_complete_guest_level()
		else:
			_set_status("راهنما واژه «%s» را آشکار کرد." % target, GOLD)
			_render_board()
		_save()
		_update_controls()
		return
	var spend_result: Dictionary = await CloudAccount.use_hint(target, stage_id)
	if not spend_result.get("ok", false):
		_set_status(str(spend_result.get("error", "مصرف سکه انجام نشد.")), RED)
		return
	_apply_cloud_profile(spend_result.get("profile", {}))
	var words := _words_for_current_level()
	words.append(target)
	level_solved[str(stage_id)] = words
	_animate_coin_reward(-20)
	if _is_level_complete():
		var completion: Dictionary = await CloudAccount.complete_level(stage_id)
		if completion.get("ok", false):
			_apply_cloud_profile(completion.get("profile", {}))
			_show_stage_complete(int(levels[level_index].get("reward", 0)))
		else:
			_set_status(str(completion.get("error", "ثبت تکمیل مرحله انجام نشد.")), RED)
	else:
		_set_status("راهنما واژه «%s» را آشکار کرد." % target, GOLD)
		_render_board()
	_save()
	_update_controls()

func _update_controls() -> void:
	if coin_label != null and is_instance_valid(coin_label):
		coin_label.text = "%d" % coins
	if hint_button != null and is_instance_valid(hint_button):
		hint_button.disabled = _is_level_complete() or coins < (24 if duel_mode else 5)
	if submit_button != null and is_instance_valid(submit_button):
		submit_button.disabled = _is_level_complete() or selected_word.is_empty()

func _handle_back_request() -> void:
	if current_page == "proverb_game":
		_close_proverb_game()
		return
	# Recreate the dialog if a page transition or Android lifecycle event removed it.
	if back_confirm == null or not is_instance_valid(back_confirm):
		back_confirm = ConfirmationDialog.new()
		back_confirm.title = "خروج از بازی"
		back_confirm.dialog_text = "مطمئنی می‌خواهی از بازی خارج شوی؟"
		back_confirm.ok_button_text = "بله، می‌خواهم خارج شوم"
		back_confirm.cancel_button_text = "خیر، ادامه می‌دهم"
		back_confirm.confirmed.connect(_confirm_app_exit)
		add_child(back_confirm)
		_style_exit_confirmation()
	if back_confirm.visible:
		return
	# Fit the confirmation window to the actual phone viewport, including narrow devices.
	var viewport_size := get_viewport_rect().size
	var dialog_width := int(clamp(viewport_size.x - 32.0, 280.0, 430.0))
	var dialog_height := int(clamp(viewport_size.y * 0.34, 190.0, 230.0))
	back_confirm.min_size = Vector2i(dialog_width, dialog_height)
	back_confirm.popup_centered(Vector2i(dialog_width, dialog_height))


func _style_exit_confirmation() -> void:
	if back_confirm == null:
		return
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#12352f")
	panel.border_color = Color("#78c99a")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(22)
	panel.shadow_color = Color(0, 0, 0, 0.42)
	panel.shadow_size = 18
	panel.content_margin_left = 26
	panel.content_margin_right = 26
	panel.content_margin_top = 22
	panel.content_margin_bottom = 22
	back_confirm.add_theme_stylebox_override("panel", panel)
	back_confirm.add_theme_color_override("font_color", CREAM)
	back_confirm.add_theme_color_override("font_hover_color", CREAM)
	back_confirm.add_theme_font_size_override("font_size", 19)
	var message_label := back_confirm.get_label()
	if message_label != null:
		message_label.add_theme_color_override("font_color", CREAM)
		message_label.add_theme_font_size_override("font_size", 20)
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var yes_button := back_confirm.get_ok_button()
	var no_button := back_confirm.get_cancel_button()
	_style_exit_dialog_button(yes_button, Color("#78c99a"), Color("#0b2924"), Color("#91e0b0"))
	_style_exit_dialog_button(no_button, Color("#24534a"), CREAM, Color("#31685c"))
	if yes_button != null:
		yes_button.custom_minimum_size = Vector2(0, 54)
		yes_button.add_theme_font_size_override("font_size", 15)
	if no_button != null:
		no_button.custom_minimum_size = Vector2(0, 54)
		no_button.add_theme_font_size_override("font_size", 16)


func _style_exit_dialog_button(button: Button, base_color: Color, text_color: Color, hover_color: Color) -> void:
	if button == null:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_color
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = hover_color
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = base_color.darkened(0.16)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)

func _navigate_back_to(page: String) -> void:
	match page:
		"profile": _show_profile()
		"global_chat": _show_global_chat()
		"groups": _show_groups()
		"group_chat": _show_group_chat(active_group_chat_id, active_group_chat_name)
		"group_info": _show_group_chat_info(active_group_chat_id)
		"leaderboard": _show_leaderboard()
		"duel_invites": _show_duel_invites()
		"map": _show_map()
		_: _show_map()

func _confirm_app_exit() -> void:
	_save()
	if not guest_mode and CloudAccount.is_authenticated():
		await CloudAccount.end_session()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		call_deferred("_handle_back_request")
		get_viewport().set_input_as_handled()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_save()
		if not guest_mode and CloudAccount.is_authenticated():
			await CloudAccount.touch_session()


func _word_treasure_reward_label(reward: Dictionary) -> String:
	var amount := int(reward.get("reward_amount", 0))
	if str(reward.get("reward_type", "")) == "diamonds":
		return "%d الماس" % amount
	return "%s سکه" % _format_coin_price(amount)

func _show_word_treasure() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_show_auth("برای ذخیرهٔ دائمی کلمات و دریافت هدایا، ابتدا وارد حساب کاربری شو.")
		return
	current_page = "word_treasure"
	_clear_content()
	_add_page_heading("گنجینه کلمات پیدا شده", "هر واژهٔ معتبر، چه جواب مرحله باشد و چه واژهٔ جایزه‌ای، به مجموعه‌ات اضافه می‌شود.")
	var back_button := _make_button("بازگشت به نقشه مراحل", Color("#31594d"), CREAM)
	back_button.pressed.connect(_show_map)
	content_box.add_child(back_button)
	var loading := Label.new()
	loading.text = "در حال بارگذاری گنجینهٔ کلمات…"
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_theme_color_override("font_color", MUTED)
	content_box.add_child(loading)
	var result: Dictionary = await CloudAccount.get_word_treasure()
	if current_page != "word_treasure" or not is_instance_valid(loading):
		return
	loading.queue_free()
	if not result.get("ok", false):
		var error_label := Label.new()
		error_label.text = str(result.get("error", "گنجینه کلمات بارگذاری نشد."))
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		error_label.add_theme_color_override("font_color", RED)
		content_box.add_child(error_label)
		return

	var words: Array = result.get("words", [])
	var word_count := int(result.get("word_count", words.size()))
	var summary_panel := _panel(Color("#c49a4e"))
	content_box.add_child(summary_panel)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 6)
	summary_panel.add_child(summary_box)
	var count_title := Label.new()
	count_title.text = "مجموع کلمات منحصربه‌فرد پیدا شده"
	count_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_title.add_theme_font_size_override("font_size", 15)
	count_title.add_theme_color_override("font_color", GOLD)
	summary_box.add_child(count_title)
	var count_value := Label.new()
	count_value.text = _format_coin_price(word_count) + " کلمه"
	count_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_value.add_theme_font_size_override("font_size", 27)
	count_value.add_theme_color_override("font_color", CREAM)
	summary_box.add_child(count_value)
	var count_hint := Label.new()
	count_hint.text = "کلمات جواب مراحل و واژه‌های جایزه‌ای ۷ سکه‌ای، هر دو محاسبه می‌شوند."
	count_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	count_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_hint.add_theme_font_size_override("font_size", 12)
	count_hint.add_theme_color_override("font_color", MUTED)
	summary_box.add_child(count_hint)

	var rewards_title := Label.new()
	rewards_title.text = "جایزه‌های قابل برداشت"
	rewards_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rewards_title.add_theme_font_size_override("font_size", 19)
	rewards_title.add_theme_color_override("font_color", GOLD)
	content_box.add_child(rewards_title)

	var claimed: Dictionary = {}
	for claim in result.get("claims", []):
		if claim is Dictionary:
			claimed[int(claim.get("word_threshold", 0))] = true
	var rewards: Array = result.get("rewards", [])
	for reward in rewards:
		if not reward is Dictionary:
			continue
		var threshold := int(reward.get("threshold", 0))
		var reward_panel := _panel(Color("#b18a49"))
		content_box.add_child(reward_panel)
		var reward_row := HBoxContainer.new()
		reward_row.add_theme_constant_override("separation", 9)
		reward_panel.add_child(reward_row)
		var reward_icon := TextureRect.new()
		reward_icon.custom_minimum_size = Vector2(38, 38)
		reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		reward_row.add_child(reward_icon)
		if str(reward.get("reward_type", "")) == "diamonds":
			_set_icons8_texture_rect_icon(reward_icon, "icons8_word_treasure_diamond", "https://img.icons8.com/3d-fluency/96/diamond.png")
		else:
			_set_icons8_texture_rect_icon(reward_icon, "icons8_word_treasure_coins", "https://img.icons8.com/3d-fluency/96/coins.png")
		var reward_info := VBoxContainer.new()
		reward_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reward_info.add_theme_constant_override("separation", 3)
		reward_row.add_child(reward_info)
		var milestone_label := Label.new()
		milestone_label.text = "با %s کلمه" % _format_coin_price(threshold)
		milestone_label.add_theme_color_override("font_color", CREAM)
		milestone_label.add_theme_font_size_override("font_size", 14)
		reward_info.add_child(milestone_label)
		var gift_label := Label.new()
		gift_label.text = _word_treasure_reward_label(reward)
		gift_label.add_theme_color_override("font_color", GOLD)
		gift_label.add_theme_font_size_override("font_size", 15)
		reward_info.add_child(gift_label)
		var claim_button := _make_button("دریافت شد" if claimed.has(threshold) else ("برداشت جایزه" if word_count >= threshold else "کلمات بیشتر پیدا کن"), Color("#287c68") if word_count >= threshold and not claimed.has(threshold) else Color("#40564f"), CREAM)
		claim_button.custom_minimum_size = Vector2(116, 42)
		claim_button.add_theme_font_size_override("font_size", 12)
		claim_button.disabled = claimed.has(threshold) or word_count < threshold or word_treasure_busy
		claim_button.pressed.connect(_claim_word_treasure_reward.bind(threshold))
		reward_row.add_child(claim_button)

	var list_title := Label.new()
	list_title.text = "فهرست کلمات پیدا شده  ·  %s" % _format_coin_price(words.size())
	list_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list_title.add_theme_font_size_override("font_size", 18)
	list_title.add_theme_color_override("font_color", GOLD)
	content_box.add_child(list_title)
	if words.is_empty():
		var empty_label := Label.new()
		empty_label.text = "هنوز کلمه‌ای در گنجینه ثبت نشده است. با حل مرحله‌ها و پیدا کردن واژه‌های جایزه‌ای، مجموعه‌ات را کامل کن."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_color_override("font_color", MUTED)
		content_box.add_child(empty_label)
	else:
		for index in range(words.size()):
			var item = words[index]
			if not item is Dictionary:
				continue
			var word_panel := _panel(Color("#477b69"))
			content_box.add_child(word_panel)
			var word_row := HBoxContainer.new()
			word_row.add_theme_constant_override("separation", 8)
			word_panel.add_child(word_row)
			var number_label := Label.new()
			number_label.text = "%s." % _format_coin_price(index + 1)
			number_label.custom_minimum_size.x = 34
			number_label.add_theme_color_override("font_color", TEAL)
			word_row.add_child(number_label)
			var found_word := Label.new()
			found_word.text = str(item.get("word", ""))
			found_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			found_word.add_theme_color_override("font_color", CREAM)
			found_word.add_theme_font_size_override("font_size", 16)
			word_row.add_child(found_word)
			var type_label := Label.new()
			type_label.text = "جایزه‌ای" if str(item.get("word_type", "")) == "bonus" else "جواب مرحله"
			type_label.add_theme_font_size_override("font_size", 10)
			type_label.add_theme_color_override("font_color", GOLD if str(item.get("word_type", "")) == "bonus" else MUTED)
			word_row.add_child(type_label)

func _claim_word_treasure_reward(threshold: int) -> void:
	if word_treasure_busy or current_page != "word_treasure":
		return
	word_treasure_busy = true
	var result: Dictionary = await CloudAccount.claim_word_treasure_reward(threshold)
	word_treasure_busy = false
	if current_page != "word_treasure":
		return
	if not result.get("ok", false):
		_set_status(str(result.get("error", "دریافت جایزه انجام نشد.")), RED)
		return
	if bool(result.get("already_claimed", false)):
		_set_status("این جایزه قبلاً دریافت شده است.", GOLD)
	else:
		_apply_cloud_profile(result.get("profile", {}))
		var reward_type := str(result.get("reward_type", "coins"))
		var amount := int(result.get("reward_amount", 0))
		var reward_text := "%d الماس" % amount if reward_type == "diamonds" else "%s سکه" % _format_coin_price(amount)
		_set_status("جایزهٔ %s با موفقیت به حسابت اضافه شد." % reward_text, GREEN)
		_play_sfx("complete")
	_show_word_treasure()


func _start_meaning_match(opponent_id: String) -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_status("برای شرکت در مسابقه باید وارد حساب کاربری شوی.", RED)
		return
	if opponent_id.is_empty() or opponent_id == CloudAccount.user_id:
		_set_status("انتخاب حریف معتبر نیست.", RED)
		return
	var result: Dictionary = await CloudAccount.create_meaning_match(opponent_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال درخواست بازی انجام نشد.")), RED)
		return
	var match_data: Dictionary = result.get("match", {})
	var match_id := str(match_data.get("match_id", match_data.get("id", "")))
	if match_id.is_empty():
		_set_status("درخواست ارسال شد، اما شناسه آن از سرور دریافت نشد.", RED)
		return
	_set_status("درخواست بازی ارسال شد. مسابقه فقط پس از پذیرش حریف شروع می‌شود.", GREEN)
	_show_meaning_matches()


func _show_meaning_match(match_id: String) -> void:
	meaning_match_id = match_id
	meaning_match_state.clear()
	meaning_last_render_key = ""
	meaning_poll_busy = false
	meaning_answer_busy = false
	meaning_poll_ticks = 0
	meaning_question_remaining = 20
	current_page = "meaning_match"
	if meaning_poll_timer != null:
		meaning_poll_timer.start()
	await _refresh_meaning_match(true)


func _meaning_match_tick() -> void:
	if current_page == "meaning_hub":
		meaning_list_poll_ticks += 1
		if meaning_list_poll_ticks >= 5 and not meaning_list_loading:
			meaning_list_poll_ticks = 0
			await _refresh_meaning_matches(false)
		return
	if current_page != "meaning_match" or meaning_match_id.is_empty() or meaning_poll_busy:
		return
	meaning_poll_ticks += 1
	var question_value: Variant = meaning_match_state.get("question", null)
	if str(meaning_match_state.get("turn_status", "")) == "active" and question_value is Dictionary and not question_value.is_empty():
		meaning_question_remaining = maxi(0, meaning_question_remaining - 1)
		if is_instance_valid(meaning_timer_label):
			meaning_timer_label.text = "زمان پاسخ: %d ثانیه" % meaning_question_remaining
	if meaning_poll_ticks >= 2 or meaning_question_remaining <= 0:
		meaning_poll_ticks = 0
		await _refresh_meaning_match(false)


func _refresh_meaning_match(force_render: bool = false) -> void:
	if meaning_poll_busy or meaning_match_id.is_empty():
		return
	meaning_poll_busy = true
	var result: Dictionary = await CloudAccount.get_meaning_turn_state(meaning_match_id)
	if not is_inside_tree() or current_page != "meaning_match":
		meaning_poll_busy = false
		return
	if not result.get("ok", false):
		meaning_poll_busy = false
		if force_render:
			_render_meaning_match_error(str(result.get("error", "وضعیت مسابقه دریافت نشد.")))
		return
	var state_value: Variant = result.get("turn", {})
	if not state_value is Dictionary:
		meaning_poll_busy = false
		_render_meaning_match_error("پاسخ وضعیت مسابقه معتبر نیست.")
		return
	meaning_match_state = state_value
	var current_profile: Variant = meaning_match_state.get("profile", meaning_match_state)
	if current_profile is Dictionary:
		_apply_cloud_profile(current_profile)
	if str(meaning_match_state.get("status", "")) == "active" and str(meaning_match_state.get("active_player_id", "")) == CloudAccount.user_id and str(meaning_match_state.get("turn_status", "")) == "waiting":
		var start_result: Dictionary = await CloudAccount.start_meaning_turn(meaning_match_id)
		if start_result.get("ok", false):
			var started: Variant = start_result.get("turn", {})
			if started is Dictionary:
				meaning_match_state = started
		else:
			# The server remains authoritative if the turn deadline has elapsed.
			if force_render:
				meaning_match_state["ui_notice"] = str(start_result.get("error", "شروع نوبت انجام نشد."))
	var key_question: Variant = meaning_match_state.get("question", null)
	var key_question_id := int(key_question.get("id", 0)) if key_question is Dictionary else 0
	var render_key := "%s|%s|%s|%s|%s|%s" % [
		str(meaning_match_state.get("status", "")),
		str(meaning_match_state.get("round_no", 0)),
		str(meaning_match_state.get("turn_status", "")),
		str(key_question_id),
		str(meaning_match_state.get("score", 0)),
		str(meaning_match_state.get("answers", []).size())
	]
	var changed := render_key != meaning_last_render_key
	if force_render or changed:
		meaning_last_render_key = render_key
		meaning_question_remaining = 20
		_render_meaning_match()
	meaning_poll_busy = false


func _render_meaning_match_error(message: String) -> void:
	_clear_content()
	_add_page_heading("مسابقهٔ معنی کلمات", "ارتباط با مسابقه برقرار نشد")
	var error_label := Label.new()
	error_label.text = message
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.add_theme_color_override("font_color", RED)
	content_box.add_child(error_label)
	var retry := _make_button("تلاش دوباره", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(retry, "icons8_meaning_retry", "https://img.icons8.com/3d-fluency/96/restart.png")
	retry.pressed.connect(func(): _refresh_meaning_match(true))
	content_box.add_child(retry)
	var back := _make_button("بازگشت به مسابقات", Color("#203e38"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_meaning_error_back", "https://img.icons8.com/3d-fluency/96/back.png")
	back.pressed.connect(_show_meaning_matches)
	content_box.add_child(back)


func _render_meaning_match() -> void:
	if str(meaning_match_state.get("status", "")) in ["completed", "forfeit"]:
		if meaning_poll_timer != null:
			meaning_poll_timer.stop()
		_render_meaning_match_result()
		return
	_clear_content()
	_add_page_heading("نبرد واژه‌ها", "مسابقهٔ آنلاین دونفره · ۱۰ راند")

	var round_no := clampi(int(meaning_match_state.get("round_no", 1)), 1, 10)
	var score_panel := _panel(GOLD)
	content_box.add_child(score_panel)
	var score_box := VBoxContainer.new()
	score_box.add_theme_constant_override("separation", 10)
	score_panel.add_child(score_box)

	var round_row := HBoxContainer.new()
	round_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_box.add_child(round_row)
	var round_label := Label.new()
	round_label.text = "راند %d از ۱۰" % round_no
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_label.add_theme_font_size_override("font_size", 19)
	round_label.add_theme_color_override("font_color", GOLD)
	round_row.add_child(round_label)

	var round_progress := ProgressBar.new()
	round_progress.min_value = 0
	round_progress.max_value = 10
	round_progress.value = round_no
	round_progress.show_percentage = false
	round_progress.custom_minimum_size.y = 9
	score_box.add_child(round_progress)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 12)
	score_box.add_child(score_row)
	var one_score := Label.new()
	one_score.text = "بازیکن اول  ·  %s" % _format_number(int(meaning_match_state.get("player_one_score", 0)))
	one_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	one_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	one_score.add_theme_color_override("font_color", CREAM)
	one_score.add_theme_font_size_override("font_size", 15)
	score_row.add_child(one_score)
	var two_score := Label.new()
	two_score.text = "بازیکن دوم  ·  %s" % _format_number(int(meaning_match_state.get("player_two_score", 0)))
	two_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	two_score.add_theme_color_override("font_color", CREAM)
	two_score.add_theme_font_size_override("font_size", 15)
	score_row.add_child(two_score)

	var turn_status := str(meaning_match_state.get("turn_status", "waiting"))
	var question_value: Variant = meaning_match_state.get("question", {})
	if turn_status == "active" and question_value is Dictionary and not question_value.is_empty():
		_render_meaning_question(question_value)
	else:
		_render_meaning_waiting()

	var meaning_help := _make_button("راهنمای مسابقه", Color("#244c43"), CREAM)
	meaning_help.custom_minimum_size.y = 48
	_set_icons8_home_button_icon(meaning_help, "icons8_meaning_game_help", "https://img.icons8.com/3d-fluency/96/help.png")
	meaning_help.pressed.connect(_show_meaning_guide)
	content_box.add_child(meaning_help)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 8)
	content_box.add_child(footer_row)
	var refresh := _make_button("تازه‌سازی", PANEL_ALT, CREAM)
	refresh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh.custom_minimum_size.y = 48
	_set_icons8_home_button_icon(refresh, "icons8_meaning_refresh_state", "https://img.icons8.com/3d-fluency/96/refresh.png")
	refresh.pressed.connect(func(): _refresh_meaning_match(true))
	footer_row.add_child(refresh)
	var inbox := _make_button("فهرست مسابقات", Color("#203e38"), CREAM)
	inbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inbox.custom_minimum_size.y = 48
	_set_icons8_home_button_icon(inbox, "icons8_meaning_back_list", "https://img.icons8.com/3d-fluency/96/back.png")
	inbox.pressed.connect(_show_meaning_matches)
	footer_row.add_child(inbox)

func _show_meaning_guide() -> void:
	# Keep the guide in its own viewport-level layer so it is not affected
	# by the current page containers or their clipping/scroll transforms.
	var guide_layer := CanvasLayer.new()
	guide_layer.name = "MeaningGuideLayer"
	guide_layer.layer = 100
	add_child(guide_layer)

	var overlay := ColorRect.new()
	overlay.name = "MeaningGuideOverlay"
	overlay.color = Color(0.01, 0.04, 0.035, 0.86)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	guide_layer.add_child(overlay)

	# The guide can exceed the available height on smaller phones.
	# A ScrollContainer keeps the entire card reachable without changing
	# the viewport scale or leaving the page stuck in a clipped state.
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 14)
	margins.add_theme_constant_override("margin_right", 14)
	margins.add_theme_constant_override("margin_top", 20)
	margins.add_theme_constant_override("margin_bottom", 20)
	overlay.add_child(margins)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	margins.add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var card := _panel(GOLD)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 0)
	center.add_child(card)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	card.add_child(stack)

	var heading := Label.new()
	heading.text = "راهنمای مسابقهٔ معنی کلمات"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", GOLD)
	stack.add_child(heading)

	var intro := Label.new()
	intro.text = "در هر راند، هر دو بازیکن به ۵ سؤال یکسان پاسخ می‌دهند. برای هر سؤال ۲۰ ثانیه فرصت داری."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_theme_color_override("font_color", CREAM)
	stack.add_child(intro)

	var hints := [
		["حذف دو گزینه", "۱۵۰ سکه · دو گزینهٔ نادرست حذف می‌شوند و از میان دو گزینهٔ باقی‌مانده پاسخ می‌دهی.", "https://img.icons8.com/3d-fluency/96/eraser.png"],
		["انتخاب دو گزینه", "۲۵۰ سکه · می‌توانی دو گزینه را انتخاب کنی؛ اگر یکی درست باشد امتیاز سؤال را می‌گیری.", "https://img.icons8.com/3d-fluency/96/checked-checkbox.png"],
		["عبور از سؤال", "۱ الماس · پاسخ درست نمایش داده می‌شود و امتیاز همان سؤال را می‌گیری.", "https://img.icons8.com/3d-fluency/96/diamond.png"]
	]
	for i in range(hints.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		stack.add_child(row)

		var art := TextureRect.new()
		art.custom_minimum_size = Vector2(42, 42)
		art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(art)
		_set_icons8_texture_rect_icon(art, "icons8_meaning_hint_%d" % i, str(hints[i][2]))

		var detail := Label.new()
		detail.text = "%s\n%s" % [str(hints[i][0]), str(hints[i][1])]
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_color_override("font_color", CREAM)
		row.add_child(detail)

	var note := Label.new()
	note.text = "مهلت دو ساعتهٔ ورود به نوبت و ثبت امتیازها توسط سرور کنترل می‌شود."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", MUTED)
	stack.add_child(note)

	var close := _make_button("متوجه شدم", Color("#287c68"), CREAM)
	close.custom_minimum_size.y = 50
	close.pressed.connect(guide_layer.queue_free)
	stack.add_child(close)


func _render_meaning_question(question: Dictionary) -> void:
	var question_id := int(question.get("id", 0))
	if meaning_hint_question_id != question_id:
		meaning_hint_question_id = question_id
		meaning_visible_option_indexes = [0, 1, 2, 3]
		meaning_double_choice_active = false
		meaning_double_first_option = -1

	var question_no := int(question.get("question_no", 1))
	var word_panel := _panel(TEAL)
	content_box.add_child(word_panel)
	var word_stack := VBoxContainer.new()
	word_stack.add_theme_constant_override("separation", 8)
	word_panel.add_child(word_stack)

	var eyebrow := Label.new()
	eyebrow.text = "السؤال %d من ۵" % question_no
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 14)
	eyebrow.add_theme_color_override("font_color", MUTED)
	word_stack.add_child(eyebrow)

	var word_label := Label.new()
	word_label.text = str(question.get("word", "واژه"))
	word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word_label.add_theme_font_size_override("font_size", 32)
	word_label.add_theme_color_override("font_color", GOLD)
	word_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word_label.custom_minimum_size.y = 48
	word_stack.add_child(word_label)

	var prompt := Label.new()
	prompt.text = "معنی درست این واژه را انتخاب کن"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 15)
	prompt.add_theme_color_override("font_color", CREAM)
	word_stack.add_child(prompt)

	var timer_row := HBoxContainer.new()
	timer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_row.add_theme_constant_override("separation", 7)
	content_box.add_child(timer_row)
	var timer_icon := TextureRect.new()
	timer_icon.custom_minimum_size = Vector2(25, 25)
	timer_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	timer_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	timer_row.add_child(timer_icon)
	_set_icons8_texture_rect_icon(timer_icon, "icons8_meaning_question_clock", "https://img.icons8.com/3d-fluency/96/hourglass.png")
	meaning_timer_label = Label.new()
	meaning_timer_label.name = "MeaningQuestionTimer"
	meaning_timer_label.text = " %d ثانیه باقی‌مانده" % meaning_question_remaining
	meaning_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning_timer_label.add_theme_font_size_override("font_size", 17)
	meaning_timer_label.add_theme_color_override("font_color", RED if meaning_question_remaining <= 5 else GOLD)
	timer_row.add_child(meaning_timer_label)

	var timer_progress := ProgressBar.new()
	timer_progress.min_value = 0
	timer_progress.max_value = 20
	timer_progress.value = meaning_question_remaining
	timer_progress.show_percentage = false
	timer_progress.custom_minimum_size.y = 7
	content_box.add_child(timer_progress)

	var options_value: Variant = question.get("options", [])
	if not options_value is Array or options_value.size() != 4:
		var invalid := Label.new()
		invalid.text = "گزینه‌های این سؤال قابل نمایش نیستند."
		invalid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		invalid.add_theme_color_override("font_color", RED)
		content_box.add_child(invalid)
		return

	var options_heading := Label.new()
	options_heading.text = "گزینه‌ها"
	options_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	options_heading.add_theme_color_override("font_color", MUTED)
	options_heading.add_theme_font_size_override("font_size", 14)
	content_box.add_child(options_heading)

	for option_value in meaning_visible_option_indexes:
		var option_index := int(option_value)
		if option_index < 0 or option_index > 3:
			continue
		var option_text := "%d   %s" % [option_index + 1, str(options_value[option_index])]
		if meaning_double_choice_active and option_index == meaning_double_first_option:
			option_text = "✓   " + option_text
		var option_button := _make_button(option_text, Color("#1d4b41"), CREAM)
		option_button.custom_minimum_size.y = 62
		option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option_button.add_theme_font_size_override("font_size", 17)
		option_button.disabled = meaning_answer_busy or meaning_hint_busy or meaning_question_remaining <= 0
		if meaning_double_choice_active:
			option_button.pressed.connect(_select_meaning_double_option.bind(question_id, option_index))
		else:
			option_button.pressed.connect(_submit_meaning_answer.bind(question_id, option_index))
		content_box.add_child(option_button)

	if meaning_double_choice_active:
		var double_note := Label.new()
		double_note.text = "گزینهٔ دوم را هم انتخاب کن"
		double_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		double_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		double_note.add_theme_color_override("font_color", GOLD)
		content_box.add_child(double_note)

	var hint_heading := Label.new()
	hint_heading.text = "ابزارهای کمکی"
	hint_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_heading.add_theme_color_override("font_color", GOLD)
	hint_heading.add_theme_font_size_override("font_size", 16)
	content_box.add_child(hint_heading)

	var hint_remove := _make_button("حذف دو گزینه  ·  ۱۵۰ سکه", Color("#315c55"), CREAM)
	_set_icons8_home_button_icon(hint_remove, "icons8_meaning_hint_remove_action", "https://img.icons8.com/3d-fluency/96/eraser.png")
	hint_remove.disabled = meaning_hint_busy or meaning_answer_busy or meaning_double_choice_active or meaning_visible_option_indexes.size() == 2
	hint_remove.pressed.connect(_use_meaning_hint.bind(question_id, "remove_two"))
	content_box.add_child(hint_remove)
	var hint_double := _make_button("انتخاب دو گزینه  ·  ۲۵۰ سکه", Color("#315c55"), CREAM)
	_set_icons8_home_button_icon(hint_double, "icons8_meaning_hint_double_action", "https://img.icons8.com/3d-fluency/96/checked-checkbox.png")
	hint_double.disabled = meaning_hint_busy or meaning_answer_busy or meaning_double_choice_active
	hint_double.pressed.connect(_use_meaning_hint.bind(question_id, "double"))
	content_box.add_child(hint_double)
	var hint_skip := _make_button("عبور از سؤال  ·  ۱ الماس", Color("#57462a"), CREAM)
	_set_icons8_home_button_icon(hint_skip, "icons8_meaning_hint_skip_action", "https://img.icons8.com/3d-fluency/96/diamond.png")
	hint_skip.disabled = meaning_hint_busy or meaning_answer_busy or meaning_double_choice_active
	hint_skip.pressed.connect(_use_meaning_hint.bind(question_id, "skip"))
	content_box.add_child(hint_skip)

func _render_meaning_waiting() -> void:
	var waiting_panel := _panel(TEAL)
	content_box.add_child(waiting_panel)
	var waiting_stack := VBoxContainer.new()
	waiting_stack.add_theme_constant_override("separation", 12)
	waiting_panel.add_child(waiting_stack)

	var waiting_icon := Label.new()
	var is_my_turn := str(meaning_match_state.get("active_player_id", "")) == CloudAccount.user_id
	waiting_icon.text = "⌛" if not is_my_turn else "⚔"
	waiting_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waiting_icon.add_theme_font_size_override("font_size", 38)
	waiting_stack.add_child(waiting_icon)

	var waiting_title := Label.new()
	waiting_title.text = "نوبت تو آمادهٔ شروع است" if is_my_turn else "منتظر حریف هستیم"
	waiting_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waiting_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting_title.add_theme_font_size_override("font_size", 21)
	waiting_title.add_theme_color_override("font_color", GOLD)
	waiting_stack.add_child(waiting_title)

	var waiting_note := Label.new()
	waiting_note.text = "نوبت تو فعال شده است؛ با شروع آن به ۵ سؤال این راند پاسخ بده." if is_my_turn else "حریف حداکثر ۲ ساعت برای ورود به نوبتش فرصت دارد. پس از شروع، برای هر سؤال ۲۰ ثانیه زمان دارد. با پایان نوبت او، نوبت تو در همین صفحه فعال می‌شود."
	waiting_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waiting_note.add_theme_color_override("font_color", CREAM)
	waiting_stack.add_child(waiting_note)

	var deadline := Label.new()
	deadline.text = "وضعیت مسابقه به‌صورت خودکار به‌روزرسانی می‌شود."
	deadline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deadline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deadline.add_theme_color_override("font_color", MUTED)
	deadline.add_theme_font_size_override("font_size", 13)
	waiting_stack.add_child(deadline)

func _select_meaning_double_option(question_id: int, option_index: int) -> void:
	if not meaning_double_choice_active or meaning_answer_busy or option_index < 0 or option_index > 3:
		return
	if meaning_double_first_option < 0:
		meaning_double_first_option = option_index
		_render_meaning_match()
		return
	if meaning_double_first_option == option_index:
		return
	await _submit_meaning_answer(question_id, meaning_double_first_option, option_index)


func _use_meaning_hint(question_id: int, hint_type: String) -> void:
	if meaning_hint_busy or meaning_answer_busy or question_id <= 0:
		return
	meaning_hint_busy = true
	var result: Dictionary = await CloudAccount.use_meaning_hint(meaning_match_id, question_id, hint_type)
	meaning_hint_busy = false
	if not result.get("ok", false):
		_set_status(str(result.get("error", "استفاده از راهنما انجام نشد.")), RED)
		return
	var hint_value: Variant = result.get("hint", {})
	if not hint_value is Dictionary:
		return
	coins = int(hint_value.get("coins", coins))
	diamonds = int(hint_value.get("diamonds", diamonds))
	_save()
	_update_controls()
	if hint_type == "remove_two":
		var allowed: Variant = hint_value.get("available_option_indexes", [0, 1])
		if allowed is Array and allowed.size() == 2:
			meaning_visible_option_indexes = allowed.duplicate()
		_render_meaning_match()
	elif hint_type == "double":
		meaning_double_choice_active = true
		meaning_double_first_option = -1
		_render_meaning_match()
	elif hint_type == "skip":
		await _submit_meaning_answer(question_id, int(hint_value.get("correct_option", -1)))


func _submit_meaning_answer(question_id: int, option_index: int, option2: int = -1) -> void:
	if meaning_answer_busy or question_id <= 0 or option_index < 0 or option_index > 3 or (option2 >= 0 and (option2 > 3 or option2 == option_index)):
		return
	meaning_answer_busy = true
	for child in content_box.get_children():
		if child is Button and child.text.contains("  ·  "):
			child.disabled = true
	var result: Dictionary = await CloudAccount.submit_meaning_answer(meaning_match_id, question_id, option_index, option2)
	meaning_answer_busy = false
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ثبت پاسخ انجام نشد.")), RED)
		await _refresh_meaning_match(true)
		return
	var state_value: Variant = result.get("turn", {})
	if state_value is Dictionary:
		meaning_match_state = state_value
		var current_profile: Variant = meaning_match_state.get("profile", meaning_match_state)
		if current_profile is Dictionary:
			_apply_cloud_profile(current_profile)
		meaning_double_choice_active = false
		meaning_double_first_option = -1
		meaning_last_render_key = ""
		meaning_question_remaining = 20
		_render_meaning_match()
	else:
		await _refresh_meaning_match(true)


func _render_meaning_match_result() -> void:
	_clear_content()
	_add_page_heading("پایان نبرد", "کارنامهٔ مسابقهٔ معنی کلمات")
	var one_score := int(meaning_match_state.get("player_one_score", 0))
	var two_score := int(meaning_match_state.get("player_two_score", 0))
	var winners_value: Variant = meaning_match_state.get("winner_ids", [])
	var winners: Array = winners_value if winners_value is Array else []
	var is_winner := winners.has(CloudAccount.user_id)
	var is_draw := winners.size() == 2
	var result_panel := _panel(GOLD if is_winner or is_draw else RED)
	content_box.add_child(result_panel)
	var result_stack := VBoxContainer.new()
	result_stack.add_theme_constant_override("separation", 13)
	result_panel.add_child(result_stack)

	var result_mark := Label.new()
	result_mark.text = "🏆" if is_winner else ("🤝" if is_draw else "⚔")
	result_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_mark.add_theme_font_size_override("font_size", 46)
	result_stack.add_child(result_mark)

	var result_title := Label.new()
	result_title.text = "پیروزی باشکوه!" if is_winner else ("رقابت پایاپای و مساوی" if is_draw else "این بار حریف پیروز شد")
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 24)
	result_title.add_theme_color_override("font_color", GOLD if is_winner or is_draw else RED)
	result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_stack.add_child(result_title)

	var score_label := Label.new()
	score_label.text = "%s   ـ   %s" % [_format_number(one_score), _format_number(two_score)]
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 30)
	score_label.add_theme_color_override("font_color", CREAM)
	result_stack.add_child(score_label)

	var reward_label := Label.new()
	reward_label.text = "۶۵۰ XP و ثبت یک برد" if is_winner else ("نتیجهٔ مساوی ثبت شد" if is_draw else "۱۰۰ XP و ثبت یک باخت")
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_label.add_theme_color_override("font_color", GOLD)
	reward_label.add_theme_font_size_override("font_size", 17)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_stack.add_child(reward_label)

	var back := _make_button("بازگشت به مسابقات", Color("#203e38"), CREAM)
	back.custom_minimum_size.y = 52
	_set_icons8_home_button_icon(back, "icons8_meaning_result_back_map", "https://img.icons8.com/3d-fluency/96/map.png")
	back.pressed.connect(func():
		meaning_match_id = ""
		meaning_match_state.clear()
		_show_meaning_matches()
	)
	content_box.add_child(back)

func _show_meaning_matches() -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_status("برای دیدن مسابقات معنی کلمات باید وارد حساب کاربری شوی.", RED)
		return
	current_page = "meaning_hub"
	meaning_match_id = ""
	meaning_list_poll_ticks = 0
	meaning_list_render_key = ""
	if meaning_poll_timer != null:
		meaning_poll_timer.start()
	await _refresh_meaning_matches(true)


func _refresh_meaning_matches(force_render: bool = true) -> void:
	if meaning_list_loading or current_page != "meaning_hub":
		return
	meaning_list_loading = true
	var result: Dictionary = await CloudAccount.get_meaning_matches()
	meaning_list_loading = false
	if not is_inside_tree() or current_page != "meaning_hub":
		return
	if not result.get("ok", false):
		if force_render:
			_render_meaning_matches_error(str(result.get("error", "دریافت فهرست مسابقات انجام نشد.")))
		return
	var matches_value: Variant = result.get("matches", [])
	var matches: Array = matches_value if matches_value is Array else []
	var render_key := JSON.stringify(matches)
	if force_render or render_key != meaning_list_render_key:
		meaning_list_render_key = render_key
		_render_meaning_matches(matches)


func _render_meaning_matches_error(message: String) -> void:
	_clear_content()
	_add_page_heading("مسابقات معنی کلمات", "دریافت فهرست مسابقات با مشکل روبه‌رو شد")
	var error_label := Label.new()
	error_label.text = message
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.add_theme_color_override("font_color", RED)
	content_box.add_child(error_label)
	var retry := _make_button("تلاش دوباره", PANEL_ALT, CREAM)
	_set_icons8_home_button_icon(retry, "icons8_meaning_list_retry", "https://img.icons8.com/3d-fluency/96/restart.png")
	retry.pressed.connect(func(): _refresh_meaning_matches(true))
	content_box.add_child(retry)
	var back := _make_button("بازگشت به نقشه", Color("#203e38"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_meaning_list_map", "https://img.icons8.com/3d-fluency/96/map.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)


func _render_meaning_matches(matches: Array) -> void:
	_clear_content()
	_add_page_heading("میدان نبرد واژه‌ها", "دانشت را به چالش بکش، رقابت کن و در جدول بازیکنان بدرخش")

	var active_matches: Array = []
	var finished_matches: Array = []
	for item in matches:
		if not item is Dictionary:
			continue
		if str(item.get("status", "")) in ["active", "pending"]:
			active_matches.append(item)
		else:
			finished_matches.append(item)

	var hero := PanelContainer.new()
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hero_style := StyleBoxFlat.new()
	hero_style.bg_color = Color("#123b34")
	hero_style.border_color = Color("#d7b86f")
	hero_style.set_border_width_all(2)
	hero_style.set_corner_radius_all(24)
	hero_style.shadow_color = Color(0.75, 0.56, 0.20, 0.26)
	hero_style.shadow_size = 14
	hero_style.shadow_offset = Vector2(0, 5)
	hero_style.content_margin_left = 16
	hero_style.content_margin_right = 16
	hero_style.content_margin_top = 17
	hero_style.content_margin_bottom = 17
	hero.add_theme_stylebox_override("panel", hero_style)
	content_box.add_child(hero)

	var hero_stack := VBoxContainer.new()
	hero_stack.add_theme_constant_override("separation", 10)
	hero.add_child(hero_stack)

	var emblem := Label.new()
	emblem.text = "⚔"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_font_size_override("font_size", 42)
	emblem.add_theme_color_override("font_color", GOLD)
	hero_stack.add_child(emblem)

	var hero_title := Label.new()
	hero_title.text = "آماده‌ای قهرمان واژه‌ها بشی؟"
	hero_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_title.add_theme_font_size_override("font_size", 21)
	hero_title.add_theme_color_override("font_color", CREAM)
	hero_stack.add_child(hero_title)

	var hero_desc := Label.new()
	hero_desc.text = "با یک بازیکن واقعی رقابت کن؛ معنی واژه‌ها را سریع‌تر و دقیق‌تر پیدا کن و امتیازت را بالا ببر."
	hero_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_desc.add_theme_font_size_override("font_size", 13)
	hero_desc.add_theme_color_override("font_color", MUTED)
	hero_stack.add_child(hero_desc)

	var feature_row := HBoxContainer.new()
	feature_row.alignment = BoxContainer.ALIGNMENT_CENTER
	feature_row.add_theme_constant_override("separation", 7)
	hero_stack.add_child(feature_row)
	for feature_text in ["۱۰ راند", "۵۰ سؤال", "رقابت دونفره"]:
		var feature := Label.new()
		feature.text = "✦ " + feature_text
		feature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		feature.add_theme_font_size_override("font_size", 11)
		feature.add_theme_color_override("font_color", GOLD)
		feature.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		feature_row.add_child(feature)

	var invite_button := _make_button("انتخاب حریف از رتبه‌بندی", Color("#9a773c"), Color("#fff5dc"))
	invite_button.custom_minimum_size.y = 56
	invite_button.add_theme_font_size_override("font_size", 16)
	_set_icons8_home_button_icon(invite_button, "icons8_meaning_find_opponent", "https://img.icons8.com/3d-fluency/96/versus.png")
	invite_button.pressed.connect(_show_leaderboard)
	hero_stack.add_child(invite_button)

	var active_panel := PanelContainer.new()
	var active_style := StyleBoxFlat.new()
	active_style.bg_color = Color("#15352f")
	active_style.border_color = Color("#4c8f79")
	active_style.set_border_width_all(1)
	active_style.set_corner_radius_all(18)
	active_style.content_margin_left = 13
	active_style.content_margin_right = 13
	active_style.content_margin_top = 12
	active_style.content_margin_bottom = 12
	active_panel.add_theme_stylebox_override("panel", active_style)
	content_box.add_child(active_panel)
	var active_stack := VBoxContainer.new()
	active_stack.add_theme_constant_override("separation", 7)
	active_panel.add_child(active_stack)
	var active_heading := Label.new()
	active_heading.text = "درخواست‌ها و رقابت‌های جاری  ·  %s" % _format_number(active_matches.size())
	active_heading.add_theme_font_size_override("font_size", 18)
	active_heading.add_theme_color_override("font_color", GOLD)
	active_stack.add_child(active_heading)
	if active_matches.is_empty():
		var empty_active := Label.new()
		empty_active.text = "هنوز درخواست یا مسابقه‌ای نداری. از رتبه‌بندی یک حریف انتخاب کن و برایش دعوت بفرست."
		empty_active.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_active.add_theme_font_size_override("font_size", 13)
		empty_active.add_theme_color_override("font_color", MUTED)
		active_stack.add_child(empty_active)
	else:
		for match_data in active_matches:
			_add_meaning_match_card(match_data, false)

	var finished_panel := PanelContainer.new()
	var finished_style := StyleBoxFlat.new()
	finished_style.bg_color = Color("#142f2b")
	finished_style.border_color = Color("#397568")
	finished_style.set_border_width_all(1)
	finished_style.set_corner_radius_all(18)
	finished_style.content_margin_left = 13
	finished_style.content_margin_right = 13
	finished_style.content_margin_top = 12
	finished_style.content_margin_bottom = 12
	finished_panel.add_theme_stylebox_override("panel", finished_style)
	content_box.add_child(finished_panel)
	var finished_stack := VBoxContainer.new()
	finished_stack.add_theme_constant_override("separation", 7)
	finished_panel.add_child(finished_stack)
	var finished_heading := Label.new()
	finished_heading.text = "کارنامهٔ رقابت‌ها  ·  %s" % _format_number(finished_matches.size())
	finished_heading.add_theme_font_size_override("font_size", 18)
	finished_heading.add_theme_color_override("font_color", TEAL)
	finished_stack.add_child(finished_heading)
	if finished_matches.is_empty():
		var empty_finished := Label.new()
		empty_finished.text = "نتیجه‌ای برای نمایش وجود ندارد. اولین مسابقه‌ات را شروع کن!"
		empty_finished.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_finished.add_theme_font_size_override("font_size", 13)
		empty_finished.add_theme_color_override("font_color", MUTED)
		finished_stack.add_child(empty_finished)
	else:
		for match_data in finished_matches:
			_add_meaning_match_card(match_data, true)

	var refresh := _make_button("تازه‌سازی مسابقات", Color("#244c43"), CREAM)
	refresh.custom_minimum_size.y = 50
	_set_icons8_home_button_icon(refresh, "icons8_meaning_list_refresh", "https://img.icons8.com/3d-fluency/96/refresh.png")
	refresh.pressed.connect(func(): _refresh_meaning_matches(true))
	content_box.add_child(refresh)
	var back := _make_button("بازگشت به نقشهٔ بازی", Color("#203e38"), CREAM)
	_set_icons8_home_button_icon(back, "icons8_meaning_list_map_back", "https://img.icons8.com/3d-fluency/96/map.png")
	back.pressed.connect(_show_map)
	content_box.add_child(back)


func _accept_meaning_match_invite(match_id: String) -> void:
	var result: Dictionary = await CloudAccount.accept_meaning_match_invite(match_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "پذیرش دعوت انجام نشد.")), RED)
		_show_meaning_matches()
		return
	var match_data: Dictionary = result.get("match", {})
	var accepted_id := str(match_data.get("match_id", match_id))
	_set_status("دعوت پذیرفته شد. مسابقه آغاز شد.", GREEN)
	_show_meaning_match(accepted_id)


func _decline_meaning_match_invite(match_id: String) -> void:
	var result: Dictionary = await CloudAccount.decline_meaning_match_invite(match_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "رد دعوت انجام نشد.")), RED)
		return
	_set_status("دعوت بازی رد شد.", MUTED)
	_show_meaning_matches()


func _add_meaning_match_card(match_data: Dictionary, finished: bool) -> void:
	var accent := TEAL if finished else GOLD
	var card := _panel(accent)
	content_box.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	card.add_child(stack)

	var opponent_name := str(match_data.get("opponent_name", "بازیکن بلدی"))
	var opponent_tag := str(match_data.get("opponent_tag", ""))
	var title_label := Label.new()
	title_label.text = opponent_name + (("  ·  " + opponent_tag) if not opponent_tag.is_empty() else "")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 19)
	title_label.add_theme_color_override("font_color", CREAM)
	stack.add_child(title_label)

	var match_id := str(match_data.get("id", ""))
	var match_status := str(match_data.get("status", ""))
	if match_status == "pending":
		var incoming := str(match_data.get("player_two", "")) == CloudAccount.user_id
		var pending_label := Label.new()
		pending_label.text = "دعوت بازی برای تو ارسال شده است." if incoming else "در انتظار پذیرش دعوت توسط حریف"
		pending_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pending_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pending_label.add_theme_color_override("font_color", GOLD)
		pending_label.add_theme_font_size_override("font_size", 14)
		stack.add_child(pending_label)
		if incoming:
			var actions := HBoxContainer.new()
			actions.add_theme_constant_override("separation", 8)
			stack.add_child(actions)
			var accept_button := _make_button("قبول دعوت و شروع", Color("#287c68"), CREAM)
			accept_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			accept_button.custom_minimum_size.y = 48
			accept_button.pressed.connect(func(): _accept_meaning_match_invite(match_id))
			actions.add_child(accept_button)
			var decline_button := _make_button("رد دعوت", Color("#713e3b"), CREAM)
			decline_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			decline_button.custom_minimum_size.y = 48
			decline_button.pressed.connect(func(): _decline_meaning_match_invite(match_id))
			actions.add_child(decline_button)
		return

	if match_status in ["declined", "expired"]:
		var closed_label := Label.new()
		closed_label.text = "دعوت توسط حریف رد شد." if match_status == "declined" and str(match_data.get("player_one", "")) == CloudAccount.user_id else ("مهلت دعوت به پایان رسید." if match_status == "expired" else "دعوت رد شد.")
		closed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		closed_label.add_theme_color_override("font_color", MUTED)
		stack.add_child(closed_label)
		return

	var round_no := int(match_data.get("current_round", 1))
	var my_score := int(match_data.get("player_one_score", 0)) if str(match_data.get("player_one", "")) == CloudAccount.user_id else int(match_data.get("player_two_score", 0))
	var opponent_score := int(match_data.get("player_two_score", 0)) if str(match_data.get("player_one", "")) == CloudAccount.user_id else int(match_data.get("player_one_score", 0))
	var score_label := Label.new()
	score_label.text = "راند %s از ۱۰     امتیاز تو: %s     حریف: %s" % [_format_number(round_no), _format_number(my_score), _format_number(opponent_score)]
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_color_override("font_color", GOLD)
	score_label.add_theme_font_size_override("font_size", 15)
	stack.add_child(score_label)

	var status_label := Label.new()
	if finished:
		var winners_value: Variant = match_data.get("winner_ids", [])
		var winners: Array = winners_value if winners_value is Array else []
		var result_text := "مساوی" if winners.size() == 2 else ("پیروزی تو" if winners.has(CloudAccount.user_id) else "پایان مسابقه")
		if str(match_data.get("status", "")) == "forfeit":
			result_text = "پایان با تسلیم حریف" if winners.has(CloudAccount.user_id) else "باخت بر اثر تسلیم"
		status_label.text = result_text
	else:
		var is_my_turn := bool(match_data.get("is_my_turn", false))
		var turn_status := str(match_data.get("my_turn_status", "waiting"))
		if is_my_turn and turn_status == "waiting":
			status_label.text = "نوبت توست، وارد مسابقه شو"
		elif is_my_turn and turn_status == "active":
			status_label.text = "نوبت تو در حال انجام است"
		else:
			status_label.text = "در انتظار نوبت تو، حریف در حال بازی است"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", TEAL if finished else (GOLD if bool(match_data.get("is_my_turn", false)) else MUTED))
	stack.add_child(status_label)

	var open_button := _make_button("مشاهدهٔ نتیجه" if finished else ("ورود به نوبت" if bool(match_data.get("is_my_turn", false)) else "مشاهدهٔ مسابقه"), Color("#254c43") if not finished else PANEL_ALT, CREAM)
	open_button.custom_minimum_size.y = 50
	open_button.pressed.connect(func(): _show_meaning_match(match_id))
	stack.add_child(open_button)


func _show_friends(tab: String = "friends") -> void:
	if guest_mode or not CloudAccount.is_authenticated():
		_set_status("برای استفاده از بخش دوستان، وارد حساب بازی شو.", GOLD)
		return
	friends_active_tab = tab if tab in ["friends", "incoming", "outgoing"] else "friends"
	current_page = "friends"
	friend_unread_badges.clear()
	_clear_content()
	var heading := Label.new()
	heading.text = "دوستان"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", GOLD)
	content_box.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "ارتباط، گفت‌وگو و رقابت با بازیکنان موردعلاقه‌ات"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", MUTED)
	content_box.add_child(subtitle)

	var search_panel := _panel(TEAL)
	content_box.add_child(search_panel)
	var search_box := VBoxContainer.new()
	search_box.add_theme_constant_override("separation", 8)
	search_panel.add_child(search_box)
	var search_title := Label.new()
	search_title.text = "پیدا کردن بازیکن"
	search_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	search_title.add_theme_color_override("font_color", GOLD)
	search_title.add_theme_font_size_override("font_size", 16)
	search_box.add_child(search_title)
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 7)
	search_box.add_child(search_row)
	var tag_input := LineEdit.new()
	tag_input.placeholder_text = "تگ بازیکن، مانند BLD-12345678"
	tag_input.custom_minimum_size.y = 48
	tag_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_input(tag_input)
	search_row.add_child(tag_input)
	var search_button := _make_button("جست‌وجو", Color("#287c68"), CREAM)
	search_button.custom_minimum_size = Vector2(92, 48)
	search_button.pressed.connect(func(): _search_friend_by_tag(tag_input.text))
	search_row.add_child(search_button)
	tag_input.text_submitted.connect(func(value: String): _search_friend_by_tag(value))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	content_box.add_child(tabs)
	var tab_specs := [
		["friends", "دوستان من"],
		["incoming", "درخواست‌های دریافتی"],
		["outgoing", "درخواست‌های ارسالی"]
	]
	for spec in tab_specs:
		var tab_key := str(spec[0])
		var tab_button := _make_button(str(spec[1]), Color("#287c68") if friends_active_tab == tab_key else PANEL_ALT, CREAM if friends_active_tab == tab_key else MUTED)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.custom_minimum_size.y = 44
		tab_button.add_theme_font_size_override("font_size", 11)
		tab_button.pressed.connect(func(): _show_friends(tab_key))
		tabs.add_child(tab_button)

	var status := Label.new()
	status.text = "در حال دریافت فهرست دوستان..."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", MUTED)
	content_box.add_child(status)
	var result: Dictionary = await CloudAccount.get_friends_data()
	if current_page != "friends" or not is_instance_valid(status):
		return
	status.queue_free()
	if not result.get("ok", false):
		_set_status(str(result.get("error", "دریافت دوستان انجام نشد.")), RED)
		return
	var rows: Array = []
	match friends_active_tab:
		"incoming": rows = result.get("incoming", [])
		"outgoing": rows = result.get("outgoing", [])
		_: rows = result.get("friends", [])
	var counts: Dictionary = result.get("counts", {})
	var count_label := Label.new()
	count_label.text = "دوستان: %s   ·   دریافتی: %s   ·   ارسالی: %s" % [
		_format_number(int(counts.get("friends", 0))),
		_format_number(int(counts.get("incoming", 0))),
		_format_number(int(counts.get("outgoing", 0)))
	]
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 12)
	count_label.add_theme_color_override("font_color", GOLD)
	content_box.add_child(count_label)
	if rows.is_empty():
		var empty := Label.new()
		match friends_active_tab:
			"incoming": empty.text = "درخواست دوستی دریافتی نداری."
			"outgoing": empty.text = "درخواست دوستی ارسالی نداری."
			_: empty.text = "هنوز دوستی نداری. با جست‌وجوی تگ بازیکن، اولین دوستت را پیدا کن."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", MUTED)
		empty.custom_minimum_size.y = 90
		content_box.add_child(empty)
	else:
		for item in rows:
			if item is Dictionary:
				_add_friend_list_card(item, friends_active_tab)
	var back := _make_button("بازگشت به مراحل", PANEL_ALT, CREAM)
	back.pressed.connect(_show_map)
	content_box.add_child(back)

func _create_friend_unread_badge(unread_count: int) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(32, 32)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#e53935")
	badge_style.set_corner_radius_all(16)
	badge.add_theme_stylebox_override("panel", badge_style)
	var count_label := Label.new()
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 12)
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_font_override("font", get_theme_default_font())
	count_label.text = _format_number(unread_count)
	badge.add_child(count_label)
	badge.visible = unread_count > 0
	return badge


func _refresh_friend_unread_badges() -> void:
	if current_page != "friends" or friends_active_tab != "friends" or friend_unread_poll_busy:
		return
	if friend_unread_badges.is_empty():
		return
	friend_unread_poll_busy = true
	var result: Dictionary = await CloudAccount.get_friends_data()
	friend_unread_poll_busy = false
	if current_page != "friends" or friends_active_tab != "friends" or not result.get("ok", false):
		return
	var unread_by_friendship: Dictionary = {}
	for item in result.get("friends", []):
		if item is Dictionary:
			unread_by_friendship[str(item.get("id", ""))] = int(item.get("unread_count", 0))
	for friendship_id in friend_unread_badges.keys():
		var badge: PanelContainer = friend_unread_badges[friendship_id]
		if not is_instance_valid(badge):
			friend_unread_badges.erase(friendship_id)
			continue
		var unread_count := int(unread_by_friendship.get(str(friendship_id), 0))
		badge.visible = unread_count > 0
		var count_label := badge.get_child(0) as Label
		if count_label != null:
			count_label.text = _format_number(unread_count)


func _add_friend_list_card(item: Dictionary, mode: String) -> void:
	var profile: Dictionary = item.get("profile", {})
	var friend_id := str(item.get("friend_id", ""))
	var friendship_id := str(item.get("id", ""))
	var card := _panel(TEAL if mode == "friends" else GOLD)
	content_box.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	card.add_child(stack)
	var identity_row := HBoxContainer.new()
	identity_row.add_theme_constant_override("separation", 9)
	stack.add_child(identity_row)
	var avatar := _build_avatar_widget(str(profile.get("avatar_path", "")), str(profile.get("equipped_frame_id", "frame_default")), 58, str(profile.get("equipped_avatar_id", "")))
	identity_row.add_child(avatar)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	identity_row.add_child(info)
	var name_label := Label.new()
	name_label.text = _player_name_with_badges(profile)
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", CREAM)
	info.add_child(name_label)
	var detail := Label.new()
	detail.text = "سطح %s  ·  %s  ·  %s" % [
		_format_number(int(profile.get("experience_level", 1))),
		str(profile.get("player_tag", "بدون تگ")),
		"آنلاین" if bool(item.get("is_online", false)) else "آفلاین"
	]
	detail.add_theme_font_size_override("font_size", 11)
	detail.add_theme_color_override("font_color", GOLD)
	info.add_child(detail)
	if mode == "friends":
		var unread_badge := _create_friend_unread_badge(int(item.get("unread_count", 0)))
		identity_row.add_child(unread_badge)
		friend_unread_badges[friendship_id] = unread_badge
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	stack.add_child(actions)
	if mode == "incoming":
		var accept := _make_button("پذیرش", Color("#287c68"), CREAM)
		accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		accept.pressed.connect(func(): _respond_to_friend_request(friendship_id, true, "incoming"))
		actions.add_child(accept)
		var decline := _make_button("رد درخواست", Color("#70413b"), CREAM)
		decline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		decline.pressed.connect(func(): _respond_to_friend_request(friendship_id, false, "incoming"))
		actions.add_child(decline)
	elif mode == "outgoing":
		var pending := _make_button("در انتظار پاسخ", Color("#4b5148"), MUTED)
		pending.disabled = true
		pending.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(pending)
	else:
		var chat := _make_button("گفت‌وگو", Color("#287c68"), CREAM)
		chat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chat.pressed.connect(func(): _open_friend_chat(friendship_id, friend_id, profile, "friends"))
		actions.add_child(chat)
		var remove := _make_button("حذف دوست", Color("#70413b"), CREAM)
		remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		remove.pressed.connect(func(): _confirm_remove_friend(friendship_id, str(profile.get("display_name", "این بازیکن"))))
		actions.add_child(remove)
	var profile_button_small := _make_button("مشاهده پروفایل", PANEL_ALT, CREAM)
	profile_button_small.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_button_small.pressed.connect(func():
		public_profile_return_page = "friends"
		_show_public_profile(friend_id)
	)
	actions.add_child(profile_button_small)

func _search_friend_by_tag(raw_tag: String) -> void:
	var tag := raw_tag.strip_edges().to_upper().replace("#", "")
	var persian_digits := ["۰","۱","۲","۳","۴","۵","۶","۷","۸","۹"]
	for index in range(persian_digits.size()):
		tag = tag.replace(persian_digits[index], str(index))
	var result: Dictionary = await CloudAccount.search_friend_by_tag(tag)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "بازیکنی با این تگ پیدا نشد.")), RED)
		return
	var profile: Dictionary = result.get("profile", {})
	var target_id := str(profile.get("user_id", ""))
	if target_id.is_empty():
		return
	public_profile_return_page = "friends"
	_show_public_profile(target_id)

func _send_friend_request_from_profile(target_user_id: String) -> void:
	var result: Dictionary = await CloudAccount.send_friend_request(target_user_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال درخواست دوستی انجام نشد.")), RED)
		return
	_set_status("درخواست دوستی ارسال شد.", GREEN)
	_show_public_profile(target_user_id)

func _respond_to_friend_request(friendship_id: String, accept: bool, return_page: String = "friends", target_user_id: String = "") -> void:
	var result: Dictionary = await CloudAccount.respond_friend_request(friendship_id, accept)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ثبت پاسخ درخواست انجام نشد.")), RED)
		return
	_set_status("درخواست دوستی پذیرفته شد." if accept else "درخواست دوستی رد شد.", GREEN if accept else MUTED)
	if return_page == "public_profile" and not target_user_id.is_empty():
		_show_public_profile(target_user_id)
	else:
		_show_friends("incoming")

func _confirm_remove_friend(friendship_id: String, friend_name: String) -> void:
	var confirm := ConfirmationDialog.new()
	confirm.title = "حذف دوست"
	confirm.dialog_text = "دوستی با «%s» حذف شود؟ گفت‌وگوی ذخیره‌شده نیز حذف خواهد شد." % friend_name
	confirm.ok_button_text = "حذف دوستی"
	confirm.cancel_button_text = "انصراف"
	add_child(confirm)
	confirm.confirmed.connect(func():
		var result: Dictionary = await CloudAccount.remove_friend(friendship_id)
		if not result.get("ok", false):
			_set_status(str(result.get("error", "حذف دوستی انجام نشد.")), RED)
		else:
			_set_status("دوستی حذف شد.", GREEN)
			_show_friends("friends")
		if is_instance_valid(confirm):
			confirm.queue_free()
	)
	confirm.canceled.connect(func():
		if is_instance_valid(confirm):
			confirm.queue_free()
	)
	confirm.popup_centered(Vector2i(360, 190))

func _open_friend_chat(friendship_id: String, friend_id: String, profile: Dictionary, return_page: String = "friends") -> void:
	if friendship_id.is_empty() or friend_id.is_empty():
		_set_status("شناسه گفت‌وگو معتبر نیست.", RED)
		return
	friend_chat_friendship_id = friendship_id
	friend_chat_user_id = friend_id
	friend_chat_profile = profile.duplicate(true)
	friend_chat_return_page = return_page
	current_page = "friend_chat"
	_clear_content()
	content_box.mouse_filter = Control.MOUSE_FILTER_PASS
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 9)
	content_box.add_child(header)
	var avatar := _build_avatar_widget(str(profile.get("avatar_path", "")), str(profile.get("equipped_frame_id", "frame_default")), 58, str(profile.get("equipped_avatar_id", "")))
	header.add_child(avatar)
	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(title_stack)
	var title := Label.new()
	title.text = _player_name_with_badges(profile)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", GOLD)
	title_stack.add_child(title)
	var tag := Label.new()
	tag.text = str(profile.get("player_tag", "دوست بلدی؟"))
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", MUTED)
	title_stack.add_child(tag)
	var refresh := _make_button("تازه‌سازی", PANEL_ALT, CREAM)
	refresh.custom_minimum_size = Vector2(76, 40)
	refresh.size_flags_horizontal = Control.SIZE_SHRINK_END
	refresh.add_theme_font_size_override("font_size", 10)
	refresh.clip_text = false
	refresh.pressed.connect(_refresh_friend_chat)
	header.add_child(refresh)
	var sticker_button := _make_button("استیکر", Color("#765a31"), GOLD)
	sticker_button.custom_minimum_size = Vector2(64, 40)
	sticker_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	sticker_button.add_theme_font_size_override("font_size", 11)
	sticker_button.clip_text = false
	sticker_button.pressed.connect(_show_friend_sticker_picker)
	header.add_child(sticker_button)

	var challenge_row := HBoxContainer.new()
	challenge_row.add_theme_constant_override("separation", 7)
	content_box.add_child(challenge_row)
	var duel := _make_button("دعوت بازی دونفره", Color("#765a31"), CREAM)
	duel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duel.add_theme_font_size_override("font_size", 12)
	duel.pressed.connect(_send_friend_duel_invite)
	challenge_row.add_child(duel)
	var meaning := _make_button("چالش معنی کلمات", Color("#385b75"), CREAM)
	meaning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meaning.add_theme_font_size_override("font_size", 12)
	meaning.pressed.connect(func(): _start_meaning_match(friend_chat_user_id))
	challenge_row.add_child(meaning)

	# Keep the profile/header and composer outside this dedicated message scroller.
	friend_chat_scroll = ScrollContainer.new()
	friend_chat_scroll.name = "FriendChatMessagesScroll"
	friend_chat_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	friend_chat_scroll.custom_minimum_size = Vector2(0, 120)
	friend_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	friend_chat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	friend_chat_scroll.follow_focus = false
	friend_chat_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	content_box.add_child(friend_chat_scroll)
	friend_chat_messages_box = VBoxContainer.new()
	friend_chat_messages_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	friend_chat_messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friend_chat_messages_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	friend_chat_messages_box.add_theme_constant_override("separation", 8)
	friend_chat_scroll.add_child(friend_chat_messages_box)

	chat_status_label = Label.new()
	chat_status_label.text = "پیام‌ها به‌صورت خصوصی بین شما و دوستت نمایش داده می‌شوند."
	chat_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chat_status_label.add_theme_font_size_override("font_size", 11)
	chat_status_label.add_theme_color_override("font_color", MUTED)
	content_box.add_child(chat_status_label)
	var composer := HBoxContainer.new()
	composer.add_theme_constant_override("separation", 6)
	composer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(composer)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "پیامت را بنویس..."
	chat_input.custom_minimum_size.y = 48
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_input(chat_input)
	chat_input.text_submitted.connect(func(_value: String): _send_friend_chat_message())
	composer.add_child(chat_input)
	var send := _make_button("ارسال", Color("#287c68"), CREAM)
	send.custom_minimum_size = Vector2(72, 48)
	send.pressed.connect(_send_friend_chat_message)
	composer.add_child(send)
	var back := _make_button("بازگشت", PANEL_ALT, CREAM)
	back.pressed.connect(_return_from_friend_chat)
	content_box.add_child(back)

	await _refresh_friend_chat()
	if current_page == "friend_chat":
		if friend_chat_poll_timer == null:
			friend_chat_poll_timer = Timer.new()
			friend_chat_poll_timer.wait_time = 4.0
			friend_chat_poll_timer.one_shot = false
			friend_chat_poll_timer.timeout.connect(_refresh_friend_chat)
			add_child(friend_chat_poll_timer)
		friend_chat_poll_timer.start()

func _return_from_friend_chat() -> void:
	if friend_chat_poll_timer != null:
		friend_chat_poll_timer.stop()
	if friend_chat_return_page == "public_profile":
		_show_public_profile(friend_chat_user_id)
	else:
		_show_friends("friends")

func _send_friend_duel_invite() -> void:
	if friend_chat_user_id.is_empty():
		return
	var result: Dictionary = await CloudAccount.send_duel_invite(friend_chat_user_id)
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال دعوت بازی انجام نشد.")), RED)
	else:
		_set_status("درخواست بازی برای دوستت ارسال شد؛ بازی پس از پذیرش او آغاز می‌شود.", GREEN)

func _refresh_friend_chat() -> void:
	if current_page != "friend_chat" or friend_chat_poll_busy or friend_chat_friendship_id.is_empty():
		return
	if friend_chat_messages_box == null or not is_instance_valid(friend_chat_messages_box):
		return
	friend_chat_poll_busy = true
	var result: Dictionary = await CloudAccount.get_friend_messages(friend_chat_friendship_id)
	friend_chat_poll_busy = false
	if current_page != "friend_chat" or friend_chat_messages_box == null or not is_instance_valid(friend_chat_messages_box):
		return
	if not result.get("ok", false):
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = str(result.get("error", "دریافت پیام‌ها انجام نشد."))
		return
	var should_follow_latest := true
	if friend_chat_scroll != null and is_instance_valid(friend_chat_scroll):
		var message_bar := friend_chat_scroll.get_v_scroll_bar()
		should_follow_latest = message_bar.value >= message_bar.max_value - 48.0
	for child in friend_chat_messages_box.get_children():
		child.queue_free()
	var messages: Array = result.get("messages", [])
	for message in messages:
		if not (message is Dictionary):
			continue
		var own := str(message.get("sender_id", "")) == CloudAccount.user_id
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END if own else BoxContainer.ALIGNMENT_BEGIN
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		friend_chat_messages_box.add_child(row)
		var bubble := _panel(Color("#287c68") if own else Color("#29443e"))
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bubble.custom_minimum_size.x = 150
		row.add_child(bubble)
		var bubble_stack := VBoxContainer.new()
		bubble_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble_stack.add_theme_constant_override("separation", 4)
		bubble.add_child(bubble_stack)
		var body_value: Variant = message.get("body", "")
		var body := str(body_value) if body_value is String else ""
		# Sticker-only messages store body as SQL NULL; never render that null as text.
		if not str(message.get("sticker_id", "")).is_empty() and body.strip_edges().to_lower() == "null":
			body = ""
		if not body.is_empty():
			var body_label := Label.new()
			body_label.text = body
			body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			body_label.add_theme_font_size_override("font_size", 14)
			body_label.add_theme_color_override("font_color", CREAM)
			bubble_stack.add_child(body_label)
		var sticker_value: Variant = message.get("sticker", null)
		if sticker_value is Dictionary:
			var sticker: Dictionary = sticker_value
			var art := _create_sticker_art(
				str(sticker.get("id", "")).trim_prefix("sticker_premium_"),
				_load_sticker_texture(str(sticker.get("asset_path", ""))),
				Vector2(0, 116)
			)
			art.custom_minimum_size = Vector2(0, 116)
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bubble_stack.add_child(art)
		var stamp := Label.new()
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.text = _format_chat_timestamp(str(message.get("created_at", "")))
		if own and not str(message.get("read_at", "")).is_empty():
			stamp.text += "  ·  خوانده‌شده"
		stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		stamp.add_theme_font_size_override("font_size", 9)
		stamp.add_theme_color_override("font_color", Color("#c4d2c8"))
		bubble_stack.add_child(stamp)
	if chat_status_label != null and is_instance_valid(chat_status_label):
		chat_status_label.text = "گفت‌وگوی خصوصی  ·  %d پیام" % messages.size()
	await get_tree().process_frame
	await get_tree().process_frame
	if should_follow_latest and current_page == "friend_chat" and friend_chat_scroll != null and is_instance_valid(friend_chat_scroll):
		friend_chat_scroll.scroll_vertical = int(friend_chat_scroll.get_v_scroll_bar().max_value)

func _send_friend_chat_message() -> void:
	if chat_input == null or not is_instance_valid(chat_input):
		return
	var body := chat_input.text.strip_edges()
	if body.is_empty() or friend_chat_friendship_id.is_empty():
		return
	if body.length() > 1000:
		if chat_status_label != null:
			chat_status_label.text = "متن پیام حداکثر ۱۰۰۰ نویسه است."
		return
	var target_friendship_id := friend_chat_friendship_id
	var result: Dictionary = await CloudAccount.send_friend_message(target_friendship_id, body)
	if current_page != "friend_chat" or friend_chat_friendship_id != target_friendship_id:
		return
	if not result.get("ok", false):
		if chat_status_label != null and is_instance_valid(chat_status_label):
			chat_status_label.text = str(result.get("error", "ارسال پیام انجام نشد."))
		return
	if chat_input != null and is_instance_valid(chat_input):
		chat_input.clear()
	await _refresh_friend_chat()

func _show_friend_sticker_picker() -> void:
	if current_page != "friend_chat" or friend_chat_friendship_id.is_empty():
		return
	var popup := PopupPanel.new()
	popup.name = "FriendOwnedStickerPicker"
	var viewport_size := get_viewport_rect().size
	var popup_width := int(clampf(viewport_size.x - 36.0, 280.0, 420.0))
	var popup_height := int(clampf(viewport_size.y * 0.72, 320.0, 620.0))
	popup.size = Vector2i(popup_width, popup_height)
	var shell := VBoxContainer.new()
	shell.custom_minimum_size = Vector2(popup_width - 24, popup_height - 24)
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 10)
	popup.add_child(shell)
	var title := Label.new()
	title.text = "استیکرهای خریداری‌شده"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", GOLD)
	shell.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 220)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	shell.add_child(scroll)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_STOP
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var loading := Label.new()
	loading.text = "در حال دریافت استیکرها..."
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.add_theme_color_override("font_color", MUTED)
	shell.add_child(loading)
	var close := _make_button("بستن", PANEL_ALT, CREAM)
	close.pressed.connect(popup.hide)
	shell.add_child(close)
	add_child(popup)
	popup.popup_centered()
	var result: Dictionary = await CloudAccount.get_cosmetics_catalog()
	if not is_instance_valid(popup):
		return
	loading.queue_free()
	if not result.get("ok", false):
		var error_label := Label.new()
		error_label.text = str(result.get("error", "دریافت استیکرها ناموفق بود."))
		error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(error_label)
		return
	var owned: Dictionary = {}
	for entry in result.get("owned", []):
		owned[str(entry.get("cosmetic_id", ""))] = true
	var count := 0
	for item in result.get("catalog", []):
		if str(item.get("kind", "")) != "sticker":
			continue
		var sticker_id := str(item.get("id", ""))
		if not owned.has(sticker_id):
			continue
		count += 1
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(132, 142)
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.set_meta("sticker_id", sticker_id)
		var selected_sticker_id := sticker_id
		var tile_touch_state := {"start": Vector2(-1, -1), "dragging": false}
		tile.gui_input.connect(func(event: InputEvent):
			if event is InputEventScreenTouch and event.pressed:
				tile_touch_state["start"] = event.position
				tile_touch_state["dragging"] = false
			elif event is InputEventScreenDrag and tile_touch_state["start"].x >= 0:
				if not tile_touch_state["dragging"] and tile_touch_state["start"].distance_to(event.position) > 8.0:
					tile_touch_state["dragging"] = true
				if tile_touch_state["dragging"]:
					scroll.scroll_vertical = clampi(scroll.scroll_vertical - roundi(event.relative.y), 0, int(scroll.get_v_scroll_bar().max_value))
					tile.accept_event()
		)
		tile.pressed.connect(func():
			if tile_touch_state["dragging"]:
				tile_touch_state["start"] = Vector2(-1, -1)
				tile_touch_state["dragging"] = false
				return
			if is_instance_valid(popup):
				popup.hide()
				popup.queue_free()
			_send_friend_chat_sticker(selected_sticker_id)
		)
		var tile_style := StyleBoxFlat.new()
		tile_style.bg_color = Color("#183b34")
		tile_style.border_color = Color("#b99755")
		tile_style.set_border_width_all(1)
		tile_style.set_corner_radius_all(14)
		tile.add_theme_stylebox_override("normal", tile_style)
		var tile_body := VBoxContainer.new()
		tile_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tile_body)
		var art := _create_sticker_art(sticker_id.trim_prefix("sticker_premium_"), _load_sticker_texture(str(item.get("asset_path", ""))), Vector2(0, 98))
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile_body.add_child(art)
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = str(item.get("display_name", "استیکر"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", CREAM)
		tile_body.add_child(label)
		grid.add_child(tile)
	if count == 0:
		var empty := Label.new()
		empty.text = "هنوز استیکری خریداری نکرده‌ای."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", MUTED)
		grid.add_child(empty)

func _send_friend_chat_sticker(sticker_id: String) -> void:
	if friend_chat_friendship_id.is_empty() or sticker_id.is_empty():
		return
	var target_friendship_id := friend_chat_friendship_id
	var result: Dictionary = await CloudAccount.send_friend_sticker(target_friendship_id, sticker_id)
	if current_page != "friend_chat" or friend_chat_friendship_id != target_friendship_id:
		return
	if not result.get("ok", false):
		_set_status(str(result.get("error", "ارسال استیکر انجام نشد.")), RED)
		return
	await _refresh_friend_chat()


func _format_chat_timestamp(value: String) -> String:
	if value.strip_edges().is_empty():
		return ""
	var parsed := Time.get_datetime_dict_from_datetime_string(value, true)
	if parsed.is_empty():
		return ""
	return "%02d:%02d" % [int(parsed.get("hour", 0)), int(parsed.get("minute", 0))]


func _ping_friend_presence() -> void:
	if friend_presence_ping_busy or not CloudAccount.is_authenticated():
		return
	friend_presence_ping_busy = true
	await CloudAccount.ping_friend_presence()
	friend_presence_ping_busy = false
