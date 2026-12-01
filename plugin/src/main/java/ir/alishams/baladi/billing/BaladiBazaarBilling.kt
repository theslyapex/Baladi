package ir.alishams.baladi.billing

import androidx.activity.ComponentActivity
import ir.cafebazaar.poolakey.Connection
import ir.cafebazaar.poolakey.Payment
import ir.cafebazaar.poolakey.config.PaymentConfiguration
import ir.cafebazaar.poolakey.config.SecurityCheck
import ir.cafebazaar.poolakey.request.PurchaseRequest
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import org.json.JSONArray
import org.json.JSONObject

class BaladiBazaarBilling(godot: Godot) : GodotPlugin(godot) {
    private var payment: Payment? = null
    private var paymentConnection: Connection? = null
    @Volatile private var connecting = false
    @Volatile private var connected = false

    override fun getPluginName(): String = "BaladiBazaarBilling"

    override fun getPluginSignals(): Set<SignalInfo> = setOf(
        SignalInfo("billing_ready", Boolean::class.javaPrimitiveType!!),
        SignalInfo("billing_error", String::class.java),
        SignalInfo("billing_disconnected"),
        SignalInfo("sku_details_received", String::class.java),
        SignalInfo("unconsumed_purchases_received", String::class.java),
        SignalInfo("unconsumed_purchases_failed", String::class.java),
        SignalInfo("sku_details_failed", String::class.java),
        SignalInfo("purchase_started", String::class.java),
        SignalInfo("purchase_succeeded", String::class.java, String::class.java, String::class.java, String::class.java),
        SignalInfo("purchase_cancelled", String::class.java),
        SignalInfo("purchase_failed", String::class.java, String::class.java),
        SignalInfo("consume_succeeded", String::class.java),
        SignalInfo("consume_failed", String::class.java, String::class.java)
    )

    @UsedByGodot
    fun isConnected(): Boolean = connected

    @UsedByGodot
    fun connectBilling() {
        runOnHostThread {
            if (connected) {
                emitSignal("billing_ready", true)
                return@runOnHostThread
            }
            if (connecting) return@runOnHostThread

            val host = activity as? ComponentActivity
            if (host == null) {
                emitSignal("billing_error", "فعال‌سازی پرداخت بازار در این نسخه ممکن نیست.")
                return@runOnHostThread
            }

            connecting = true
            try {
                val currentPayment = payment ?: Payment(
                    context = host,
                    config = PaymentConfiguration(localSecurityCheck = SecurityCheck.Enable(rsaPublicKey = "MIHNMA0GCSqGSIb3DQEBAQUAA4G7ADCBtwKBrwDB4N9n4h2V6VttW2fVBx8VgdXGrS2wSC46Emim4F38+kMxCbOt4Bn60CaokzeDj8LbTY8EvZED/9t8v91HG3oUHWcH+4AnOfsiqv31Dc63HqkVcjS01LlchbYlq6yvjYSiya9CKtXlTdNfIXe8JbtEjiGmPwX/K+hdd4w1kpo/WlGr44Vh29sNkhTEyl2lMWXsdnp3qlduO2fJknp6d24BK8RNs3Oz1HkzKbaPlWsCAwEAAQ=="))
                ).also { payment = it }

                paymentConnection = currentPayment.connect {
                    connectionSucceed {
                        connecting = false
                        connected = true
                        emitSignal("billing_ready", true)
                    }
                    connectionFailed { error ->
                        connecting = false
                        connected = false
                        emitSignal("billing_error", error.message ?: "اتصال به سرویس پرداخت بازار ناموفق بود.")
                    }
                    disconnected {
                        connecting = false
                        connected = false
                        emitSignal("billing_disconnected")
                    }
                }
            } catch (error: Throwable) {
                connecting = false
                connected = false
                emitSignal("billing_error", error.message ?: "راه‌اندازی پرداخت بازار ناموفق بود.")
            }
        }
    }

    @UsedByGodot
    fun queryProducts(productIdsJson: String) {
        runOnHostThread {
            val currentPayment = payment
            if (!connected || currentPayment == null) {
                emitSignal("sku_details_failed", "اتصال به بازار برقرار نیست.")
                return@runOnHostThread
            }

            try {
                val input = JSONArray(productIdsJson)
                val productIds = linkedSetOf<String>()
                for (index in 0 until input.length()) {
                    val id = input.optString(index).trim()
                    if (id.isNotEmpty()) productIds.add(id)
                }
                if (productIds.isEmpty()) {
                    emitSignal("sku_details_failed", "فهرست بسته‌های سکه خالی است.")
                    return@runOnHostThread
                }

                currentPayment.getInAppSkuDetails(productIds.toList()) {
                    getSkuDetailsSucceed { details ->
                        val result = JSONArray()
                        details.forEach { item ->
                            result.put(
                                JSONObject()
                                    .put("sku", item.sku)
                                    .put("price", item.price)
                                    .put("title", item.title)
                                    .put("description", item.description)
                            )
                        }
                        emitSignal("sku_details_received", result.toString())
                    }
                    getSkuDetailsFailed { error ->
                        emitSignal("sku_details_failed", error.message ?: "دریافت قیمت بسته‌ها از بازار ناموفق بود.")
                    }
                }
            } catch (error: Throwable) {
                emitSignal("sku_details_failed", error.message ?: "خواندن فهرست بسته‌های بازار ناموفق بود.")
            }
        }
    }

    @UsedByGodot
    fun queryUnconsumedPurchases() {
        runOnHostThread {
            val currentPayment = payment
            if (!connected || currentPayment == null) {
                emitSignal("unconsumed_purchases_failed", "اتصال به بازار برقرار نیست.")
                return@runOnHostThread
            }

            try {
                currentPayment.getPurchasedProducts {
                    querySucceed { purchases ->
                        val result = JSONArray()
                        purchases.forEach { info ->
                            result.put(
                                JSONObject()
                                    .put("product_id", info.productId)
                                    .put("purchase_token", info.purchaseToken)
                                    .put("order_id", info.orderId)
                                    .put("developer_payload", info.payload)
                            )
                        }
                        emitSignal("unconsumed_purchases_received", result.toString())
                    }
                    queryFailed { error ->
                        emitSignal("unconsumed_purchases_failed", error.message ?: "بازیابی خریدهای قبلی از بازار ناموفق بود.")
                    }
                }
            } catch (error: Throwable) {
                emitSignal("unconsumed_purchases_failed", error.message ?: "بازیابی خریدهای قبلی از بازار ناموفق بود.")
            }
        }
    }

    @UsedByGodot
    fun purchaseProduct(productId: String, developerPayload: String) {
        runOnHostThread {
            val id = productId.trim()
            val payload = developerPayload.trim()
            val currentPayment = payment
            val host = activity as? ComponentActivity

            if (id.isEmpty() || payload.isEmpty()) {
                emitSignal("purchase_failed", id, "اطلاعات بسته یا حساب کاربری کامل نیست.")
                return@runOnHostThread
            }
            if (!connected || currentPayment == null || host == null) {
                emitSignal("purchase_failed", id, "اتصال به بازار برقرار نیست. دوباره تلاش کن.")
                return@runOnHostThread
            }

            try {
                currentPayment.purchaseProduct(
                    registry = host.activityResultRegistry,
                    request = PurchaseRequest(productId = id, payload = payload)
                ) {
                    purchaseFlowBegan {
                        emitSignal("purchase_started", id)
                    }
                    purchaseSucceed { info ->
                        emitSignal(
                            "purchase_succeeded",
                            info.productId,
                            info.purchaseToken,
                            info.orderId,
                            info.payload
                        )
                    }
                    purchaseCanceled {
                        emitSignal("purchase_cancelled", id)
                    }
                    purchaseFailed { error ->
                        emitSignal("purchase_failed", id, error.message ?: "پرداخت بازار ناموفق بود.")
                    }
                    failedToBeginFlow { error ->
                        emitSignal("purchase_failed", id, error.message ?: "بازکردن پنجره پرداخت بازار ناموفق بود.")
                    }
                }
            } catch (error: Throwable) {
                emitSignal("purchase_failed", id, error.message ?: "شروع خرید از بازار ناموفق بود.")
            }
        }
    }

    @UsedByGodot
    fun consumeProduct(purchaseToken: String) {
        runOnHostThread {
            val token = purchaseToken.trim()
            val currentPayment = payment
            if (token.isEmpty()) {
                emitSignal("consume_failed", token, "توکن مصرف خرید خالی است.")
                return@runOnHostThread
            }
            if (!connected || currentPayment == null) {
                emitSignal("consume_failed", token, "اتصال به بازار برقرار نیست.")
                return@runOnHostThread
            }

            try {
                currentPayment.consumeProduct(token) {
                    consumeSucceed {
                        emitSignal("consume_succeeded", token)
                    }
                    consumeFailed { error ->
                        emitSignal("consume_failed", token, error.message ?: "تکمیل خرید در بازار ناموفق بود.")
                    }
                }
            } catch (error: Throwable) {
                emitSignal("consume_failed", token, error.message ?: "تکمیل خرید در بازار ناموفق بود.")
            }
        }
    }

    override fun onMainDestroy() {
        connected = false
        connecting = false
        paymentConnection?.disconnect()
        paymentConnection = null
        payment = null
    }
}
