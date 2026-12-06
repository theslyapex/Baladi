extends Node

const SUPABASE_URL := "https://srfldjfrzmtnlabusssq.supabase.co"
const SUPABASE_KEY := "sb_publishable_UW2Wzzp8Y-KKd82nZHQUKA_RGl876RB"
const AUTH_PATH := SUPABASE_URL + "/auth/v1"
const GAME_API := SUPABASE_URL + "/functions/v1/baladi-game"
const AUTH_SAVE_PATH := "user://baladi_auth.cfg"
const PUSH_SAVE_PATH := "user://baladi_push.cfg"
var fcm_token := ""

var access_token := ""
var refresh_token := ""
var user_id := ""
var user_email := ""
var display_name := ""
var expires_at := 0
var game_session_id := ""
signal refresh_completed
var refresh_in_progress := false
var last_refresh_result: Dictionary = {"ok": false, "error": "تمدید نشست انجام نشد."}

func is_authenticated() -> bool:
	return not access_token.is_empty() and not user_id.is_empty()

func accept_external_session(session_json: String) -> void:
	var parsed = JSON.parse_string(session_json)
	if not parsed is Dictionary:
		return
	var session: Dictionary = parsed
	if str(session.get("access_token", "")).is_empty() or str(session.get("refresh_token", "")).is_empty():
		return
	_accept_session(session)

func has_saved_session() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(AUTH_SAVE_PATH) != OK:
		return false
	return not str(cfg.get_value("auth", "refresh_token", "")).is_empty()

func _headers(with_auth: bool = false) -> PackedStringArray:
	var result := PackedStringArray([
		"Content-Type: application/json",
		"apikey: " + SUPABASE_KEY
	])
	if with_auth and not access_token.is_empty():
		result.append("Authorization: Bearer " + access_token)
	return result

func _request_json(url: String, method: int, headers: PackedStringArray, payload: Dictionary) -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 25.0
	add_child(request)
	var request_error := request.request(url, headers, method, JSON.stringify(payload))
	if request_error != OK:
		request.queue_free()
		return {"ok": false, "error": "اتصال اینترنت برقرار نشد."}
	var response: Array = await request.request_completed
	request.queue_free()
	var request_result := int(response[0])
	var response_code := int(response[1])
	var raw_body: PackedByteArray = response[3]
	var response_text := raw_body.get_string_from_utf8()
	var parsed = JSON.parse_string(response_text)
	if request_result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "error": "ارتباط با سرور برقرار نشد. اتصال اینترنت یا دسترسی شبکه را بررسی کن.", "request_result": request_result, "status": response_code}
	if response_code < 200 or response_code >= 300:
		var message := "سرور درخواست را نپذیرفت (کد %d)." % response_code
		if parsed is Dictionary:
			for key in ["msg", "message", "error_description", "error", "error_code", "code"]:
				if parsed.has(key) and not str(parsed[key]).strip_edges().is_empty():
					message = str(parsed[key])
					break
		return {"ok": false, "error": message, "status": response_code, "response": response_text}
	if parsed is Dictionary:
		return {"ok": true, "data": parsed}
	return {"ok": false, "error": "پاسخ سرور قابل خواندن نیست."}

func _accept_session(data: Dictionary) -> void:
	var next_access_token := str(data.get("access_token", ""))
	if not next_access_token.is_empty():
		access_token = next_access_token
	var next_refresh_token := str(data.get("refresh_token", ""))
	if not next_refresh_token.is_empty():
		refresh_token = next_refresh_token
	expires_at = int(data.get("expires_at", Time.get_unix_time_from_system() + int(data.get("expires_in", 3600))))
	var user: Dictionary = data.get("user", {})
	if not user.is_empty():
		var next_user_id := str(user.get("id", ""))
		if not next_user_id.is_empty():
			user_id = next_user_id
		var next_email := str(user.get("email", ""))
		if not next_email.is_empty():
			user_email = next_email
		var metadata: Dictionary = user.get("user_metadata", {})
		var next_display_name := str(metadata.get("full_name", metadata.get("name", "")))
		if not next_display_name.is_empty():
			display_name = next_display_name
	_save_auth()

func _refresh_saved_session() -> Dictionary:
	if refresh_in_progress:
		await refresh_completed
		return last_refresh_result.duplicate(true)
	if refresh_token.is_empty():
		last_refresh_result = {"ok": false, "error": "نشست ذخیره‌شده‌ای برای بازیابی وجود ندارد."}
		return last_refresh_result
	refresh_in_progress = true
	var token_used := refresh_token
	var result: Dictionary = {}
	for attempt in range(2):
		result = await _request_json(AUTH_PATH + "/token?grant_type=refresh_token", HTTPClient.METHOD_POST, _headers(), {
			"refresh_token": token_used
		})
		if result.get("ok", false):
			break
		var retry_status := int(result.get("status", 0))
		var retryable := retry_status == 0 or retry_status in [408, 425, 429] or retry_status >= 500
		if attempt == 0 and retryable:
			await get_tree().create_timer(1.5).timeout
			continue
		break
	if result.get("ok", false):
		var session_data: Dictionary = result.data.duplicate(true)
		# Keep the existing refresh credential if the provider omits it in a partial response.
		if str(session_data.get("refresh_token", "")).is_empty():
			session_data["refresh_token"] = token_used
		_accept_session(session_data)
		last_refresh_result = {"ok": is_authenticated()}
		if not last_refresh_result.ok:
			last_refresh_result["error"] = "پاسخ بازیابی نشست ناقص بود."
	else:
		var status := int(result.get("status", 0))
		var message := str(result.get("error", "")).to_lower()
		var explicit_invalid_refresh := message.contains("invalid refresh token") or message.contains("refresh token not found") or message.contains("refresh_token_not_found")
		# A reused-token response can be caused by a concurrent refresh. Never erase credentials for it.
		if status in [400, 401, 403] and explicit_invalid_refresh:
			_clear_auth()
		last_refresh_result = result.duplicate(true)
	refresh_in_progress = false
	refresh_completed.emit()
	return last_refresh_result.duplicate(true)

func _save_auth() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("auth", "refresh_token", refresh_token)
	cfg.set_value("auth", "access_token", access_token)
	cfg.set_value("auth", "expires_at", expires_at)
	cfg.set_value("auth", "user_id", user_id)
	cfg.set_value("auth", "email", user_email)
	cfg.save(AUTH_SAVE_PATH)

func _clear_auth() -> void:
	access_token = ""
	refresh_token = ""
	user_id = ""
	user_email = ""
	display_name = ""
	expires_at = 0
	game_session_id = ""
	var cfg := ConfigFile.new()
	cfg.save(AUTH_SAVE_PATH)

func sign_in(email: String, password: String) -> Dictionary:
	var result := await _request_json(AUTH_PATH + "/token?grant_type=password", HTTPClient.METHOD_POST, _headers(), {
		"email": email.strip_edges().to_lower(),
		"password": password
	})
	if not result.ok:
		return result
	_accept_session(result.data)
	return {"ok": true, "email": user_email}

func sign_up(email: String, password: String, full_name: String, referral_code: String = "") -> Dictionary:
	var signup_data := {"full_name": full_name.strip_edges()}
	if not referral_code.strip_edges().is_empty():
		signup_data["referral_code"] = referral_code.strip_edges().to_upper()
	var result := await _request_json(AUTH_PATH + "/signup", HTTPClient.METHOD_POST, _headers(), {
		"email": email.strip_edges().to_lower(),
		"password": password,
		"data": signup_data
	})
	if not result.ok:
		# Only show a duplicate-account error when Supabase explicitly returns one.
		# Do not probe auth.users or infer account existence from obfuscated 2xx responses.
		var error_payload = JSON.parse_string(str(result.get("response", "")))
		if error_payload is Dictionary:
			var error_code := str(error_payload.get("code", error_payload.get("error_code", ""))).to_lower()
			var error_message := str(error_payload.get("msg", error_payload.get("message", error_payload.get("error_description", "")))).to_lower()
			if error_code in ["user_already_exists", "email_exists", "user_already_registered"] or error_message in ["user already registered", "user already exists", "email already registered"]:
				return {"ok": false, "error": "این ایمیل از قبل حساب دارد. از بخش ورود به حساب استفاده کن."}
		return result
	var data: Dictionary = result.data
	if data.has("access_token") and data.has("refresh_token"):
		_accept_session(data)
		return {"ok": true, "confirmed": true}
	# Supabase intentionally returns a generic response for some existing accounts.
	# A 2xx response without a session does not prove that a new account was created
	# or that a confirmation email was actually delivered.
	return {"ok": true, "confirmed": false, "confirmation_pending": true}

func restore_session() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(AUTH_SAVE_PATH) != OK:
		return false
	refresh_token = str(cfg.get_value("auth", "refresh_token", ""))
	if refresh_token.is_empty():
		return false
	var result: Dictionary = await _refresh_saved_session()
	return bool(result.get("ok", false)) and is_authenticated()

func _refresh_if_needed() -> bool:
	if not refresh_token.is_empty() and (access_token.is_empty() or expires_at <= Time.get_unix_time_from_system() + 90):
		var result: Dictionary = await _refresh_saved_session()
		return bool(result.get("ok", false)) and is_authenticated()
	return is_authenticated() and expires_at > Time.get_unix_time_from_system() + 90

func api(action: String, extra: Dictionary = {}) -> Dictionary:
	var session_valid: bool = await _refresh_if_needed()
	if not session_valid:
		return {"ok": false, "error": "نشست حساب کاربری منقضی شده است. دوباره وارد شو."}
	var payload := {"action": action}
	for key in extra:
		payload[key] = extra[key]
	var result: Dictionary = await _request_json(GAME_API, HTTPClient.METHOD_POST, _headers(true), payload)
	if not result.ok and int(result.get("status", 0)) == 401 and not refresh_token.is_empty():
		# A server-side JWT rejection can occur before the locally cached expiry time.
		# Refresh once, then retry the same action only after the auth layer rejected it.
		var refresh_result: Dictionary = await _refresh_saved_session()
		if refresh_result.get("ok", false) and is_authenticated():
			result = await _request_json(GAME_API, HTTPClient.METHOD_POST, _headers(true), payload)
	if not result.ok:
		return result
	var data: Dictionary = result.data
	if not data.get("ok", false):
		return {"ok": false, "error": str(data.get("error", "عملیات انجام نشد."))}
	return data

func buy_proverb_letter_hint(level: int, letter: String) -> Dictionary:
	return await api("proverb_letter_hint", {"level": level, "letter": letter})

func complete_proverb(level: int) -> Dictionary:
	return await api("proverb_complete", {"level": level})

func get_proverb_progress() -> Dictionary:
	return await api("proverb_progress_get")

func save_proverb_progress(completed_levels: Array) -> Dictionary:
	return await api("proverb_progress_save", {"completed_levels": completed_levels})

func start_game_session() -> Dictionary:
	var result := await api("start_session")
	if result.ok:
		game_session_id = str(result.get("session", {}).get("id", ""))
	return result

func touch_session() -> Dictionary:
	if game_session_id.is_empty():
		return {"ok": false, "error": "نشست بازی فعال نیست."}
	return await api("touch_session", {"session_id": game_session_id})

func end_session() -> Dictionary:
	if game_session_id.is_empty():
		return {"ok": true}
	var result := await api("end_session", {"session_id": game_session_id})
	game_session_id = ""
	return result

func complete_level(level: int) -> Dictionary:
	return await api("complete_level", {"level": level, "session_id": game_session_id})

func use_hint(word: String, level: int) -> Dictionary:
	return await api("use_hint", {"word": word, "level": level, "session_id": game_session_id})

func update_profile_name(new_name: String) -> Dictionary:
	var result: Dictionary = await api("update_profile", {"display_name": new_name.strip_edges()})
	if result.get("ok", false):
		display_name = new_name.strip_edges()
	return result

func delete_account() -> Dictionary:
	var result: Dictionary = await api("delete_account", {"confirm": true})
	if result.get("ok", false):
		_clear_auth()
	return result

func daily_checkin() -> Dictionary:
	return await api("daily_checkin")

func daily_wheel(spin: bool = false) -> Dictionary:
	return await api("daily_wheel", {"spin": spin})

func use_hint_clue(hint_type: String, level: int, clue_key: String) -> Dictionary:
	return await api("hint_clue", {
		"hint_type": hint_type,
		"level": level,
		"session_id": game_session_id,
		"clue_key": clue_key
	})

func record_word_found(word: String, level: int) -> Dictionary:
	return await api("word_found", {"word": word, "level": level, "session_id": game_session_id})

func get_word_treasure() -> Dictionary:
	return await api("word_treasure_get")

func claim_word_treasure_reward(threshold: int) -> Dictionary:
	return await api("word_treasure_claim", {"threshold": threshold})

func get_active_duel() -> Dictionary:
	return await api("active_duel")

func get_duel_invites() -> Dictionary:
	return await api("duel_invites_list")

func send_duel_invite(recipient_id: String) -> Dictionary:
	return await api("send_duel_invite", {"recipient_id": recipient_id})

func send_duel_invite_by_tag(player_tag: String) -> Dictionary:
	return await api("send_duel_invite_by_tag", {"player_tag": player_tag})

func matchmaking_join() -> Dictionary:
	return await api("matchmaking_join")

func matchmaking_status() -> Dictionary:
	return await api("matchmaking_status")

func matchmaking_cancel() -> Dictionary:
	return await api("matchmaking_cancel")

func accept_duel_invite(invite_id: String) -> Dictionary:
	return await api("accept_duel_invite", {"invite_id": invite_id})

func decline_duel_invite(invite_id: String) -> Dictionary:
	return await api("decline_duel_invite", {"invite_id": invite_id})

func enter_duel(match_id: String) -> Dictionary:
	return await api("duel_enter", {"match_id": match_id})

func get_duel_state(match_id: String) -> Dictionary:
	return await api("duel_state", {"match_id": match_id})

func get_duel_history() -> Dictionary:
	return await api("duel_history")

func submit_duel_word(match_id: String, word: String) -> Dictionary:
	return await api("duel_submit_word", {"match_id": match_id, "word": word})

func spend_duel_hint(match_id: String, hint_type: String) -> Dictionary:
	return await api("duel_spend_hint", {"match_id": match_id, "hint_type": hint_type})

func fetch_groups(search_text: String = "") -> Dictionary:
	return await api("groups_list", {"search": search_text})

func get_my_group() -> Dictionary:
	return await api("my_group")

func get_group_details(group_id: String) -> Dictionary:
	return await api("group_details", {"group_id": group_id})

func update_group_description(group_id: String, description: String) -> Dictionary:
	return await api("update_group_description", {"group_id": group_id, "description": description})

func update_group_flag(group_id: String, flag_id: int) -> Dictionary:
	return await api("update_group_flag", {"group_id": group_id, "flag_id": flag_id})

func purchase_group_ad(group_id: String, duration_hours: int, ad_title: String, ad_description: String, ad_color: String) -> Dictionary:
	return await api("purchase_group_ad", {
		"group_id": group_id,
		"duration_hours": duration_hours,
		"ad_title": ad_title,
		"ad_description": ad_description,
		"ad_color": ad_color
	})

func create_group(group_name: String, description: String = "") -> Dictionary:
	return await api("create_group", {"name": group_name, "description": description})

func join_group(group_id: String) -> Dictionary:
	return await api("join_group", {"group_id": group_id})

func upgrade_group_capacity(group_id: String, new_capacity: int) -> Dictionary:
	return await api("upgrade_group_capacity", {"group_id": group_id, "new_capacity": new_capacity})
func contribute_to_group(group_id: String, amount: int) -> Dictionary:
	return await api("group_contribute", {"group_id": group_id, "amount": amount})
func claim_group_daily_reward(group_id: String) -> Dictionary:
	return await api("claim_group_daily_reward", {"group_id": group_id})

func set_group_role(group_id: String, target_user_id: String, role: String) -> Dictionary:
	return await api("set_group_role", {"group_id": group_id, "target_user_id": target_user_id, "role": role})

func remove_group_member(group_id: String, target_user_id: String) -> Dictionary:
	return await api("remove_group_member", {"group_id": group_id, "target_user_id": target_user_id})

func transfer_group_leadership(group_id: String, target_user_id: String) -> Dictionary:
	return await api("transfer_group_leadership", {"group_id": group_id, "target_user_id": target_user_id})

func leave_group(group_id: String) -> Dictionary:
	return await api("leave_group", {"group_id": group_id})

func delete_group(group_id: String) -> Dictionary:
	return await api("delete_group", {"group_id": group_id})

func get_group_chat_messages(group_id: String) -> Dictionary:
	return await api("group_chat_list", {"group_id": group_id})

func send_group_chat_message(group_id: String, message_body: String) -> Dictionary:
	return await api("group_chat_send", {"group_id": group_id, "body": message_body})

func send_group_chat_sticker(group_id: String, sticker_id: String) -> Dictionary:
	return await api("group_chat_send", {"group_id": group_id, "sticker_id": sticker_id})

func create_group_duel_request(group_id: String) -> Dictionary:
	return await api("group_duel_request_create", {"group_id": group_id})

func accept_group_duel_request(request_id: String) -> Dictionary:
	return await api("group_duel_request_accept", {"request_id": request_id})

func report_group_chat_message(group_id: String, message_id: int, reason: String) -> Dictionary:
	return await api("report_group_chat_message", {"group_id": group_id, "message_id": message_id, "reason": reason})

func pin_group_chat_message(group_id: String, message_id: int, pinned: bool) -> Dictionary:
	return await api("pin_group_message", {"group_id": group_id, "message_id": message_id, "pinned": pinned})

func delete_group_chat_message(group_id: String, message_id: int) -> Dictionary:
	return await api("delete_group_message", {"group_id": group_id, "message_id": message_id})

func unlock_global_chat() -> Dictionary:
	# Compatibility shim: public chat is free and no server purchase action is needed.
	return {"ok": true, "cost": 0, "already_unlocked": true}

func get_global_chat_messages() -> Dictionary:
	return await api("global_chat_list")

func report_global_chat_message(message_id: int, reason: String) -> Dictionary:
	return await api("report_global_chat_message", {"message_id": message_id, "reason": reason})

func send_global_chat_message(message_body: String) -> Dictionary:
	return await api("global_chat_send", {"body": message_body})

func send_global_chat_sticker(sticker_id: String) -> Dictionary:
	return await api("global_chat_send", {"sticker_id": sticker_id})

func get_cosmetics_catalog() -> Dictionary:
	return await api("cosmetics_catalog")

func get_free_coins_status() -> Dictionary:
	return await api("free_coins_status")

func claim_free_coins_instagram() -> Dictionary:
	return await api("claim_free_coins_instagram")

func admin_award_free_coin_task(player_tag: String, task_key: String, reason: String = "") -> Dictionary:
	return await api("admin_free_coin_award", {"player_tag": player_tag.strip_edges().to_upper(), "task_key": task_key, "reason": reason.strip_edges()})

func purchase_cosmetic(cosmetic_id: String) -> Dictionary:
	return await api("purchase_cosmetic", {"cosmetic_id": cosmetic_id})

func purchase_gold_star() -> Dictionary:
	return await api("purchase_gold_star")

func submit_bazaar_purchase(product_id: String, purchase_token: String, order_id: String, developer_payload: String) -> Dictionary:
	if not is_authenticated():
		return {"ok": false, "error": "برای ثبت خرید بازار باید وارد حساب بازی شوی."}
	if product_id.is_empty() or purchase_token.strip_edges().is_empty():
		return {"ok": false, "error": "اطلاعات تراکنش بازار کامل نیست."}
	if developer_payload != "baladi:" + user_id:
		return {"ok": false, "error": "این خرید به حساب فعلی تعلق ندارد."}
	var session_valid: bool = await _refresh_if_needed()
	if not session_valid:
		return {"ok": false, "error": "نشست حساب کاربری منقضی شده است. دوباره وارد شو."}
	var result: Dictionary = await _request_json(
		SUPABASE_URL + "/functions/v1/baladi-bazaar-purchase",
		HTTPClient.METHOD_POST,
		_headers(true),
		{
			"product_id": product_id,
			"purchase_token": purchase_token,
			"order_id": order_id,
			"developer_payload": developer_payload
		}
	)
	if not result.get("ok", false):
		return result
	var data: Dictionary = result.get("data", {})
	if not data.get("ok", false):
		return {"ok": false, "error": str(data.get("error", "اعتبارسنجی خرید بازار ناموفق بود."))}
	return data


func equip_frame(frame_id: String) -> Dictionary:
	return await api("equip_frame", {"frame_id": frame_id})
func equip_avatar(avatar_id: String) -> Dictionary:
	return await api("equip_avatar", {"avatar_id": avatar_id})

func set_avatar_path(avatar_path: String) -> Dictionary:
	return await api("set_avatar_path", {"avatar_path": avatar_path})

func avatar_public_url(avatar_path: String) -> String:
	return SUPABASE_URL + "/storage/v1/object/public/baladi-avatars/" + avatar_path

func upload_avatar(image: Image) -> Dictionary:
	if not is_authenticated():
		return {"ok": false, "error": "برای بارگذاری تصویر باید وارد حساب شوی."}
	var session_valid: bool = await _refresh_if_needed()
	if not session_valid:
		return {"ok": false, "error": "نشست حساب کاربری منقضی شده است. دوباره وارد شو."}
	var bytes := image.save_jpg_to_buffer(0.9)
	if bytes.is_empty():
		return {"ok": false, "error": "تبدیل تصویر پروفایل ناموفق بود."}
	var file_name := "avatar_%d_%d.jpg" % [int(Time.get_unix_time_from_system()), randi()]
	var avatar_path := user_id + "/" + file_name
	var request := HTTPRequest.new()
	request.timeout = 30.0
	add_child(request)
	var headers := PackedStringArray([
		"Authorization: Bearer " + access_token,
		"apikey: " + SUPABASE_KEY,
		"Content-Type: image/jpeg",
		"x-upsert: false"
	])
	var request_error := request.request_raw(
		SUPABASE_URL + "/storage/v1/object/baladi-avatars/" + avatar_path,
		headers,
		HTTPClient.METHOD_POST,
		bytes
	)
	if request_error != OK:
		request.queue_free()
		return {"ok": false, "error": "بارگذاری تصویر شروع نشد."}
	var response: Array = await request.request_completed
	request.queue_free()
	var response_code := int(response[1])
	if response_code < 200 or response_code >= 300:
		var raw: PackedByteArray = response[3]
		var parsed = JSON.parse_string(raw.get_string_from_utf8())
		var message := "بارگذاری تصویر ناموفق بود."
		if parsed is Dictionary:
			message = str(parsed.get("message", parsed.get("error", message)))
		return {"ok": false, "error": message, "status": response_code}
	var saved: Dictionary = await set_avatar_path(avatar_path)
	if not saved.get("ok", false):
		return saved
	saved["avatar_path"] = avatar_path
	return saved

func register_push_token(token: String, device_label: String = "") -> Dictionary:
	if token.strip_edges().is_empty():
		return {"ok": false, "error": "شناسه اعلان خالی است."}
	var result: Dictionary = await api("register_push_token", {
		"fcm_token": token.strip_edges(),
		"platform": "android",
		"device_label": device_label.substr(0, 80)
	})
	if result.get("ok", false):
		fcm_token = token.strip_edges()
		var cfg := ConfigFile.new()
		cfg.set_value("push", "fcm_token", fcm_token)
		cfg.save(PUSH_SAVE_PATH)
	return result

func unregister_push_token() -> Dictionary:
	if fcm_token.is_empty():
		var cfg := ConfigFile.new()
		if cfg.load(PUSH_SAVE_PATH) == OK:
			fcm_token = str(cfg.get_value("push", "fcm_token", ""))
	if fcm_token.is_empty() or not is_authenticated():
		return {"ok": true}
	var result: Dictionary = await api("unregister_push_token", {"fcm_token": fcm_token})
	if result.get("ok", false):
		fcm_token = ""
		var cfg := ConfigFile.new()
		cfg.save(PUSH_SAVE_PATH)
	return result

func fetch_admin_notifications() -> Dictionary:
	return await api("notifications_inbox")

func mark_game_notifications_read(notification_id: String = "") -> Dictionary:
	return await api("notifications_mark_read", {"notification_id": notification_id})

func get_notification_preferences() -> Dictionary:
	return await api("notifications_preferences")

func update_notification_preferences(preferences: Dictionary) -> Dictionary:
	return await api("notifications_preferences_update", {"preferences": preferences})

func get_leaderboard() -> Dictionary:
	return await api("leaderboard")

func get_public_profile(target_user_id: String) -> Dictionary:
	return await api("public_profile", {"user_id": target_user_id})

func get_friends_data() -> Dictionary:
	return await api("friends_data")

func ping_friend_presence() -> Dictionary:
	return await api("friend_presence_ping")

func search_friend_by_tag(player_tag: String) -> Dictionary:
	return await api("friend_search", {"player_tag": player_tag.strip_edges().to_upper()})

func send_friend_request(target_user_id: String) -> Dictionary:
	if target_user_id.strip_edges().is_empty() or target_user_id == user_id:
		return {"ok": false, "error": "شناسه بازیکن معتبر نیست."}
	return await api("friend_request_send", {"target_id": target_user_id})

func respond_friend_request(friendship_id: String, accept: bool) -> Dictionary:
	return await api("friend_request_respond", {"friendship_id": friendship_id, "accept": accept})

func remove_friend(friendship_id: String) -> Dictionary:
	return await api("friend_remove", {"friendship_id": friendship_id})

func get_friend_messages(friendship_id: String) -> Dictionary:
	return await api("friend_messages_list", {"friendship_id": friendship_id})

func send_friend_message(friendship_id: String, message_body: String) -> Dictionary:
	return await api("friend_message_send", {"friendship_id": friendship_id, "body": message_body})

func send_friend_sticker(friendship_id: String, sticker_id: String) -> Dictionary:
	return await api("friend_message_send", {"friendship_id": friendship_id, "sticker_id": sticker_id})

func get_meaning_matches() -> Dictionary:
	return await api("meaning_matches_list")

func create_meaning_match(opponent_id: String) -> Dictionary:
	if opponent_id.strip_edges().is_empty() or opponent_id == user_id:
		return {"ok": false, "error": "شناسه حریف معتبر نیست."}
	return await api("meaning_match_invite", {"opponent_id": opponent_id})

func accept_meaning_match_invite(match_id: String) -> Dictionary:
	return await api("meaning_match_invite_accept", {"match_id": match_id})

func decline_meaning_match_invite(match_id: String) -> Dictionary:
	return await api("meaning_match_invite_decline", {"match_id": match_id})

func start_meaning_turn(match_id: String) -> Dictionary:
	return await api("meaning_turn_start", {"match_id": match_id})

func get_meaning_turn_state(match_id: String) -> Dictionary:
	return await api("meaning_turn_state", {"match_id": match_id})

func submit_meaning_answer(match_id: String, question_id: int, option: int, option2: int = -1) -> Dictionary:
	if question_id <= 0 or option < 0 or option > 3 or (option2 >= 0 and (option2 > 3 or option2 == option)):
		return {"ok": false, "error": "پاسخ انتخاب‌شده معتبر نیست."}
	return await api("meaning_turn_answer", {
		"match_id": match_id,
		"question_id": question_id,
		"option": option,
		"option2": option2 if option2 >= 0 else null
	})

func use_meaning_hint(match_id: String, question_id: int, hint_type: String) -> Dictionary:
	if question_id <= 0 or not ["remove_two", "double", "skip"].has(hint_type):
		return {"ok": false, "error": "درخواست راهنما معتبر نیست."}
	return await api("meaning_hint_use", {
		"match_id": match_id,
		"question_id": question_id,
		"hint_type": hint_type
	})

func sign_out() -> void:
	await unregister_push_token()
	await end_session()
	_clear_auth()
