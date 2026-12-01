import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") || "";
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") || "";
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const BAZAAR_CLIENT_ID = Deno.env.get("CAFEBAZAAR_CLIENT_ID") || "";
const BAZAAR_CLIENT_SECRET = Deno.env.get("CAFEBAZAAR_CLIENT_SECRET") || "";
const BAZAAR_REFRESH_TOKEN = Deno.env.get("CAFEBAZAAR_REFRESH_TOKEN") || "";
const PACKAGE_NAME = "ir.alishams.baladi";
const BAZAAR_BASE = "https://pardakht.cafebazaar.ir/devapi/v2/api";
const BAZAAR_TOKEN_URL = "https://pardakht.cafebazaar.ir/devapi/v2/auth/token/";
const PRODUCT_COINS: Record<string, number> = {
  coins_1000: 1000,
  coins_2500: 2500,
  coins_6000: 6000,
  coins_12000: 12000,
  coins_25000: 25000,
};
const ALLOWED_ORIGINS = new Set(["https://alishams.ir", "https://www.alishams.ir"]);

function responseHeaders(origin: string) {
  return {
    "Access-Control-Allow-Origin": ALLOWED_ORIGINS.has(origin) ? origin : "https://alishams.ir",
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
  };
}

function out(body: unknown, status: number, origin: string) {
  return new Response(JSON.stringify(body), { status, headers: responseHeaders(origin) });
}

function safeJson(value: string): Record<string, unknown> {
  try {
    const parsed = JSON.parse(value);
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}

async function getBazaarAccessToken(): Promise<string> {
  if (!BAZAAR_CLIENT_ID || !BAZAAR_CLIENT_SECRET || !BAZAAR_REFRESH_TOKEN) {
    throw new Error("Bazaar OAuth credentials are not configured.");
  }

  const form = new URLSearchParams();
  form.set("grant_type", "refresh_token");
  form.set("client_id", BAZAAR_CLIENT_ID);
  form.set("client_secret", BAZAAR_CLIENT_SECRET);
  form.set("refresh_token", BAZAAR_REFRESH_TOKEN);

  const response = await fetch(BAZAAR_TOKEN_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded",
      "Accept": "application/json",
    },
    body: form.toString(),
  });
  const result = safeJson(await response.text());
  const accessToken = String(result.access_token || "");
  if (!response.ok || !accessToken) {
    console.error("Bazaar OAuth token refresh failed:", response.status, String(result.error || ""));
    throw new Error("Could not obtain a Bazaar API access token.");
  }
  return accessToken;
}

async function validateBazaarPurchase(productId: string, purchaseToken: string) {
  const accessToken = await getBazaarAccessToken();
  const url = BAZAAR_BASE + "/validate/" +
    encodeURIComponent(PACKAGE_NAME) + "/inapp/" +
    encodeURIComponent(productId) + "/purchases/" +
    encodeURIComponent(purchaseToken) + "/";

  const response = await fetch(url, {
    method: "GET",
    headers: {
      "Authorization": "Bearer " + accessToken,
      "Accept": "application/json",
    },
  });
  const data = safeJson(await response.text());
  return { response, data };
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin") || "";
  if (req.method === "OPTIONS") return new Response("ok", { headers: responseHeaders(origin) });
  if (req.method !== "POST") return out({ ok: false, error: "Method not allowed." }, 405, origin);
  if (origin && !ALLOWED_ORIGINS.has(origin)) return out({ ok: false, error: "Origin not allowed." }, 403, origin);

  try {
    if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !SERVICE_ROLE_KEY) {
      return out({ ok: false, error: "تنظیمات سرور بازی کامل نیست." }, 503, origin);
    }
    if (!BAZAAR_CLIENT_ID || !BAZAAR_CLIENT_SECRET || !BAZAAR_REFRESH_TOKEN) {
      return out({ ok: false, error: "اعتبارنامه امن API بازار در تنظیمات Supabase ثبت نشده است." }, 503, origin);
    }

    const authorization = req.headers.get("Authorization") || "";
    const jwt = authorization.replace(/^Bearer\s+/i, "");
    if (!jwt) return out({ ok: false, error: "نشست کاربری معتبر نیست." }, 401, origin);

    const authClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(jwt);
    const user = authData?.user;
    if (authError || !user?.id) {
      return out({ ok: false, error: "برای خرید سکه وارد حساب کاربری شو." }, 401, origin);
    }

    const body = await req.json().catch(() => ({}));
    const productId = String(body?.product_id || "");
    const purchaseToken = String(body?.purchase_token || "").trim();
    const expectedPayload = "baladi:" + user.id;
    const clientPayload = String(body?.developer_payload || "");

    if (!Object.hasOwn(PRODUCT_COINS, productId)) {
      return out({ ok: false, error: "شناسه بسته سکه معتبر نیست." }, 400, origin);
    }
    if (purchaseToken.length < 8 || purchaseToken.length > 4096) {
      return out({ ok: false, error: "توکن خرید معتبر نیست." }, 400, origin);
    }
    if (clientPayload !== expectedPayload) {
      return out({ ok: false, error: "این خرید به حساب کاربری فعلی تعلق ندارد." }, 403, origin);
    }

    const db = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const coins = PRODUCT_COINS[productId];

    let { data: purchase, error: findError } = await db
      .from("baladi_bazaar_purchases")
      .select("*")
      .eq("purchase_token", purchaseToken)
      .maybeSingle();
    if (findError) throw findError;

    if (!purchase) {
      const inserted = await db.from("baladi_bazaar_purchases").insert({
        user_id: user.id,
        product_id: productId,
        coins,
        purchase_token: purchaseToken,
        order_id: String(body?.order_id || "").slice(0, 160),
        developer_payload: clientPayload,
        status: "pending",
      }).select("*").single();

      if (inserted.error) {
        if (inserted.error.code !== "23505") throw inserted.error;
        const retry = await db.from("baladi_bazaar_purchases").select("*")
          .eq("purchase_token", purchaseToken).maybeSingle();
        if (retry.error || !retry.data) throw retry.error || new Error("Purchase record could not be loaded.");
        purchase = retry.data;
      } else {
        purchase = inserted.data;
      }
    }

    if (purchase.user_id !== user.id || purchase.product_id !== productId || Number(purchase.coins) !== coins) {
      return out({ ok: false, error: "این توکن قبلاً به خرید دیگری اختصاص یافته است." }, 409, origin);
    }

    let validationResponse: Response;
    let verification: Record<string, unknown>;
    try {
      const validation = await validateBazaarPurchase(productId, purchaseToken);
      validationResponse = validation.response;
      verification = validation.data;
    } catch (error) {
      console.error("Bazaar purchase validation request failed:", error);
      return out({ ok: false, error: "ارتباط امن با API بازار برقرار نشد. کمی بعد دوباره تلاش کن." }, 503, origin);
    }

    if (!validationResponse.ok) {
      const errorCode = String(verification.error || "");
      if (errorCode === "not_found") {
        return out({ ok: false, error: "بازار این خرید را تأیید نکرد." }, 409, origin);
      }
      console.error("Bazaar validation returned an error:", validationResponse.status, errorCode);
      return out({ ok: false, error: "اعتبارسنجی خرید در بازار ناموفق بود. تنظیمات API بازار را بررسی کن." }, 503, origin);
    }

    if (Number(verification.purchaseState) !== 0) {
      return out({ ok: false, error: "این خرید در بازار لغو یا بازپرداخت شده است." }, 409, origin);
    }
    if (String(verification.developerPayload || "") !== expectedPayload) {
      return out({ ok: false, error: "اطلاعات مالکیت خرید با حساب کاربری مطابقت ندارد." }, 403, origin);
    }

    const consumptionState = Number(verification.consumptionState);
    if (consumptionState !== 0 && consumptionState !== 1) {
      return out({ ok: false, error: "وضعیت مصرف خرید در بازار معتبر نیست." }, 409, origin);
    }

    if (purchase.status === "credited") {
      const { data: profile, error: profileError } = await db.from("baladi_game_profiles")
        .select("coins").eq("user_id", user.id).maybeSingle();
      if (profileError) throw profileError;
      return out({
        ok: true,
        already_credited: true,
        coins_added: 0,
        coins: Number(profile?.coins || 0),
        consume_required: consumptionState === 1,
      }, 200, origin);
    }

    const hadVerifiedRecord = Boolean(purchase.verified_at) &&
      ["verified", "consuming", "consumed"].includes(String(purchase.status));
    if (consumptionState === 0 && !hadVerifiedRecord) {
      return out({ ok: false, error: "این توکن قبلاً مصرف شده و سابقه تأیید معتبری در سرور ندارد." }, 409, origin);
    }

    const now = new Date().toISOString();
    const saved = await db.from("baladi_bazaar_purchases").update({
      status: consumptionState === 0 ? "consumed" : "verified",
      validation_response: verification,
      verified_at: purchase.verified_at || now,
      last_error: "",
      updated_at: now,
    }).eq("id", purchase.id).select("*").single();
    if (saved.error) throw saved.error;

    const { data: creditResult, error: creditError } = await db.rpc(
      "baladi_credit_bazaar_purchase",
      { p_purchase_id: purchase.id },
    );
    if (creditError) {
      return out({ ok: false, error: "خرید تأیید شد، اما ثبت سکه‌ها کامل نشد. بازیابی خودکار را دوباره اجرا کن." }, 503, origin);
    }

    return out({
      ok: true,
      already_credited: Boolean(creditResult?.already_credited),
      coins_added: Number(creditResult?.coins_added || coins),
      coins: Number(creditResult?.coins || 0),
      consume_required: consumptionState === 1,
    }, 200, origin);
  } catch (error) {
    console.error("baladi-bazaar-purchase", error);
    return out({ ok: false, error: "پردازش خرید در سرور ناموفق بود." }, 500, origin);
  }
});
