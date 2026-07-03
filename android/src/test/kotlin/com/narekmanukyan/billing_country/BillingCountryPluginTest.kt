package com.narekmanukyan.billing_country

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.mockito.Mockito
import kotlin.test.Test

/*
 * Unit test for the plugin's method dispatch. The `getCountryCode` path needs a
 * live Play BillingClient and Android context, so it is covered by the example
 * app's integration test rather than here.
 */
internal class BillingCountryPluginTest {
    @Test
    fun onMethodCall_unknownMethod_notImplemented() {
        val plugin = BillingCountryPlugin()

        val call = MethodCall("someUnknownMethod", null)
        val mockResult: MethodChannel.Result = Mockito.mock(MethodChannel.Result::class.java)
        plugin.onMethodCall(call, mockResult)

        Mockito.verify(mockResult).notImplemented()
    }
}
