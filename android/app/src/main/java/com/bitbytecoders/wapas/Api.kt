package com.bitbytecoders.wapas

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.MultipartBody
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.TimeUnit

data class Order(
    val id: String, val productName: String, val productDescription: String,
    val amountRupees: Double, val paymentMode: String, val status: String,
)

data class Verdict(
    val match: Boolean, val screenIntact: Boolean, val packagingOk: Boolean, val damage: String,
    val serialMatch: Boolean, val screenPhoto: Boolean,
    val sealNumber: String, val decision: String, val reason: String,
)

data class VerifyResult(val verdict: Verdict, val creditedRupees: Double, val walletBalanceRupees: Double)

data class Txn(val orderId: String, val amountRupees: Double, val decision: String, val reason: String)

data class Wallet(val name: String, val balanceRupees: Double, val transactions: List<Txn>)

class ApiException(message: String) : Exception(message)

/** Same endpoints as docs/api.md. Plain OkHttp + org.json to keep the starter dependency-light. */
object Api {
    private val base = BuildConfig.BASE_URL.trimEnd('/')
    private val http = OkHttpClient.Builder().readTimeout(60, TimeUnit.SECONDS).build()

    suspend fun pickups(): List<Order> = withContext(Dispatchers.IO) {
        val arr = JSONArray(get("/pickups"))
        (0 until arr.length()).map { arr.getJSONObject(it).toOrder() }
    }

    suspend fun wallet(customerId: String): Wallet = withContext(Dispatchers.IO) {
        val o = JSONObject(get("/wallet/$customerId"))
        val txns = o.getJSONArray("transactions")
        Wallet(
            name = o.getString("name"),
            balanceRupees = o.getDouble("balance_rupees"),
            transactions = (0 until txns.length()).map {
                val t = txns.getJSONObject(it)
                Txn(t.getString("order_id"), t.getDouble("amount_rupees"), t.getString("decision"), t.getString("reason"))
            },
        )
    }

    suspend fun verifyReturn(orderId: String, otp: String, photo: File, seal: File?): VerifyResult =
        withContext(Dispatchers.IO) {
            val body = MultipartBody.Builder().setType(MultipartBody.FORM)
                .addFormDataPart("otp", otp)
                .addFormDataPart("photo", "photo.jpg", jpeg(photo).toRequestBody(JPEG))
            if (seal != null) body.addFormDataPart("seal_photo", "seal.jpg", jpeg(seal).toRequestBody(JPEG))
            val req = Request.Builder().url("$base/returns/$orderId/verify").post(body.build()).build()
            val o = JSONObject(execute(req))
            val v = o.getJSONObject("verdict")
            VerifyResult(
                verdict = Verdict(
                    match = v.getBoolean("match"), screenIntact = v.getBoolean("screen_intact"),
                    packagingOk = v.getBoolean("packaging_ok"), damage = v.getString("damage"),
                    serialMatch = v.getBoolean("serial_match"),
                    screenPhoto = v.getBoolean("screen_photo"), sealNumber = v.optString("seal_number"),
                    decision = v.getString("decision"), reason = v.getString("reason"),
                ),
                creditedRupees = o.getDouble("credited_rupees"),
                walletBalanceRupees = o.getDouble("wallet_balance_rupees"),
            )
        }

    suspend fun resetDemo() = withContext(Dispatchers.IO) {
        execute(Request.Builder().url("$base/demo/reset").post(ByteArray(0).toRequestBody()).build())
    }

    // --- helpers ---

    private val JPEG = "image/jpeg".toMediaType()

    private fun get(path: String) = execute(Request.Builder().url(base + path).build())

    private fun execute(req: Request): String = http.newCall(req).execute().use { resp ->
        val text = resp.body?.string().orEmpty()
        if (!resp.isSuccessful) {
            val detail = runCatching { JSONObject(text).getString("detail") }.getOrNull()
            throw ApiException(detail ?: "Server error ${resp.code}")
        }
        text
    }

    /** Downscale to ~1600px so uploads are quick on venue Wi-Fi. */
    private fun jpeg(file: File): ByteArray {
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, opts)
        var sample = 1
        while (maxOf(opts.outWidth, opts.outHeight) / (sample * 2) >= 1600) sample *= 2
        val bmp = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
        return ByteArrayOutputStream().also { bmp.compress(Bitmap.CompressFormat.JPEG, 80, it) }.toByteArray()
    }

    private fun JSONObject.toOrder() = Order(
        id = getString("id"), productName = getString("product_name"),
        productDescription = getString("product_description"), amountRupees = getDouble("amount_rupees"),
        paymentMode = getString("payment_mode"), status = getString("status"),
    )
}
