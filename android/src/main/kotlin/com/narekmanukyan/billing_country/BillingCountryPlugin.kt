package com.narekmanukyan.billing_country

import android.content.Context
import android.telephony.TelephonyManager
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.GetBillingConfigParams
import com.android.billingclient.api.PendingPurchasesParams
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Reports the Google Play billing country via
 * [BillingClient.getBillingConfigAsync], falling back to the SIM / device
 * locale country when Play billing is unavailable.
 *
 * The returned code is ISO 3166-1 alpha-2 (e.g. "US", "IN", "RU"); the Dart
 * layer treats it as already normalized.
 */
class BillingCountryPlugin :
    FlutterPlugin,
    MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "billing_country")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: Result,
    ) {
        when (call.method) {
            "getCountryCode" -> getCountryCode(result)
            else -> result.notImplemented()
        }
    }

    private fun getCountryCode(result: Result) {
        val replied = AtomicBoolean(false)

        val client =
            BillingClient
                .newBuilder(context)
                .enablePendingPurchases(
                    PendingPurchasesParams.newBuilder().enableOneTimeProducts().build(),
                )
                // Required by the builder; we never launch a purchase here.
                .setListener { _, _ -> }
                .build()

        // Sends the result at most once and always tears down the connection.
        fun finish(code: String?) {
            val first = replied.compareAndSet(false, true)
            try {
                client.endConnection()
            } catch (_: Exception) {
                // Ignore: nothing actionable if teardown fails.
            }
            if (first) {
                result.success(code)
            }
        }

        try {
            client.startConnection(
                object : BillingClientStateListener {
                    override fun onBillingSetupFinished(billingResult: BillingResult) {
                        if (billingResult.responseCode == BillingClient.BillingResponseCode.OK) {
                            val params = GetBillingConfigParams.newBuilder().build()
                            client.getBillingConfigAsync(params) { configResult, config ->
                                val code =
                                    if (configResult.responseCode == BillingClient.BillingResponseCode.OK) {
                                        config?.countryCode
                                    } else {
                                        null
                                    }
                                finish(code?.takeIf { it.isNotBlank() } ?: fallbackCountry())
                            }
                        } else {
                            finish(fallbackCountry())
                        }
                    }

                    override fun onBillingServiceDisconnected() {
                        // Connection dropped before we resolved a config: use fallback.
                        finish(fallbackCountry())
                    }
                },
            )
        } catch (e: Exception) {
            finish(fallbackCountry())
        }
    }

    /** SIM country, then network country, then device locale. Alpha-2 uppercase. */
    private fun fallbackCountry(): String? {
        val tm = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        tm?.simCountryIso?.takeIf { it.isNotBlank() }?.let { return it.uppercase(Locale.ROOT) }
        tm?.networkCountryIso?.takeIf { it.isNotBlank() }?.let { return it.uppercase(Locale.ROOT) }
        val locale = context.resources.configuration.locales.get(0)
        return locale?.country?.takeIf { it.isNotBlank() }?.uppercase(Locale.ROOT)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
