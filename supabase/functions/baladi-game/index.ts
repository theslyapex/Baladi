import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const URL = Deno.env.get("SUPABASE_URL") || "";
const ANON = Deno.env.get("SUPABASE_ANON_KEY") || "";
const SERVICE = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const ALLOWED = new Set(["https://alishams.ir", "https://www.alishams.ir"]);
const headers = (origin: string) => ({
  "Access-Control-Allow-Origin": ALLOWED.has(origin) ? origin : "https://alishams.ir",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info, x-baladi-monthly-token",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
  "Content-Type": "application/json; charset=utf-8",
  "Cache-Control": "no-store"
});
const out = (body: unknown, status: number, origin: string) =>
  new Response(JSON.stringify(body), { status, headers: headers(origin) });

function jalaliMonthWindow(date: Date) {
  const persian = new Intl.DateTimeFormat("en-US-u-ca-persian-nu-latn", {
    timeZone: "Asia/Tehran", year: "numeric", month: "numeric", day: "numeric"
  });
  const gregorian = new Intl.DateTimeFormat("en-US", {
    timeZone: "Asia/Tehran", year: "numeric", month: "2-digit", day: "2-digit"
  });
  const parts = (formatter: Intl.DateTimeFormat, value: Date) =>
    Object.fromEntries(formatter.formatToParts(value).filter((part) => part.type !== "literal").map((part) => [part.type, part.value]));
  const jp = parts(persian, date);
  const gp = parts(gregorian, date);
  const localMidnightUtc = Date.UTC(Number(gp.year), Number(gp.month) - 1, Number(gp.day)) - 210 * 60 * 1000;
  const start = new Date(localMidnightUtc - (Number(jp.day) - 1) * 86400000);
  return { key: String(jp.year) + "-" + String(jp.month).padStart(2, "0"), day: Number(jp.day), start };
}

const uuid = (value: unknown) => /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(String(value || ""));

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin") || "";
  if (req.method === "OPTIONS") return new Response("ok", { headers: headers(origin) });
  if (req.method !== "POST") return out({ error: "Method not allowed" }, 405, origin);
  if (origin && !ALLOWED.has(origin)) return out({ error: "Origin not allowed" }, 403, origin);

  try {
    const body = await req.json().catch(() => ({}));
    const action = String(body?.action || "summary");

    if (action === "monthly_cron") {
      if (!URL || !SERVICE) return out({ error: "Monthly scheduler unavailable." }, 503, origin);
      const cronToken = req.headers.get("x-baladi-monthly-token") || "";
      const dbCron = createClient(URL, SERVICE, { auth: { persistSession: false, autoRefreshToken: false } });
      const verified = await dbCron.rpc("baladi_validate_monthly_cron_token", { p_token: cronToken });
      if (verified.error || verified.data !== true) return out({ error: "Unauthorized scheduler request." }, 401, origin);
      const now = new Date();
      const currentMonth = jalaliMonthWindow(now);
      if (currentMonth.day !== 1) return out({ ok: true, skipped: true, jalali_day: currentMonth.day }, 200, origin);
      const previousMonth = jalaliMonthWindow(new Date(currentMonth.start.getTime() - 1));
      const finalized = await dbCron.rpc("baladi_finalize_monthly_leaderboard", {
        p_month_key: previousMonth.key,
        p_start_at: previousMonth.start.toISOString(),
        p_end_at: currentMonth.start.toISOString()
      });
      if (finalized.error) throw finalized.error;
      return out({ ok: true, month_closed: previousMonth.key, result: finalized.data }, 200, origin);
    }

    const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    if (!token || !URL || !ANON || !SERVICE) return out({ error: "نشست کاربری معتبر نیست." }, 401, origin);

    const auth = createClient(URL, ANON, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: authData, error: authError } = await auth.auth.getUser(token);
    const user = authData?.user;
    if (authError || !user?.id || !user.email) return out({ error: "برای استفاده از بازی وارد حساب کاربری سایت شو." }, 401, origin);

    const db = createClient(URL, SERVICE, { auth: { persistSession: false, autoRefreshToken: false } });

    if (action === "register_push_token") {
      const fcmToken = String(body?.fcm_token || "").trim();
      const platform = String(body?.platform || "android").slice(0, 24);
      const deviceLabel = String(body?.device_label || "").slice(0, 80);
      if (fcmToken.length < 20 || fcmToken.length > 4096) {
        return out({ error: "شناسه اعلان معتبر نیست." }, 400, origin);
      }
      const { error } = await db.from("baladi_device_tokens").upsert({
        user_id: user.id, fcm_token: fcmToken, platform, device_label: deviceLabel,
        enabled: true, last_seen_at: new Date().toISOString()
      }, { onConflict: "fcm_token" });
      if (error) throw error;
      return out({ ok: true }, 200, origin);
    }

    if (action === "unregister_push_token") {
      const fcmToken = String(body?.fcm_token || "").trim();
      if (fcmToken) {
        const { error } = await db.from("baladi_device_tokens")
          .update({ enabled: false, updated_at: new Date().toISOString() })
          .eq("user_id", user.id).eq("fcm_token", fcmToken);
        if (error) throw error;
      }
      return out({ ok: true }, 200, origin);
    }

    if (action === "notifications_inbox") {
      const { data: notifications, error } = await db.from("account_notifications")
        .select("id,source,source_id,event_key,title,body,read_at,created_at")
        .eq("user_id", user.id)
        .or("source.like.baladi_*,source.in.(club_point_ledger,club_reward_vouchers)")
        .order("created_at", { ascending: false }).limit(150);
      if (error) throw error;
      const rows = notifications || [];
      const { count: unreadCount, error: countError } = await db.from("account_notifications")
        .select("id", { count: "exact", head: true })
        .eq("user_id", user.id)
        .or("source.like.baladi_*,source.in.(club_point_ledger,club_reward_vouchers)")
        .is("read_at", null);
      if (countError) throw countError;
      return out({
        ok: true,
        notifications: rows,
        unread_count: Number(unreadCount || 0)
      }, 200, origin);
    }

    if (action === "notifications_mark_read") {
      const notificationId = String(body?.notification_id || "");
      let query = db.from("account_notifications")
        .update({ read_at: new Date().toISOString() })
        .eq("user_id", user.id)
        .or("source.like.baladi_*,source.in.(club_point_ledger,club_reward_vouchers)")
        .is("read_at", null);
      if (notificationId) {
        if (!uuid(notificationId)) return out({ error: "شناسه اعلان معتبر نیست." }, 400, origin);
        query = query.eq("id", notificationId);
      }
      const { data, error } = await query.select("id");
      if (error) throw error;
      return out({ ok: true, updated: (data || []).length }, 200, origin);
    }

    if (action === "notifications_preferences") {
      const { error: ensureError } = await db.from("baladi_notification_preferences")
        .upsert({ user_id: user.id }, { onConflict: "user_id", ignoreDuplicates: true });
      if (ensureError) throw ensureError;
      const { data, error } = await db.from("baladi_notification_preferences")
        .select("game_results,duel_invites,group_leadership,group_messages,admin_messages,rewards,friend_requests,private_messages,meaning_match_invites,meaning_turns,group_duel_requests,sound_enabled,vibration_enabled")
        .eq("user_id", user.id).single();
      if (error) throw error;
      return out({ ok: true, preferences: data }, 200, origin);
    }

    if (action === "notifications_preferences_update") {
      const allowed = new Set([
        "game_results", "duel_invites", "group_leadership", "admin_messages", "rewards",
        "friend_requests", "private_messages", "meaning_match_invites", "meaning_turns", "group_duel_requests", "group_messages",
        "sound_enabled", "vibration_enabled"
      ]);
      const incoming = body?.preferences;
      if (!incoming || typeof incoming !== "object" || Array.isArray(incoming)) {
        return out({ error: "تنظیمات اعلان معتبر نیست." }, 400, origin);
      }
      const updates: Record<string, boolean> = {};
      for (const [key, value] of Object.entries(incoming)) {
        if (!allowed.has(key) || typeof value !== "boolean") {
          return out({ error: "یکی از گزینه‌های تنظیمات معتبر نیست." }, 400, origin);
        }
        updates[key] = value;
      }
      if (!Object.keys(updates).length) return out({ error: "گزینه‌ای برای ذخیره انتخاب نشده است." }, 400, origin);
      const { data, error } = await db.from("baladi_notification_preferences")
        .upsert({ user_id: user.id, ...updates, updated_at: new Date().toISOString() }, { onConflict: "user_id" })
        .select("game_results,duel_invites,group_leadership,group_messages,admin_messages,rewards,friend_requests,private_messages,meaning_match_invites,meaning_turns,group_duel_requests,sound_enabled,vibration_enabled")
        .single();
      if (error) throw error;
      return out({ ok: true, preferences: data }, 200, origin);
    }


    if (action === "admin_free_coin_award") {
      const adminId = "20e3df23-9f5a-4d88-8adc-093f75feb5df";
      if (user.id !== adminId || String(user.email || "").toLowerCase() !== "theslyapex@gmail.com") {
        return out({ error: "دسترسی به پنل مدیریت مجاز نیست." }, 403, origin);
      }
      const playerTag = String(body?.player_tag || "").trim().toUpperCase();
      const taskKey = String(body?.task_key || "");
      const reason = String(body?.reason || "").trim().slice(0, 500);
      if (!/^BLD-[0-9]{8}$/.test(playerTag)) {
        return out({ error: "شناسه بازیکن معتبر نیست. کد بازیکن را با قالب BLD-00000000 وارد کن." }, 400, origin);
      }
      if (!["website_order", "bazaar_review_studio", "bazaar_review_hardware"].includes(taskKey)) {
        return out({ error: "نوع پاداش معتبر نیست." }, 400, origin);
      }
      const { data: target, error: targetError } = await db.from("baladi_game_profiles")
        .select("user_id,player_tag,display_name,coins")
        .eq("player_tag", playerTag).maybeSingle();
      if (targetError) throw targetError;
      if (!target) return out({ error: "بازیکنی با این کد پیدا نشد." }, 404, origin);
      const { data: award, error: awardError } = await db.rpc("baladi_admin_award_free_coin_task", {
        p_user_id: target.user_id, p_task_key: taskKey, p_reason: reason
      });
      if (awardError) return out({ error: awardError.message || "ثبت پاداش انجام نشد." }, 409, origin);
      if (award?.already_awarded) {
        return out({ ok: true, already_awarded: true, player: target, task_key: taskKey }, 200, origin);
      }
      return out({
        ok: true, reward: Number(award?.reward || 0), task_key: taskKey,
        player: { user_id: target.user_id, player_tag: target.player_tag, display_name: target.display_name },
        profile: award?.profile || null
      }, 200, origin);
    }

    if (action === "summary") {
      const { error: ensureError } = await db.from("baladi_game_profiles")
        .upsert({ user_id: user.id }, { onConflict: "user_id", ignoreDuplicates: true });
      if (ensureError) throw ensureError;
      const { data: profile, error } = await db.from("baladi_game_profiles")
        .select("coins,current_level,completed_levels,levels_completed,total_play_seconds,sessions_count,words_found,bonus_words_found,hints_used,last_played_at,created_at,display_name,daily_streak,last_checkin_date,avatar_path,avatar_unlocked,equipped_frame_id,equipped_avatar_id,wins,losses,meaning_wins,meaning_losses,experience_level,chat_unlocked_at,diamonds,name_change_count,is_verified,has_gold_star")
        .eq("user_id", user.id).single();
      if (error) throw error;

      // Backfill an empty game display name from the identity provider metadata.
      // Never overwrite a name that the player has chosen inside the game.
      const userMetadata = user.user_metadata || {};
      const metadataName = String(
        userMetadata.full_name || userMetadata.name ||
        userMetadata.nickname || userMetadata.preferred_username || ""
      ).trim().normalize("NFC");
      if ((!profile.display_name || !String(profile.display_name).trim()) &&
          metadataName.length >= 2 && metadataName.length <= 24) {
        const { data: updatedProfile, error: nameError } = await db.from("baladi_game_profiles")
          .update({ display_name: metadataName, updated_at: new Date().toISOString() })
          .eq("user_id", user.id)
          .select("coins,current_level,completed_levels,levels_completed,total_play_seconds,sessions_count,words_found,bonus_words_found,hints_used,last_played_at,created_at,display_name,daily_streak,last_checkin_date,avatar_path,avatar_unlocked,equipped_frame_id,equipped_avatar_id,wins,losses,chat_unlocked_at,diamonds,name_change_count,is_verified")
          .single();
        if (nameError) throw nameError;
        Object.assign(profile, updatedProfile);
      }
      const { data: sessions, error: sessionError } = await db.from("baladi_game_sessions")
        .select("id,started_at,ended_at,duration_seconds,start_level,end_level,device_platform")
        .eq("user_id", user.id).order("started_at", { ascending: false }).limit(10);
      if (sessionError) throw sessionError;
      const { data: coinHistory, error: historyError } = await db.from("baladi_game_events")
        .select("id,event_type,level_number,coin_delta,created_at,metadata")
        .eq("user_id", user.id).neq("coin_delta", 0)
        .order("created_at", { ascending: false }).limit(15);
      if (historyError) throw historyError;
      return out({ ok: true, profile, sessions: sessions || [], coin_history: coinHistory || [] }, 200, origin);
    }

    if (action === "update_profile") {
      const displayName = String(body?.display_name || "").trim().normalize("NFC");
      if (displayName.length < 2 || displayName.length > 24 || /[\\u0000-\\u001f]/.test(displayName)) {
        return out({ error: "نام نمایشی باید بین ۲ تا ۲۴ نویسه باشد." }, 400, origin);
      }
      const { data, error } = await db.rpc("baladi_change_display_name", {
        p_user_id: user.id, p_display_name: displayName
      });
      if (error) return out({ error: error.message || "تغییر نام انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data?.profile || null, diamonds_spent: Number(data?.diamonds_spent || 0) }, 200, origin);
    }

    if (action === "delete_account") {
      if (body?.confirm !== true) return out({ error: "برای حذف اطلاعات بازی باید تأیید کنی." }, 400, origin);
      const { data: deletion, error: deletionError } = await db.rpc("baladi_delete_game_account", { p_user_id: user.id });
      if (deletionError) throw deletionError;
      let avatarCleanupPending = false;
      for (let batch = 0; batch < 20; batch++) {
        const { data: avatarFiles, error: listError } = await db.storage.from("baladi-avatars")
          .list(user.id, { limit: 100 });
        if (listError) { avatarCleanupPending = true; break; }
        if (!avatarFiles?.length) break;
        const { error: removeError } = await db.storage.from("baladi-avatars")
          .remove(avatarFiles.map((file: any) => user.id + "/" + file.name));
        if (removeError) { avatarCleanupPending = true; break; }
        if (avatarFiles.length < 100) break;
      }
      return out({
        ok: true, game_account_deleted: true, website_account_retained: true,
        avatar_cleanup_pending: avatarCleanupPending,
        groups_transferred: Number(deletion?.groups_transferred || 0),
        groups_removed: Number(deletion?.groups_removed || 0)
      }, 200, origin);
    }
    if (action === "free_coins_status") {
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("player_tag").eq("user_id", user.id).single();
      if (profileError) throw profileError;
      const { count: referralCount, error: referralError } = await db.from("baladi_referral_rewards")
        .select("id", { count: "exact", head: true }).eq("inviter_user_id", user.id);
      if (referralError) throw referralError;
      const { data: instagramClaim, error: claimError } = await db.from("baladi_free_coin_claims")
        .select("id").eq("user_id", user.id).eq("task_key", "instagram_follow").maybeSingle();
      if (claimError) throw claimError;
      return out({ ok: true, player_tag: profile.player_tag, successful_referrals: referralCount || 0, instagram_claimed: Boolean(instagramClaim) }, 200, origin);
    }

    if (action === "claim_free_coins_instagram") {
      const { data: claim, error: claimError } = await db.rpc("baladi_claim_free_coin_task", {
        p_user_id: user.id, p_task_key: "instagram_follow"
      });
      if (claimError) throw claimError;
      if (claim?.already_claimed) return out({ ok: true, already_claimed: true }, 200, origin);
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("*").eq("user_id", user.id).single();
      if (profileError) throw profileError;
      return out({ ok: true, reward: Number(claim?.reward || 550), profile }, 200, origin);
    }

    if (action === "daily_checkin") {
      const { data, error } = await db.rpc("baladi_daily_checkin", { p_user_id: user.id });
      if (error) throw error;
      return out({
        ok: true,
        profile: data?.profile || null,
        reward: Number(data?.reward || 0),
        already_checked_in: Boolean(data?.already_checked_in),
        streak_day: Number(data?.streak_day || data?.profile?.daily_streak || 0),
        cycle_day: Number(data?.cycle_day || 0),
        next_reward: Number(data?.next_reward || 0)
      }, 200, origin);
    }

    if (action === "daily_wheel") {
      const { data, error } = await db.rpc("baladi_daily_wheel", {
        p_user_id: user.id,
        p_spin: Boolean(body?.spin)
      });
      if (error) return out({ error: error.message || "گردونه شانس در دسترس نیست." }, 409, origin);
      return out({
        ok: true,
        profile: data?.profile || null,
        already_claimed: Boolean(data?.already_claimed),
        can_spin: Boolean(data?.can_spin),
        reward: Number(data?.reward || 0),
        claim_date: data?.claim_date || null
      }, 200, origin);
    }

    if (action === "proverb_letter_hint") {
      const level = Number(body?.level);
      const letter = String(body?.letter || "").normalize("NFC").trim();
      if (!Number.isInteger(level) || level < 1 || level > 100 ||
          Array.from(letter).length < 1 || Array.from(letter).length > 2) {
        return out({ error: "اطلاعات راهنمای ضرب‌المثل معتبر نیست." }, 400, origin);
      }
      const { data, error } = await db.rpc("baladi_spend_proverb_letter_hint", {
        p_user_id: user.id,
        p_level: level,
        p_letter: letter
      });
      if (error) return out({ error: error.message || "خرید راهنمای ضرب‌المثل انجام نشد." }, 409, origin);
      return out({
        ok: true,
        coins: Number(data?.coins || 0),
        cost: Number(data?.cost || 195),
        level
      }, 200, origin);
    }

    if (action === "proverb_progress_get") {
      const { data, error } = await db.from("baladi_proverb_xp_claims")
        .select("level_number")
        .eq("user_id", user.id)
        .order("level_number", { ascending: true });
      if (error) throw error;
      return out({
        ok: true,
        completed_levels: (data || []).map((row: any) => Number(row.level_number))
      }, 200, origin);
    }

    if (action === "proverb_complete") {
      const level = Number(body?.level);
      if (!Number.isInteger(level) || level < 1 || level > 100) {
        return out({ error: "شماره ضرب‌المثل معتبر نیست." }, 400, origin);
      }
      const { data, error } = await db.rpc("baladi_award_proverb_xp", {
        p_user_id: user.id,
        p_level: level
      });
      if (error) return out({ error: error.message || "ثبت پاداش ضرب‌المثل انجام نشد." }, 409, origin);
      return out({
        ok: true,
        level,
        xp_awarded: Number(data?.xp_awarded || 0),
        already_awarded: Boolean(data?.already_awarded),
        profile: data?.profile || null
      }, 200, origin);
    }

    if (action === "hint_clue") {
      const sessionId = body?.session_id;
      const level = Number(body?.level);
      const hintType = String(body?.hint_type || "");
      if (!uuid(sessionId) || !Number.isInteger(level) || level < 1) {
        return out({ error: "اطلاعات راهنما معتبر نیست." }, 400, origin);
      }
      const clueKey = String(body?.clue_key || "");
      const { data, error } = await db.rpc("baladi_spend_clue", {
        p_user_id: user.id,
        p_session_id: sessionId,
        p_level: level,
        p_hint_type: hintType,
        p_clue_key: clueKey
      });
      if (error) return out({ error: error.message || "مصرف سکه برای راهنما انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data?.profile || null, cost: Number(data?.cost || 0), hint_type: hintType }, 200, origin);
    }

    if (action === "global_chat_list") {
      const { data: messages, error } = await db.from("baladi_global_chat_messages")
        .select("id,user_id,body,sticker_id,created_at")
        .is("deleted_at", null)
        .order("created_at", { ascending: false })
        .limit(50);
      if (error) throw error;
      const userIds = [...new Set((messages || []).map((message: any) => message.user_id))];
      const { data: profiles, error: profilesError } = userIds.length
        ? await db.from("baladi_game_profiles").select("user_id,display_name,avatar_path,equipped_frame_id,equipped_avatar_id,current_level,is_verified,has_gold_star").in("user_id", userIds)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((profile: any) => [profile.user_id, profile]));
      const rows = (messages || []).reverse().map((message: any) => ({
        ...message,
        player: profileMap.get(message.user_id) || { display_name: "بازیکن" }
      }));
      return out({ ok: true, messages: rows }, 200, origin);
    }

    if (action === "report_global_chat_message") {
      const messageId = Number(body?.message_id || 0);
      const reason = String(body?.reason || "");
      if (!Number.isSafeInteger(messageId) || messageId <= 0)
        return out({ error: "شناسه پیام معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_report_global_chat_message", {
        p_user_id: user.id, p_message_id: messageId, p_reason: reason
      });
      if (error) return out({ error: error.message || "ثبت گزارش انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 201, origin);
    }

    if (action === "global_chat_send") {
      const bodyText = body?.sticker_id ? null : String(body?.body || "");
      const stickerId = body?.sticker_id ? String(body.sticker_id) : null;
      if (bodyText !== null && (bodyText.trim().length < 1 || bodyText.length > 350))
        return out({ error: "پیام باید بین ۱ تا ۳۵۰ نویسه باشد." }, 400, origin);
      const { data, error } = await db.rpc("baladi_send_global_message", {
        p_user_id: user.id, p_body: bodyText, p_sticker_id: stickerId
      });
      if (error) return out({ error: error.message || "ارسال پیام انجام نشد." }, 409, origin);
      return out({ ok: true, message: data }, 201, origin);
    }

    if (action === "cosmetics_catalog") {
      const { data: catalog, error: catalogError } = await db.from("baladi_cosmetic_catalog")
        .select("id,kind,display_name,price_coins,price_diamonds,asset_path,sort_order")
        .eq("is_active", true).order("sort_order", { ascending: true });
      if (catalogError) throw catalogError;
      const { data: owned, error: ownedError } = await db.from("baladi_user_cosmetics")
        .select("cosmetic_id,purchased_at").eq("user_id", user.id);
      if (ownedError) throw ownedError;
      return out({ ok: true, catalog: catalog || [], owned: owned || [] }, 200, origin);
    }

    if (action === "purchase_gold_star") {
      const { data, error } = await db.rpc("baladi_purchase_gold_star", { p_user_id: user.id });
      if (error) return out({ error: error.message || "خرید ستاره طلایی انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data?.profile || null, item: data?.item || null }, 200, origin);
    }

    if (action === "purchase_cosmetic") {
      const cosmeticId = String(body?.cosmetic_id || "");
      if (!/^[a-z0-9_]{3,48}$/.test(cosmeticId))
        return out({ error: "شناسه کالا معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_purchase_cosmetic", {
        p_user_id: user.id, p_cosmetic_id: cosmeticId
      });
      if (error) return out({ error: error.message || "خرید انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data?.profile || null, item: data?.item || null }, 200, origin);
    }

    if (action === "equip_avatar") {
      const avatarId = String(body?.avatar_id || "");
      if (!/^avatar_[a-z0-9_]{2,40}$/.test(avatarId))
        return out({ error: "شناسه تصویر پروفایل معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_equip_avatar", {
        p_user_id: user.id, p_avatar_id: avatarId
      });
      if (error) return out({ error: error.message || "انتخاب تصویر پروفایل انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data }, 200, origin);
    }

    if (action === "equip_frame") {
      const frameId = String(body?.frame_id || "");
      if (!/^[a-z0-9_]{3,48}$/.test(frameId))
        return out({ error: "شناسه قاب معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_equip_frame", {
        p_user_id: user.id, p_frame_id: frameId
      });
      if (error) return out({ error: error.message || "تغییر قاب انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data }, 200, origin);
    }

    if (action === "set_avatar_path") {
      const avatarPath = String(body?.avatar_path || "");
      const prefix = user.id + "/avatar_";
      if (!avatarPath.startsWith(prefix) || !/^[0-9a-f-]{36}\/avatar_[A-Za-z0-9_-]{8,64}\.(jpg|jpeg|png|webp)$/i.test(avatarPath))
        return out({ error: "مسیر تصویر پروفایل معتبر نیست." }, 400, origin);
      const { data: profileBefore, error: profileBeforeError } = await db.from("baladi_game_profiles")
        .select("avatar_unlocked").eq("user_id", user.id).single();
      if (profileBeforeError) throw profileBeforeError;
      if (!profileBefore.avatar_unlocked) return out({ error: "برای فعال‌سازی تصویر پروفایل ابتدا ۷۰۰۰ سکه پرداخت کن." }, 403, origin);
      const fileName = avatarPath.split("/").pop() || "";
      const { data: files, error: storageError } = await db.storage.from("baladi-avatars")
        .list(user.id, { search: fileName, limit: 10 });
      if (storageError) throw storageError;
      if (!(files || []).some((file: any) => file.name === fileName))
        return out({ error: "تصویر بارگذاری‌شده پیدا نشد." }, 404, origin);
      const { data: profile, error } = await db.from("baladi_game_profiles")
        .update({ avatar_path: avatarPath, updated_at: new Date().toISOString() })
        .eq("user_id", user.id)
        .select("user_id,display_name,avatar_path,equipped_frame_id,equipped_avatar_id,avatar_unlocked,coins")
        .single();
      if (error) throw error;
      return out({ ok: true, profile }, 200, origin);
    }

    if (action === "leaderboard") {
      const now = new Date();
      const currentMonth = jalaliMonthWindow(now);
      const previousMonth = jalaliMonthWindow(new Date(currentMonth.start.getTime() - 1));
      const finalized = await db.rpc("baladi_finalize_monthly_leaderboard", {
        p_month_key: previousMonth.key,
        p_start_at: previousMonth.start.toISOString(),
        p_end_at: currentMonth.start.toISOString()
      });
      if (finalized.error) throw finalized.error;

      const monthly = await db.rpc("baladi_monthly_stats", {
        p_start_at: currentMonth.start.toISOString(),
        p_end_at: now.toISOString(),
        p_limit: 100
      });
      if (monthly.error) throw monthly.error;

      const { data: previousWinners, error: winnersError } = await db.from("baladi_monthly_leaderboard")
        .select("rank,user_id,display_name,valid_words,highest_level,coins_earned,duel_wins,reward_coins")
        .eq("month_key", previousMonth.key).lte("rank", 3).order("rank", { ascending: true });
      if (winnersError) throw winnersError;
      const previousWinnerIds = [...new Set((previousWinners || []).map((item: any) => item.user_id).filter((id: string) => uuid(id)))];
      const { data: previousWinnerProfiles, error: previousWinnerProfilesError } = previousWinnerIds.length
        ? await db.from("baladi_game_profiles").select("user_id,has_gold_star").in("user_id", previousWinnerIds)
        : { data: [], error: null };
      if (previousWinnerProfilesError) throw previousWinnerProfilesError;
      const previousWinnerStarMap = new Map((previousWinnerProfiles || []).map((profile: any) => [profile.user_id, Boolean(profile.has_gold_star)]));
      const previousWinnersWithBadges = (previousWinners || []).map((winner: any) => ({
        ...winner, has_gold_star: previousWinnerStarMap.get(winner.user_id) || false
      }));

      const monthlyRows = monthly.data?.leaderboard || [];
      const monthlyIds = monthlyRows.map((item: any) => item.user_id).filter((id: string) => uuid(id));
      const { data: monthlyProfiles, error: monthlyProfilesError } = monthlyIds.length
        ? await db.from("baladi_game_profiles")
          .select("user_id,xp_total,has_gold_star,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,current_level")
          .in("user_id", monthlyIds)
        : { data: [], error: null };
      if (monthlyProfilesError) throw monthlyProfilesError;
      const monthlyExperience = new Map((monthlyProfiles || []).map((profile: any) => [
        profile.user_id, {
          experience_level: Math.min(500, Math.floor(Number(profile.xp_total || 0) / 1000) + 1),
          has_gold_star: Boolean(profile.has_gold_star),
          avatar_path: profile.avatar_path || "",
          equipped_frame_id: profile.equipped_frame_id || "frame_default",
          equipped_avatar_id: profile.equipped_avatar_id || "",
          is_verified: Boolean(profile.is_verified),
          current_level: Number(profile.current_level || 1)
        }
      ]));
      const monthlyWithLevels = monthlyRows.map((item: any) => ({
        ...item, ...(monthlyExperience.get(item.user_id) || { experience_level: 1, has_gold_star: false })
      }));

      const { data, error } = await db.from("baladi_game_profiles")
        .select("user_id,display_name,current_level,xp_total,coins,wins,losses,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star")
        .order("current_level", { ascending: false })
        .order("coins", { ascending: false })
        .order("wins", { ascending: false })
        .limit(100);
      if (error) throw error;
      const rows = (data || []).map((item: any, index: number) => ({
        rank: index + 1,
        ...item,
        experience_level: Math.min(500, Math.floor(Number(item.xp_total || 0) / 1000) + 1),
        has_gold_star: Boolean(item.has_gold_star)
      }));
      return out({
        ok: true,
        leaderboard: rows,
        monthly_leaderboard: monthlyWithLevels,
        monthly_month_key: currentMonth.key,
        previous_month_key: previousMonth.key,
        previous_month_winners: previousWinnersWithBadges,
        previous_month_finalization: finalized.data || {}
      }, 200, origin);
    }

    if (action === "public_profile") {
      const targetId = String(body?.user_id || "");
      if (!uuid(targetId)) return out({ error: "شناسه بازیکن معتبر نیست." }, 400, origin);
      const { data: profile, error } = await db.from("baladi_game_profiles")
        .select("user_id,display_name,player_tag,current_level,xp_total,experience_level,meaning_wins,meaning_losses,levels_completed,total_play_seconds,sessions_count,words_found,bonus_words_found,wins,losses,avatar_path,equipped_frame_id,equipped_avatar_id,created_at,is_verified,has_gold_star")
        .eq("user_id", targetId).maybeSingle();
      if (error) throw error;
      if (!profile) return out({ error: "پروفایل بازیکن پیدا نشد." }, 404, origin);
      const { data: membership, error: membershipError } = await db.from("baladi_group_members")
        .select("group_id").eq("user_id", targetId).maybeSingle();
      if (membershipError) throw membershipError;
      let playerGroup = null;
      if (membership?.group_id) {
        const { data: joinedGroup, error: joinedGroupError } = await db.from("baladi_groups")
          .select("id,name,tag,flag_id").eq("id", membership.group_id).maybeSingle();
        if (joinedGroupError) throw joinedGroupError;
        playerGroup = joinedGroup;
      }
      const { data: relationships, error: relationshipsError } = await db.from("baladi_meaning_friends")
        .select("id,requester_id,addressee_id,status,created_at")
        .or(`and(requester_id.eq.${user.id},addressee_id.eq.${targetId}),and(requester_id.eq.${targetId},addressee_id.eq.${user.id})`)
        .limit(4);
      if (relationshipsError) throw relationshipsError;
      const friendshipRows = (relationships || []).filter((row: any) =>
        (row.requester_id === user.id && row.addressee_id === targetId) ||
        (row.requester_id === targetId && row.addressee_id === user.id));
      const friendship = friendshipRows.find((row: any) => row.status === "accepted" || row.status === "blocked")
        || friendshipRows.find((row: any) => row.status === "pending")
        || friendshipRows[0]
        || null;
      const friendshipState = !friendship ? "none"
        : friendship.status === "accepted" ? "accepted"
        : friendship.status === "blocked" ? "blocked"
        : friendship.status === "pending"
          ? (friendship.requester_id === user.id ? "pending_sent" : "pending_received")
          : "none";
      return out({ ok: true, profile, group: playerGroup, friendship: friendship ? {
        id: friendship.id, status: friendshipState, requester_id: friendship.requester_id,
        addressee_id: friendship.addressee_id
      } : { status: "none" } }, 200, origin);
    }

    if (action === "friend_presence_ping") {
      const { error } = await db.from("baladi_meaning_online_presence")
        .upsert({ user_id: user.id, last_seen_at: new Date().toISOString() }, { onConflict: "user_id" });
      if (error) throw error;
      return out({ ok: true }, 200, origin);
    }

    if (action === "friends_data") {
      const presenceNow = new Date().toISOString();
      const { error: ownPresenceError } = await db.from("baladi_meaning_online_presence")
        .upsert({ user_id: user.id, last_seen_at: presenceNow }, { onConflict: "user_id" });
      if (ownPresenceError) throw ownPresenceError;
      const { data: relationships, error } = await db.from("baladi_meaning_friends")
        .select("id,requester_id,addressee_id,status,created_at,updated_at")
        .or(`requester_id.eq.${user.id},addressee_id.eq.${user.id}`)
        .order("updated_at", { ascending: false }).limit(300);
      if (error) throw error;
      const rows = relationships || [];
      const otherIds = [...new Set(rows.map((row: any) => row.requester_id === user.id ? row.addressee_id : row.requester_id))];
      const { data: profiles, error: profilesError } = otherIds.length
        ? await db.from("baladi_game_profiles")
            .select("user_id,display_name,player_tag,current_level,xp_total,experience_level,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star,is_suspended")
            .in("user_id", otherIds)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((item: any) => [item.user_id, item]));
      const { data: presenceRows, error: presenceError } = otherIds.length
        ? await db.from("baladi_meaning_online_presence").select("user_id,last_seen_at").in("user_id", otherIds)
        : { data: [], error: null };
      if (presenceError) throw presenceError;
      const onlineIds = new Set((presenceRows || []).filter((item: any) =>
        Date.now() - new Date(item.last_seen_at).getTime() <= 90000).map((item: any) => item.user_id));
      const decorate = (row: any) => {
        const friendId = row.requester_id === user.id ? row.addressee_id : row.requester_id;
        return {
          ...row,
          friend_id: friendId,
          is_online: onlineIds.has(friendId),
          profile: profileMap.get(friendId) || { display_name: "بازیکن" }
        };
      };
      const accepted = rows.filter((row: any) => row.status === "accepted").map(decorate);
      const incoming = rows.filter((row: any) => row.status === "pending" && row.addressee_id === user.id).map(decorate);
      const outgoing = rows.filter((row: any) => row.status === "pending" && row.requester_id === user.id).map(decorate);
      const friendshipIds = accepted.map((row: any) => row.id);
      const unreadMap: Record<string, number> = {};
      if (friendshipIds.length) {
        const { data: unread, error: unreadError } = await db.from("baladi_friend_messages")
          .select("friendship_id")
          .in("friendship_id", friendshipIds)
          .neq("sender_id", user.id)
          .is("read_at", null).limit(1000);
        if (unreadError) throw unreadError;
        for (const message of unread || []) unreadMap[message.friendship_id] = (unreadMap[message.friendship_id] || 0) + 1;
      }
      return out({ ok: true, friends: accepted.map((row: any) => ({ ...row, unread_count: unreadMap[row.id] || 0 })),
        incoming, outgoing, counts: { friends: accepted.length, incoming: incoming.length, outgoing: outgoing.length } }, 200, origin);
    }

    if (action === "friend_search") {
      const tag = String(body?.player_tag || "").trim().toUpperCase().replace(/^#/, "");
      if (!/^BLD-[0-9]{8}$/.test(tag)) return out({ error: "تگ بازیکن را با قالب BLD-00000000 وارد کن." }, 400, origin);
      const { data: profile, error } = await db.from("baladi_game_profiles")
        .select("user_id,display_name,player_tag,current_level,xp_total,experience_level,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star")
        .eq("player_tag", tag).eq("is_suspended", false).neq("user_id", user.id).maybeSingle();
      if (error) throw error;
      if (!profile) return out({ error: "بازیکنی با این تگ پیدا نشد." }, 404, origin);
      return out({ ok: true, profile }, 200, origin);
    }

    if (action === "friend_request_send") {
      const targetId = String(body?.target_id || "");
      if (!uuid(targetId) || targetId === user.id) return out({ error: "شناسه بازیکن معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_friend_request", { p_user_id: user.id, p_target_id: targetId });
      if (error) return out({ error: error.message || "ارسال درخواست دوستی انجام نشد." }, 409, origin);
      if (data?.ok === false) return out({ ok: false, ...data }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "friend_request_respond") {
      const friendshipId = String(body?.friendship_id || "");
      const accept = body?.accept === true;
      if (!uuid(friendshipId)) return out({ error: "شناسه درخواست معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_friend_respond", {
        p_user_id: user.id, p_friendship_id: friendshipId, p_accept: accept
      });
      if (error) return out({ error: error.message || "پاسخ به درخواست دوستی انجام نشد." }, 409, origin);
      if (data?.ok === false) return out({ ok: false, ...data }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "friend_remove") {
      const friendshipId = String(body?.friendship_id || "");
      if (!uuid(friendshipId)) return out({ error: "شناسه دوستی معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_friend_remove", { p_user_id: user.id, p_friendship_id: friendshipId });
      if (error) return out({ error: error.message || "حذف دوست انجام نشد." }, 409, origin);
      if (data?.ok === false) return out({ ok: false, ...data }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "friend_messages_list") {
      const friendshipId = String(body?.friendship_id || "");
      if (!uuid(friendshipId)) return out({ error: "شناسه گفت‌وگو معتبر نیست." }, 400, origin);
      const { error: ownPresenceError } = await db.from("baladi_meaning_online_presence")
        .upsert({ user_id: user.id, last_seen_at: new Date().toISOString() }, { onConflict: "user_id" });
      if (ownPresenceError) throw ownPresenceError;
      const { data: friendship, error: friendshipError } = await db.from("baladi_meaning_friends")
        .select("id,requester_id,addressee_id,status")
        .eq("id", friendshipId).eq("status", "accepted")
        .or(`requester_id.eq.${user.id},addressee_id.eq.${user.id}`).maybeSingle();
      if (friendshipError) throw friendshipError;
      if (!friendship) return out({ error: "این گفت‌وگو در دسترس نیست." }, 403, origin);
      const { data: messages, error } = await db.from("baladi_friend_messages")
        .select("id,friendship_id,sender_id,body,sticker_id,created_at,read_at")
        .eq("friendship_id", friendshipId).order("created_at", { ascending: false }).limit(80);
      if (error) throw error;
      const rows = (messages || []).reverse();
      const unreadIds = rows.filter((message: any) => message.sender_id !== user.id && !message.read_at).map((message: any) => message.id);
      if (unreadIds.length) {
        const { error: readError } = await db.from("baladi_friend_messages")
          .update({ read_at: new Date().toISOString() }).in("id", unreadIds).eq("friendship_id", friendshipId);
        if (readError) throw readError;
      }
      const stickerIds = [...new Set(rows.map((message: any) => message.sticker_id).filter(Boolean))];
      const { data: stickers, error: stickersError } = stickerIds.length
        ? await db.from("baladi_cosmetic_catalog").select("id,display_name,asset_path").in("id", stickerIds)
        : { data: [], error: null };
      if (stickersError) throw stickersError;
      const stickerMap = new Map((stickers || []).map((sticker: any) => [sticker.id, sticker]));
      return out({ ok: true, messages: rows.map((message: any) => ({ ...message, sticker: stickerMap.get(message.sticker_id) || null })) }, 200, origin);
    }

    if (action === "friend_message_send") {
      const friendshipId = String(body?.friendship_id || "");
      const messageBody = typeof body?.body === "string" ? body.body : null;
      const stickerId = typeof body?.sticker_id === "string" ? body.sticker_id : null;
      if (!uuid(friendshipId) || (messageBody === null && stickerId === null))
        return out({ error: "متن یا استیکر پیام معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_friend_message_send", {
        p_user_id: user.id, p_friendship_id: friendshipId, p_body: messageBody, p_sticker_id: stickerId
      });
      if (error) return out({ error: error.message || "ارسال پیام انجام نشد." }, 409, origin);
      if (data?.ok === false) return out({ ok: false, ...data }, 409, origin);
      return out({ ok: true, ...data }, 201, origin);
    }

    if (action === "groups_list") {
      const rawSearch = String(body?.search || "").trim();
      const isTagSearch = rawSearch.startsWith("#") || /^[A-Fa-f0-9]{1,8}$/.test(rawSearch);
      const cleanSearch = rawSearch.replace(/^#/, "").replace(/[^A-Za-z0-9]/g, "").toUpperCase().slice(0, 8);
      const nowIso = new Date().toISOString();
      const { data: activeAds, error: adsError } = await db.from("baladi_group_ads")
        .select("id,group_id,starts_at,ends_at,duration_hours,ad_title,ad_description,ad_color")
        .lte("starts_at", nowIso).gt("ends_at", nowIso)
        .order("ends_at", { ascending: false });
      if (adsError) throw adsError;
      const adsByGroup = new Map<string, any>();
      for (const ad of activeAds || []) {
        const previous = adsByGroup.get(ad.group_id);
        if (!previous || new Date(ad.ends_at).getTime() > new Date(previous.ends_at).getTime())
          adsByGroup.set(ad.group_id, ad);
      }
      let groups: any[] = [];
      if (rawSearch.length > 0) {
        let searchQuery = db.from("baladi_groups")
          .select("id,name,description,tag,leader_id,capacity,group_level,upgrade_progress,flag_id,created_at");
        if (isTagSearch && cleanSearch.length > 0) {
          searchQuery = searchQuery.ilike("tag", "#" + cleanSearch + "%");
        } else {
          const safeName = rawSearch.replace(/[%_]/g, " ").slice(0, 50);
          searchQuery = searchQuery.ilike("name", "%" + safeName + "%");
        }
        const { data, error } = await searchQuery.order("created_at", { ascending: false }).limit(100);
        if (error) throw error;
        groups = data || [];
      } else {
        const promotedIds = [...adsByGroup.keys()];
        let promotedGroups: any[] = [];
        if (promotedIds.length) {
          const { data, error } = await db.from("baladi_groups")
            .select("id,name,description,tag,leader_id,capacity,group_level,upgrade_progress,flag_id,created_at")
            .in("id", promotedIds);
          if (error) throw error;
          promotedGroups = data || [];
        }
        const { data: recentGroups, error: recentError } = await db.from("baladi_groups")
          .select("id,name,description,tag,leader_id,capacity,group_level,upgrade_progress,flag_id,created_at")
          .order("created_at", { ascending: false }).limit(100);
        if (recentError) throw recentError;
        const byId = new Map<string, any>();
        for (const group of [...(recentGroups || []), ...promotedGroups])
          byId.set(group.id, group);
        groups = [...byId.values()];
      }
      const ids = groups.map((group: any) => group.id);
      const { data: members, error: memberError } = ids.length
        ? await db.from("baladi_group_members").select("group_id,user_id,role").in("group_id", ids)
        : { data: [], error: null };
      if (memberError) throw memberError;
      const memberCounts = new Map<string, number>();
      for (const member of members || []) memberCounts.set(member.group_id, (memberCounts.get(member.group_id) || 0) + 1);
      const leaderIds = [...new Set(groups.map((group: any) => group.leader_id))];
      const { data: leaders, error: leaderError } = leaderIds.length
        ? await db.from("baladi_game_profiles").select("user_id,display_name,is_verified,has_gold_star").in("user_id", leaderIds)
        : { data: [], error: null };
      if (leaderError) throw leaderError;
      const leaderMap = new Map((leaders || []).map((profile: any) => [profile.user_id, profile]));
      const enrichedGroups = groups.map((group: any) => {
        const ad = adsByGroup.get(group.id);
        return {
          ...group, member_count: memberCounts.get(group.id) || 0,
          leader_name: leaderMap.get(group.leader_id)?.display_name || "بازیکن",
          leader_is_verified: Boolean(leaderMap.get(group.leader_id)?.is_verified),
          leader_has_gold_star: Boolean(leaderMap.get(group.leader_id)?.has_gold_star),
          is_promoted: Boolean(ad),
          promotion_ends_at: ad?.ends_at || null,
          promotion_starts_at: ad?.starts_at || null,
          promotion_title: ad?.ad_title || group.name,
          promotion_description: ad?.ad_description || "",
          promotion_color: ad?.ad_color || "#1F8A70"
        };
      }).sort((a: any, b: any) => {
        if (a.is_promoted !== b.is_promoted) return a.is_promoted ? -1 : 1;
        if (a.is_promoted && b.is_promoted)
          return new Date(b.promotion_ends_at).getTime() - new Date(a.promotion_ends_at).getTime();
        return new Date(b.created_at).getTime() - new Date(a.created_at).getTime();
      });
      return out({ ok: true, groups: enrichedGroups }, 200, origin);
    }

    if (action === "purchase_group_ad") {
      const groupId = String(body?.group_id || "");
      const durationHours = Number(body?.duration_hours || 0);
      const adTitle = String(body?.ad_title || "").trim();
      const adDescription = String(body?.ad_description || "").trim();
      const adColor = String(body?.ad_color || "");
      const allowedAdColors = new Set(["#1F8A70", "#2673C9", "#7956B8", "#B83D52", "#B7791F", "#455A64", "#C04E78"]);
      if (!uuid(groupId) || !Number.isInteger(durationHours))
        return out({ error: "شناسه گروه یا مدت تبلیغ معتبر نیست." }, 400, origin);
      if (Array.from(adTitle).length < 1 || Array.from(adTitle).length > 32)
        return out({ error: "نام نمایشی تبلیغ باید بین ۱ تا ۳۲ نویسه باشد." }, 400, origin);
      if (Array.from(adDescription).length > 220)
        return out({ error: "توضیحات تبلیغ نباید بیشتر از ۲۲۰ نویسه باشد." }, 400, origin);
      if (!allowedAdColors.has(adColor))
        return out({ error: "رنگ انتخاب‌شده برای تبلیغ معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_purchase_group_ad", {
        p_user_id: user.id, p_group_id: groupId, p_duration_hours: durationHours,
        p_ad_title: adTitle, p_ad_description: adDescription, p_ad_color: adColor
      });
      if (error) return out({ error: error.message || "خرید تبلیغ گروه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "group_details") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data: group, error: groupError } = await db.from("baladi_groups")
        .select("id,name,description,tag,leader_id,capacity,group_level,upgrade_progress,flag_id,created_at")
        .eq("id", groupId).maybeSingle();
      if (groupError) throw groupError;
      if (!group) return out({ error: "گروه پیدا نشد یا دیگر در دسترس نیست." }, 404, origin);
      const { data: members, error: membersError } = await db.from("baladi_group_members")
        .select("user_id,role,joined_at").eq("group_id", groupId).order("joined_at", { ascending: true });
      if (membersError) throw membersError;
      const memberIds = (members || []).map((member: any) => member.user_id);
      const { data: profiles, error: profilesError } = memberIds.length
        ? await db.from("baladi_game_profiles")
          .select("user_id,display_name,current_level,avatar_path,equipped_frame_id,equipped_avatar_id,wins,losses,is_verified,has_gold_star")
          .in("user_id", memberIds)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((profile: any) => [profile.user_id, profile]));
      return out({
        ok: true,
        group,
        members: (members || []).map((member: any) => ({
          ...member,
          player: profileMap.get(member.user_id) || { display_name: "بازیکن" }
        }))
      }, 200, origin);
    }

    if (action === "my_group") {
      const { data: membership, error } = await db.from("baladi_group_members")
        .select("group_id,role,joined_at").eq("user_id", user.id).maybeSingle();
      if (error) throw error;
      if (!membership) return out({ ok: true, group: null, members: [] }, 200, origin);
      const { data: group, error: groupError } = await db.from("baladi_groups")
        .select("id,name,description,tag,leader_id,capacity,group_level,upgrade_progress,flag_id,created_at").eq("id", membership.group_id).single();
      if (groupError) throw groupError;
      const todayTehran = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Tehran", year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date());
      const { data: dailyClaim, error: dailyClaimError } = await db.from("baladi_group_daily_claims")
        .select("reward_coins").eq("group_id", membership.group_id).eq("user_id", user.id).eq("reward_date", todayTehran).maybeSingle();
      if (dailyClaimError) throw dailyClaimError;
      const { data: members, error: membersError } = await db.from("baladi_group_members")
        .select("user_id,role,joined_at").eq("group_id", membership.group_id).order("joined_at", { ascending: true });
      if (membersError) throw membersError;
      const ids = (members || []).map((member: any) => member.user_id);
      const { data: profiles, error: profilesError } = ids.length
        ? await db.from("baladi_game_profiles").select("user_id,display_name,current_level,avatar_path,equipped_frame_id,equipped_avatar_id,wins,losses,is_verified,has_gold_star").in("user_id", ids)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((profile: any) => [profile.user_id, profile]));
      return out({ ok: true, group: { ...group, my_role: membership.role, daily_reward_claimed: Boolean(dailyClaim), daily_reward_claimed_amount: Number(dailyClaim?.reward_coins || 0) }, members: (members || []).map((member: any) => ({ ...member, player: profileMap.get(member.user_id) || { display_name: "بازیکن" } })) }, 200, origin);
    }

    if (action === "create_group") {
      const name = String(body?.name || "").trim();
      const description = String(body?.description || "").trim();
      if (name.length < 3 || name.length > 28) return out({ error: "نام گروه باید بین ۳ تا ۲۸ نویسه باشد." }, 400, origin);
      const { data, error } = await db.rpc("baladi_create_group", { p_user_id: user.id, p_name: name, p_description: description });
      if (error) return out({ error: error.message || "ساخت گروه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 201, origin);
    }

    if (action === "update_group_flag") {
      const groupId = String(body?.group_id || "");
      const flagId = Number(body?.flag_id);
      if (!uuid(groupId) || !Number.isInteger(flagId) || flagId < 1 || flagId > 10)
        return out({ error: "پرچم انتخاب‌شده معتبر نیست." }, 400, origin);
      const { data: membership, error: membershipError } = await db.from("baladi_group_members")
        .select("role").eq("group_id", groupId).eq("user_id", user.id).maybeSingle();
      if (membershipError) throw membershipError;
      if (!membership || !["leader", "deputy"].includes(String(membership.role).toLowerCase()))
        return out({ error: "تغییر پرچم گروه فقط برای رهبر و قائم‌مقام‌های گروه مجاز است." }, 403, origin);
      const { error: updateError } = await db.from("baladi_groups")
        .update({ flag_id: flagId }).eq("id", groupId);
      if (updateError) throw updateError;
      return out({ ok: true, flag_id: flagId }, 200, origin);
    }

    if (action === "update_group_description") {
      const groupId = String(body?.group_id || "");
      const description = String(body?.description || "").trim();
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      if (description.length > 500) return out({ error: "توضیحات گروه حداکثر می‌تواند ۵۰۰ نویسه باشد." }, 400, origin);
      const { data: membership, error: membershipError } = await db.from("baladi_group_members")
        .select("role").eq("group_id", groupId).eq("user_id", user.id).maybeSingle();
      if (membershipError) throw membershipError;
      if (!membership || membership.role !== "leader")
        return out({ error: "فقط رهبر گروه می‌تواند توضیحات باشگاه را ویرایش کند." }, 403, origin);
      const { error: updateError } = await db.from("baladi_groups")
        .update({ description }).eq("id", groupId);
      if (updateError) throw updateError;
      return out({ ok: true, description }, 200, origin);
    }

    if (action === "join_group") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data: currentMembership, error: membershipError } = await db.from("baladi_group_members")
        .select("group_id").eq("user_id", user.id).maybeSingle();
      if (membershipError) throw membershipError;
      if (currentMembership) return out({ error: "تو خودت عضو یک گروهی هستی. برای عضویت در گروه جدید، ابتدا باید از گروه فعلی خارج شوی." }, 409, origin);
      const { data, error } = await db.rpc("baladi_join_group", { p_user_id: user.id, p_group_id: groupId });
      if (error) return out({ error: error.message || "عضویت در گروه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "group_contribute") {
      const groupId = String(body?.group_id || "");
      const amount = Number(body?.amount || 0);
      if (!uuid(groupId) || !Number.isSafeInteger(amount))
        return out({ error: "مبلغ مشارکت یا شناسه گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_group_contribute", {
        p_user_id: user.id, p_group_id: groupId, p_amount: amount
      });
      if (error) return out({ error: error.message || "مشارکت در ارتقای گروه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "claim_group_daily_reward") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_claim_group_daily_reward", {
        p_user_id: user.id, p_group_id: groupId
      });
      if (error) return out({ error: error.message || "دریافت پاداش روزانه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "upgrade_group_capacity") {
      const groupId = String(body?.group_id || "");
      const capacity = Number(body?.new_capacity || 0);
      if (!uuid(groupId) || !Number.isInteger(capacity)) return out({ error: "اطلاعات افزایش ظرفیت معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_upgrade_group_capacity", { p_user_id: user.id, p_group_id: groupId, p_new_capacity: capacity });
      if (error) return out({ error: error.message || "افزایش ظرفیت انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "set_group_role") {
      const groupId = String(body?.group_id || "");
      const targetId = String(body?.target_user_id || "");
      const role = String(body?.role || "");
      if (!uuid(groupId) || !uuid(targetId)) return out({ error: "شناسه بازیکن یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_set_group_role", { p_actor_id: user.id, p_group_id: groupId, p_target_id: targetId, p_role: role });
      if (error) return out({ error: error.message || "تغییر مقام انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "remove_group_member") {
      const groupId = String(body?.group_id || "");
      const targetId = String(body?.target_user_id || "");
      if (!uuid(groupId) || !uuid(targetId)) return out({ error: "شناسه بازیکن یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_remove_group_member", { p_actor_id: user.id, p_group_id: groupId, p_target_id: targetId });
      if (error) return out({ error: error.message || "حذف عضو انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "transfer_group_leadership") {
      const groupId = String(body?.group_id || "");
      const targetId = String(body?.target_user_id || "");
      if (!uuid(groupId) || !uuid(targetId)) return out({ error: "شناسه بازیکن یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_transfer_group_leadership", { p_user_id: user.id, p_group_id: groupId, p_target_id: targetId });
      if (error) return out({ error: error.message || "انتقال رهبری انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "leave_group") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_leave_group", { p_user_id: user.id, p_group_id: groupId });
      if (error) return out({ error: error.message || "خروج از گروه انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "delete_group") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_delete_group", { p_user_id: user.id, p_group_id: groupId });
      if (error) return out({ error: error.message || "حذف گروه انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "group_duel_request_create") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_create_group_duel_request", {
        p_user_id: user.id, p_group_id: groupId
      });
      if (error) return out({ error: error.message || "ارسال درخواست بازی انجام نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 201, origin);
    }

    if (action === "group_duel_request_accept") {
      const requestId = String(body?.request_id || "");
      if (!uuid(requestId)) return out({ error: "شناسه درخواست معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_accept_group_duel_request", {
        p_user_id: user.id, p_request_id: requestId
      });
      if (error) return out({ error: error.message || "پذیرش درخواست بازی انجام نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 200, origin);
    }

    if (action === "group_chat_list") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const { data: membership, error: membershipError } = await db.from("baladi_group_members")
        .select("role").eq("group_id", groupId).eq("user_id", user.id).maybeSingle();
      if (membershipError) throw membershipError;
      if (!membership) return out({ error: "فقط اعضای گروه به گفت‌وگوی آن دسترسی دارند." }, 403, origin);
      const { data: messages, error } = await db.from("baladi_group_messages")
        .select("id,group_id,user_id,body,sticker_id,is_pinned,created_at")
        .eq("group_id", groupId).order("created_at", { ascending: false }).limit(50);
      if (error) throw error;
      const rows = (messages || []).reverse();
      const messageIds = rows.map((message: any) => Number(message.id));
      const { data: groupDuelRequests, error: requestsError } = messageIds.length
        ? await db.from("baladi_group_duel_requests")
            .select("id,message_id,requester_id,accepted_by,match_id,status,result,created_at,accepted_at,completed_at")
            .in("message_id", messageIds)
        : { data: [], error: null };
      if (requestsError) throw requestsError;
      const requestMap = new Map((groupDuelRequests || []).map((request: any) => {
        const expiredPending = request.status === "pending" && Date.now() - new Date(request.created_at).getTime() > 10 * 60 * 1000;
        return [Number(request.message_id), expiredPending ? { ...request, status: "expired" } : request];
      }));
      const ids = [...new Set(rows.map((message: any) => message.user_id))];
      const { data: profiles, error: profilesError } = ids.length
        ? await db.from("baladi_game_profiles").select("user_id,display_name,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star").in("user_id", ids)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((profile: any) => [profile.user_id, profile]));
      return out({ ok: true, role: membership.role, messages: rows.map((message: any) => ({
        ...message,
        player: profileMap.get(message.user_id) || { display_name: "بازیکن" },
        group_duel_request: requestMap.get(Number(message.id)) || null
      })) }, 200, origin);
    }

    if (action === "delete_group_message") {
      const groupId = String(body?.group_id || "");
      const messageId = Number(body?.message_id || 0);
      if (!uuid(groupId) || !Number.isSafeInteger(messageId) || messageId <= 0)
        return out({ error: "شناسه پیام یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_delete_group_message", {
        p_user_id: user.id, p_group_id: groupId, p_message_id: messageId
      });
      if (error) return out({ error: error.message || "حذف پیام انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "report_group_chat_message") {
      const groupId = String(body?.group_id || "");
      const messageId = Number(body?.message_id || 0);
      const reason = String(body?.reason || "");
      if (!uuid(groupId) || !Number.isSafeInteger(messageId) || messageId <= 0)
        return out({ error: "شناسه پیام یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_report_group_chat_message", {
        p_user_id: user.id, p_group_id: groupId, p_message_id: messageId, p_reason: reason
      });
      if (error) return out({ error: error.message || "گزارش پیام ثبت نشد." }, 409, origin);
      return out({ ok: true, result: data }, 201, origin);
    }

    if (action === "group_chat_send") {
      const groupId = String(body?.group_id || "");
      if (!uuid(groupId)) return out({ error: "شناسه گروه معتبر نیست." }, 400, origin);
      const bodyText = body?.sticker_id ? null : String(body?.body || "");
      const stickerId = body?.sticker_id ? String(body.sticker_id) : null;
      const { data, error } = await db.rpc("baladi_send_group_message", { p_user_id: user.id, p_group_id: groupId, p_body: bodyText, p_sticker_id: stickerId });
      if (error) return out({ error: error.message || "ارسال پیام گروه انجام نشد." }, 409, origin);
      return out({ ok: true, message: data }, 201, origin);
    }

    if (action === "pin_group_message") {
      const groupId = String(body?.group_id || "");
      const messageId = Number(body?.message_id || 0);
      const pinned = Boolean(body?.pinned);
      if (!uuid(groupId) || !Number.isInteger(messageId) || messageId <= 0) return out({ error: "شناسه پیام یا گروه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_pin_group_message", { p_user_id: user.id, p_group_id: groupId, p_message_id: messageId, p_pinned: pinned });
      if (error) return out({ error: error.message || "تغییر وضعیت پیام انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "matchmaking_join") {
      const { data, error } = await db.rpc("baladi_matchmaking_join", {
        p_user_id: user.id
      });
      if (error) return out({ error: error.message || "ورود به صف حریف‌یابی انجام نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 200, origin);
    }

    if (action === "matchmaking_status") {
      const { data, error } = await db.rpc("baladi_matchmaking_status", {
        p_user_id: user.id
      });
      if (error) return out({ error: error.message || "وضعیت حریف‌یابی دریافت نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 200, origin);
    }

    if (action === "matchmaking_cancel") {
      const { data, error } = await db.rpc("baladi_matchmaking_cancel", {
        p_user_id: user.id
      });
      if (error) return out({ error: error.message || "لغو حریف‌یابی انجام نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 200, origin);
    }

    if (action === "active_duel") {
      const { data: match, error } = await db.from("baladi_duel_matches")
        .select("id,status,started_at")
        .eq("status", "active")
        .or(`player_one.eq.${user.id},player_two.eq.${user.id}`)
        .order("started_at", { ascending: false }).limit(1).maybeSingle();
      if (error) throw error;
      if (!match) return out({ ok: true, match_id: null, state: null }, 200, origin);
      const { data: state, error: stateError } = await db.rpc("baladi_duel_state", { p_user_id: user.id, p_match_id: match.id });
      if (stateError) throw stateError;
      return out({ ok: true, match_id: match.id, state }, 200, origin);
    }

    if (action === "duel_history") {
      const { data, error } = await db.rpc("baladi_duel_history", { p_user_id: user.id });
      if (error) return out({ error: error.message || "تاریخچه مسابقات دریافت نشد." }, 409, origin);
      return out({ ok: true, history: data || [] }, 200, origin);
    }

    if (action === "duel_invites_list") {
      const { data: invites, error } = await db.from("baladi_duel_invites")
        .select("id,sender_id,created_at,expires_at,status")
        .eq("recipient_id", user.id).eq("status", "pending")
        .gt("expires_at", new Date().toISOString())
        .order("created_at", { ascending: false }).limit(20);
      if (error) throw error;
      const ids = [...new Set((invites || []).map((invite: any) => invite.sender_id))];
      const { data: profiles, error: profilesError } = ids.length
        ? await db.from("baladi_game_profiles").select("user_id,display_name,current_level,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star").in("user_id", ids)
        : { data: [], error: null };
      if (profilesError) throw profilesError;
      const profileMap = new Map((profiles || []).map((profile: any) => [profile.user_id, profile]));
      return out({ ok: true, invites: (invites || []).map((invite: any) => ({ ...invite, sender: profileMap.get(invite.sender_id) || { display_name: "بازیکن" } })) }, 200, origin);
    }

    if (action === "send_duel_invite") {
      const targetId = String(body?.recipient_id || "");
      if (!uuid(targetId)) return out({ error: "شناسه بازیکن معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_send_duel_invite", { p_sender_id: user.id, p_recipient_id: targetId });
      if (error) return out({ error: error.message || "ارسال دعوت انجام نشد." }, 409, origin);
      return out({ ok: true, invite: data }, 201, origin);
    }

    if (action === "accept_duel_invite") {
      const inviteId = String(body?.invite_id || "");
      if (!uuid(inviteId)) return out({ error: "شناسه درخواست معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_accept_duel_invite", { p_user_id: user.id, p_invite_id: inviteId });
      if (error) return out({ error: error.message || "پذیرش مسابقه انجام نشد." }, 409, origin);
      return out({ ok: true, ...data }, 200, origin);
    }

    if (action === "decline_duel_invite") {
      const inviteId = String(body?.invite_id || "");
      if (!uuid(inviteId)) return out({ error: "شناسه درخواست معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_decline_duel_invite", { p_user_id: user.id, p_invite_id: inviteId });
      if (error) return out({ error: error.message || "رد درخواست انجام نشد." }, 409, origin);
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "duel_enter") {
      const matchId = String(body?.match_id || "");
      if (!uuid(matchId)) return out({ error: "شناسه مسابقه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_enter_duel", {
        p_user_id: user.id, p_match_id: matchId
      });
      if (error) return out({ error: error.message || "ورود به مسابقه ثبت نشد." }, 409, origin);
      return out({ ok: true, entry: data }, 200, origin);
    }

    if (action === "duel_state") {
      const matchId = String(body?.match_id || "");
      if (!uuid(matchId)) return out({ error: "شناسه مسابقه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_duel_state", { p_user_id: user.id, p_match_id: matchId });
      if (error) return out({ error: error.message || "وضعیت مسابقه دریافت نشد." }, 409, origin);
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("coins,wins,losses,current_level,display_name,xp_total,experience_level,has_gold_star").eq("user_id", user.id).single();
      if (profileError) throw profileError;
      const opponentId = String(data?.opponent_id || "");
      const { data: opponentProfile, error: opponentError } = uuid(opponentId)
        ? await db.from("baladi_game_profiles").select("user_id,display_name,has_gold_star,is_verified").eq("user_id", opponentId).maybeSingle()
        : { data: null, error: null };
      if (opponentError) throw opponentError;
      return out({ ok: true, state: data, profile, opponent_profile: opponentProfile }, 200, origin);
    }

    if (action === "duel_submit_word") {
      const matchId = String(body?.match_id || "");
      const word = String(body?.word || "");
      if (!uuid(matchId) || word.trim().length < 2 || word.length > 24)
        return out({ error: "اطلاعات واژه یا مسابقه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_duel_submit_word", { p_user_id: user.id, p_match_id: matchId, p_word: word });
      if (error) return out({ error: error.message || "بررسی واژه انجام نشد." }, 409, origin);
      // A profile read is only needed when the entire match is completed and rewards are applied.
      if (data?.match_complete) {
        const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
          .select("coins,wins,losses,current_level,display_name,xp_total,experience_level").eq("user_id", user.id).single();
        if (profileError) throw profileError;
        return out({ ok: true, result: data, profile }, 200, origin);
      }
      return out({ ok: true, result: data }, 200, origin);
    }

    if (action === "duel_spend_hint") {
      const matchId = String(body?.match_id || "");
      const hintType = String(body?.hint_type || "");
      if (!uuid(matchId)) return out({ error: "شناسه مسابقه معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_duel_spend_hint", { p_user_id: user.id, p_match_id: matchId, p_hint_type: hintType });
      if (error) return out({ error: error.message || "استفاده از راهنمای مسابقه انجام نشد." }, 409, origin);
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("coins,wins,losses,current_level,display_name,xp_total,experience_level").eq("user_id", user.id).single();
      if (profileError) throw profileError;
      return out({ ok: true, result: data, profile }, 200, origin);
    }

    if (action === "start_session") {
      const { error: ensureError } = await db.from("baladi_game_profiles")
        .upsert({ user_id: user.id }, { onConflict: "user_id", ignoreDuplicates: true });
      if (ensureError) throw ensureError;
      const referralCode = String(user.user_metadata?.referral_code || "").trim();
      if (referralCode) {
        const { error: referralError } = await db.rpc("baladi_process_referral", {
          p_invited_user: user.id, p_referral_code: referralCode
        });
        if (referralError) throw referralError;
      }
      const { data: staleSessions, error: staleError } = await db.from("baladi_game_sessions")
        .select("id").eq("user_id", user.id).is("ended_at", null);
      if (staleError) throw staleError;
      for (const stale of (staleSessions || [])) {
        await db.rpc("baladi_touch_session", {
          p_session_id: stale.id, p_user_id: user.id, p_close: true
        });
      }
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("current_level,coins,diamonds,name_change_count,sessions_count,display_name,daily_streak,last_checkin_date,avatar_path,avatar_unlocked,equipped_frame_id,equipped_avatar_id,wins,losses,is_verified,player_tag,has_gold_star").eq("user_id", user.id).single();
      if (profileError) throw profileError;
      const { data: session, error: insertError } = await db.from("baladi_game_sessions").insert({
        user_id: user.id,
        start_level: profile.current_level,
        end_level: profile.current_level,
        device_platform: "android"
      }).select("id,started_at").single();
      if (insertError) throw insertError;
      const { error: updateError } = await db.from("baladi_game_profiles").update({
        sessions_count: (Number(profile.sessions_count) || 0) + 1,
        last_played_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      }).eq("user_id", user.id);
      if (updateError) throw updateError;
      const { data: savedWords, error: wordsError } = await db.from("baladi_game_events")
        .select("metadata").eq("user_id", user.id).eq("event_type", "word_found")
        .eq("level_number", profile.current_level);
      if (wordsError) throw wordsError;
      const foundWords = (savedWords || []).map((item: any) => String(item.metadata?.word || "")).filter(Boolean);
      const { data: savedBonusWords, error: bonusWordsError } = await db.from("baladi_game_events")
        .select("metadata").eq("user_id", user.id).eq("event_type", "bonus_word_found")
        .eq("level_number", profile.current_level);
      if (bonusWordsError) throw bonusWordsError;
      const foundBonusWords = (savedBonusWords || []).map((item: any) => String(item.metadata?.word || "")).filter(Boolean);
      return out({ ok: true, session, profile, found_words: foundWords, found_bonus_words: foundBonusWords }, 201, origin);
    }

    if (action === "touch_session" || action === "end_session") {
      const sessionId = body?.session_id;
      if (!uuid(sessionId)) return out({ error: "شناسه نشست بازی معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_touch_session", {
        p_session_id: sessionId,
        p_user_id: user.id,
        p_close: action === "end_session"
      });
      if (error) throw error;
      return out({ ok: true, profile: data }, 200, origin);
    }

    if (action === "complete_level") {
      const level = Number(body?.level);
      if (!Number.isInteger(level) || level < 1 || level > 10000) return out({ error: "شماره مرحله معتبر نیست." }, 400, origin);
      const sessionId = body?.session_id;
      if (!uuid(sessionId)) return out({ error: "نشست فعال بازی معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_complete_level", { p_user_id: user.id, p_level: level, p_session_id: sessionId });
      if (error) return out({ error: error.message || "ثبت مرحله انجام نشد." }, 409, origin);
      if (uuid(body?.session_id)) {
        await db.from("baladi_game_sessions").update({ end_level: Math.min(10000, level + 1) })
          .eq("id", body.session_id).eq("user_id", user.id).is("ended_at", null);
      }
      return out({ ok: true, profile: data }, 200, origin);
    }

    if (action === "use_hint") {
      const sessionId = body?.session_id;
      const level = Number(body?.level);
      const word = String(body?.word || "").trim().normalize("NFC");
      if (!uuid(sessionId) || !Number.isInteger(level) || level < 1 || word.length < 2 || word.length > 24)
        return out({ error: "اطلاعات راهنما معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_spend_hint", {
        p_user_id: user.id, p_session_id: sessionId, p_level: level, p_word: word
      });
      if (error) return out({ error: error.message || "مصرف سکه برای راهنما انجام نشد." }, 409, origin);
      return out({ ok: true, profile: data }, 200, origin);
    }

    if (action === "word_treasure_get") {
      const collected = new Map<string, any>();
      let offset = 0;
      const pageSize = 1000;
      while (true) {
        const { data: events, error: eventsError } = await db.from("baladi_game_events")
          .select("metadata,event_type,level_number,created_at")
          .eq("user_id", user.id)
          .in("event_type", ["word_found", "bonus_word_found"])
          .order("created_at", { ascending: true })
          .range(offset, offset + pageSize - 1);
        if (eventsError) throw eventsError;
        for (const event of (events || [])) {
          const word = String(event.metadata?.word || "").trim();
          if (!word) continue;
          const key = word.toLocaleLowerCase("fa-IR");
          if (!collected.has(key)) {
            collected.set(key, {
              word,
              word_type: event.event_type === "bonus_word_found" ? "bonus" : "answer",
              level: Number(event.level_number || 0),
              found_at: event.created_at
            });
          }
        }
        if (!events || events.length < pageSize) break;
        offset += pageSize;
      }
      const { data: claims, error: claimsError } = await db.from("baladi_word_treasure_claims")
        .select("word_threshold,reward_type,reward_amount,claimed_at")
        .eq("user_id", user.id)
        .order("word_threshold", { ascending: true });
      if (claimsError) throw claimsError;
      const words = Array.from(collected.values());
      return out({
        ok: true,
        word_count: words.length,
        words,
        claims: claims || [],
        rewards: [
          { threshold: 100, reward_type: "diamonds", reward_amount: 1 },
          { threshold: 150, reward_type: "coins", reward_amount: 1000 },
          { threshold: 200, reward_type: "diamonds", reward_amount: 1 },
          { threshold: 300, reward_type: "diamonds", reward_amount: 2 },
          { threshold: 500, reward_type: "coins", reward_amount: 4000 }
        ]
      }, 200, origin);
    }

    if (action === "word_treasure_claim") {
      const threshold = Number(body?.threshold);
      if (![100, 150, 200, 300, 500].includes(threshold))
        return out({ error: "جایزهٔ انتخاب‌شده معتبر نیست." }, 400, origin);
      const { data, error } = await db.rpc("baladi_claim_word_treasure_reward", {
        p_user_id: user.id,
        p_threshold: threshold
      });
      if (error) return out({ error: error.message || "دریافت جایزه انجام نشد." }, 409, origin);
      return out({ ok: true, ...(data || {}) }, 200, origin);
    }

    if (action === "word_found") {
      const word = String(body?.word || "").trim().normalize("NFC").replace(/[ي]/g, "ی").replace(/[ك]/g, "ک").replace(/[‌ـ]/g, "");
      const sessionId = body?.session_id;
      const level = Number(body?.level);
      if (!uuid(sessionId) || !Number.isInteger(level) || level < 1 || word.length < 2 || word.length > 24)
        return out({ error: "اطلاعات کلمه معتبر نیست." }, 400, origin);
      const { data: activeSession, error: sessionError } = await db.from("baladi_game_sessions")
        .select("id").eq("id", sessionId).eq("user_id", user.id).is("ended_at", null).maybeSingle();
      if (sessionError) throw sessionError;
      if (!activeSession) return out({ error: "نشست بازی فعال نیست." }, 409, origin);
      const { data: current, error: currentError } = await db.from("baladi_game_profiles")
        .select("current_level,coins,words_found,bonus_words_found").eq("user_id", user.id).single();
      if (currentError) throw currentError;
      if (Number(current.current_level) !== level)
        return out({ error: "این مرحله در حساب شما فعال نیست." }, 409, origin);
      const { data: catalog, error: catalogError } = await db.from("baladi_game_level_catalog")
        .select("answers,letters").eq("level_number", level).eq("is_active", true).maybeSingle();
      if (catalogError) throw catalogError;
      if (!catalog) return out({ error: "اطلاعات مرحله در سرور موجود نیست." }, 404, origin);
      const availableLetters = new Map<string, number>();
      for (const letter of (catalog.letters || [])) {
        const normalizedLetter = String(letter).normalize("NFC").replace(/[ي]/g, "ی").replace(/[ك]/g, "ک");
        availableLetters.set(normalizedLetter, (availableLetters.get(normalizedLetter) || 0) + 1);
      }
      let canBeFormed = true;
      for (const character of Array.from(word)) {
        const remaining = availableLetters.get(character) || 0;
        if (remaining < 1) { canBeFormed = false; break; }
        availableLetters.set(character, remaining - 1);
      }
      if (!canBeFormed)
        return out({ error: "این واژه با حروف همین مرحله ساخته نمی‌شود." }, 400, origin);
      const isAnswer = (catalog.answers || []).includes(word);
      if (!isAnswer) {
        const { data: dictionaryEntry, error: dictionaryError } = await db.from("baladi_game_dictionary")
          .select("word").eq("word", word).maybeSingle();
        if (dictionaryError) throw dictionaryError;
        if (!dictionaryEntry)
          return out({ error: "این واژه در واژه‌نامه فارسی تأیید نشده است." }, 400, origin);
      }
      const eventType = isAnswer ? "word_found" : "bonus_word_found";
      const reward = isAnswer ? 3 : 7;
      const eventKey = level + ":" + word;
      const { error: eventError } = await db.from("baladi_game_events").insert({
        user_id: user.id, session_id: sessionId, event_type: eventType,
        event_key: eventKey, level_number: level, coin_delta: reward,
        metadata: { word, source: isAnswer ? "answer" : "dictionary_bonus" }
      });
      if (eventError && eventError.code !== "23505") throw eventError;
      if (!eventError) {
        const { data: updatedProfile, error: profileUpdateError } = await db.from("baladi_game_profiles").update({
          words_found: Number(current.words_found || 0) + 1,
          bonus_words_found: Number(current.bonus_words_found || 0) + (isAnswer ? 0 : 1),
          coins: Number(current.coins || 0) + reward,
          updated_at: new Date().toISOString()
        }).eq("user_id", user.id)
          .select("coins,current_level,completed_levels,levels_completed,total_play_seconds,sessions_count,words_found,bonus_words_found,hints_used,last_played_at")
          .single();
        if (profileUpdateError) throw profileUpdateError;
        return out({ ok: true, profile: updatedProfile, word_type: isAnswer ? "answer" : "bonus", coins_awarded: reward }, 200, origin);
      }
      const { data: unchangedProfile } = await db.from("baladi_game_profiles")
        .select("coins,current_level,completed_levels,levels_completed,total_play_seconds,sessions_count,words_found,bonus_words_found,hints_used,last_played_at")
        .eq("user_id", user.id).single();
      return out({ ok: true, profile: unchangedProfile, word_type: isAnswer ? "answer" : "bonus", coins_awarded: 0, already_found: true }, 200, origin);
    }

    if (action === "meaning_matches_list") {
      const matchSelect = "id,player_one,player_two,status,current_round,active_player_id,turn_deadline_at,player_one_score,player_two_score,player_one_missed_turns,player_two_missed_turns,winner_ids,created_at,completed_at";
      const participantFilter = `player_one.eq.${user.id},player_two.eq.${user.id}`;
      const [{ data: pendingMatches, error: pendingMatchesError }, { data: activeMatches, error: activeMatchesError }, { data: finishedMatches, error: finishedMatchesError }] = await Promise.all([
        db.from("baladi_meaning_matches")
          .select(matchSelect)
          .or(participantFilter)
          .eq("status", "pending")
          .order("created_at", { ascending: false })
          .limit(20),
        db.from("baladi_meaning_matches")
          .select(matchSelect)
          .or(participantFilter)
          .eq("status", "active")
          .order("created_at", { ascending: false })
          .limit(10),
        db.from("baladi_meaning_matches")
          .select(matchSelect)
          .or(participantFilter)
          .in("status", ["completed", "forfeit", "declined", "expired"])
          .order("created_at", { ascending: false })
          .limit(20)
      ]);
      if (pendingMatchesError) throw pendingMatchesError;
      if (activeMatchesError) throw activeMatchesError;
      if (finishedMatchesError) throw finishedMatchesError;
      const matchRows = [...(pendingMatches || []), ...(activeMatches || []), ...(finishedMatches || [])];
      if (matchRows.length === 0) return out({ ok: true, matches: [] }, 200, origin);

      const matchIds = matchRows.map((match: any) => match.id);
      const opponentIds = [...new Set(matchRows.map((match: any) =>
        match.player_one === user.id ? match.player_two : match.player_one
      ))];
      const [{ data: turns, error: turnsError }, { data: opponents, error: opponentsError }] = await Promise.all([
        db.from("baladi_meaning_turns")
          .select("match_id,round_no,user_id,status,score,missed_turns,deadline_at,entered_at,completed_at")
          .eq("user_id", user.id)
          .in("match_id", matchIds),
        db.from("baladi_game_profiles")
          .select("user_id,display_name,player_tag,avatar_path,equipped_frame_id,equipped_avatar_id,is_verified,has_gold_star")
          .in("user_id", opponentIds)
      ]);
      if (turnsError) throw turnsError;
      if (opponentsError) throw opponentsError;

      const turnsByKey = new Map((turns || []).map((turn: any) => [`${turn.match_id}:${turn.round_no}`, turn]));
      const opponentsById = new Map((opponents || []).map((profile: any) => [profile.user_id, profile]));
      const result = matchRows.map((match: any) => {
        const opponentId = match.player_one === user.id ? match.player_two : match.player_one;
        const myTurn = turnsByKey.get(`${match.id}:${match.current_round}`) || null;
        const opponent = opponentsById.get(opponentId) || null;
        return {
          ...match,
          opponent_id: opponentId,
          opponent_name: opponent?.display_name || "بازیکن بلدی",
          opponent_tag: opponent?.player_tag || "",
          opponent_avatar_path: opponent?.avatar_path || null,
          opponent_frame_id: opponent?.equipped_frame_id || null,
          opponent_avatar_id: opponent?.equipped_avatar_id || null,
          opponent_is_verified: !!opponent?.is_verified,
          opponent_has_gold_star: !!opponent?.has_gold_star,
          my_turn_status: myTurn?.status || "waiting",
          my_turn_score: Number(myTurn?.score || 0),
          my_missed_turns: Number(myTurn?.missed_turns || 0),
          is_my_turn: match.status === "active" && match.active_player_id === user.id
        };
      });
      return out({ ok: true, matches: result }, 200, origin);
    }

    if (action === "meaning_turn_start" || action === "meaning_turn_state" || action === "meaning_turn_answer") {
      const matchId = String(body?.match_id || "");
      if (!uuid(matchId)) return out({ error: "شناسه مسابقه معتبر نیست." }, 400, origin);
      const option = body?.option === undefined || body?.option === null ? null : Number(body.option);
      const option2 = body?.option2 === undefined || body?.option2 === null ? null : Number(body.option2);
      const questionId = body?.question_id === undefined || body?.question_id === null ? null : Number(body.question_id);
      if (action === "meaning_turn_answer" &&
          (!Number.isInteger(questionId) || questionId <= 0 || !Number.isInteger(option) || option < 0 || option > 3 ||
           (option2 !== null && (!Number.isInteger(option2) || option2 < 0 || option2 > 3 || option2 === option)))) {
        return out({ error: "پاسخ انتخاب‌شده معتبر نیست." }, 400, origin);
      }
      const turnAction = action === "meaning_turn_start" ? "start" :
        action === "meaning_turn_state" ? "state" : "answer";
      const { data, error } = await db.rpc("baladi_meaning_turn_action", {
        p_user_id: user.id,
        p_match_id: matchId,
        p_action: turnAction,
        p_question_id: questionId,
        p_option: option,
        p_option2: option2
      });
      if (error) return out({ error: error.message || "عملیات نوبت انجام نشد." }, 409, origin);
      let turn = data;
      if (data?.status === "completed" || data?.status === "forfeit") {
        const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
          .select("coins,diamonds,meaning_wins,meaning_losses,xp_total,experience_level")
          .eq("user_id", user.id).single();
        if (profileError) throw profileError;
        turn = { ...data, profile };
      }
      return out({ ok: true, turn }, 200, origin);
    }

    if (action === "meaning_hint_use") {
      const matchId = String(body?.match_id || "");
      const questionId = body?.question_id === undefined || body?.question_id === null ? null : Number(body.question_id);
      const hintType = String(body?.hint_type || "");
      if (!uuid(matchId) || !Number.isInteger(questionId) || questionId <= 0 ||
          !["remove_two", "double", "skip"].includes(hintType)) {
        return out({ error: "درخواست راهنمای مسابقه معتبر نیست." }, 400, origin);
      }
      const { data, error } = await db.rpc("baladi_meaning_use_hint", {
        p_user_id: user.id,
        p_match_id: matchId,
        p_question_id: questionId,
        p_hint_type: hintType
      });
      if (error) return out({ error: error.message || "استفاده از راهنما انجام نشد." }, 409, origin);
      return out({ ok: true, hint: data }, 200, origin);
    }

    if (action === "meaning_match_invite" || action === "meaning_match_create") {
      const opponentId = String(body?.opponent_id || "");
      if (!uuid(opponentId) || opponentId === user.id) {
        return out({ error: "شناسه حریف معتبر نیست." }, 400, origin);
      }
      const { data, error } = await db.rpc("baladi_meaning_send_invite", {
        p_user_id: user.id,
        p_opponent_id: opponentId
      });
      if (error) {
        return out({ error: error.message || "ارسال درخواست بازی انجام نشد." }, 409, origin);
      }
      return out({ ok: true, match: data }, 201, origin);
    }

    if (action === "meaning_match_invite_accept" || action === "meaning_match_invite_decline") {
      const matchId = String(body?.match_id || "");
      if (!uuid(matchId)) return out({ error: "شناسه درخواست معتبر نیست." }, 400, origin);
      const rpcName = action === "meaning_match_invite_accept"
        ? "baladi_meaning_accept_invite"
        : "baladi_meaning_decline_invite";
      const { data, error } = await db.rpc(rpcName, {
        p_user_id: user.id,
        p_match_id: matchId
      });
      if (error) return out({ error: error.message || "پاسخ به درخواست بازی انجام نشد." }, 409, origin);
      if (data?.ok === false) return out({ ok: false, error: data.error || "این درخواست دیگر معتبر نیست." }, 409, origin);
      return out({ ok: true, match: data }, 200, origin);
    }

    return out({ error: "عملیات ناشناخته است." }, 400, origin);
  } catch (error) {
    console.error("baladi-game error", error);
    return out({ error: "ارتباط با حساب بازی انجام نشد. دوباره تلاش کن." }, 500, origin);
  }
});
