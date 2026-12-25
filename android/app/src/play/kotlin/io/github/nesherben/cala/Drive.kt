package io.github.nesherben.cala

import android.app.Activity
import android.content.Intent
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.AuthorizationResult
import com.google.android.gms.auth.api.identity.ClearTokenRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Scope
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * El permiso de Google para la carpeta oculta de Cala en Drive. No se pide ni se lee el
 * nombre ni el correo de la cuenta; los archivos los lleva `drive_backup.dart`.
 */
object Drive {
    private const val ASK = 4102
    private const val FOLDER = "https://www.googleapis.com/auth/drive.appdata"

    private var asking: MethodChannel.Result? = null

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "cala/drive").setMethodCallHandler { call, result ->
            when (call.method) {
                "token" -> token(
                    activity,
                    call.argument<Boolean>("ask") == true,
                    call.argument<Boolean>("choose") == true,
                    result,
                )
                "forget" -> Identity.getAuthorizationClient(activity)
                    .clearToken(
                        ClearTokenRequest.builder().setToken(call.arguments as String).build(),
                    )
                    // Si no se puede, el siguiente intento dirá qué pasa.
                    .addOnCompleteListener { result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    /** Contesta `null` si habría que preguntar y no se debe. */
    private fun token(
        activity: Activity,
        ask: Boolean,
        choose: Boolean,
        result: MethodChannel.Result,
    ) {
        val request = AuthorizationRequest.builder().setRequestedScopes(listOf(Scope(FOLDER)))
        if (choose) request.setPrompt(AuthorizationRequest.Prompt.SELECT_ACCOUNT)
        Identity.getAuthorizationClient(activity).authorize(request.build())
            .addOnSuccessListener { found ->
                val window = found.pendingIntent
                if (!found.hasResolution() || window == null) {
                    answer(found, result)
                } else if (!ask) {
                    result.success(null)
                } else {
                    asking?.error("cancelled", null, null)
                    asking = result
                    try {
                        activity.startIntentSenderForResult(
                            window.intentSender, ASK, null, 0, 0, 0,
                        )
                    } catch (e: Exception) {
                        asking = null
                        result.error("failed", e.message, null)
                    }
                }
            }
            .addOnFailureListener { fail(it, result) }
    }

    fun onResult(activity: Activity, code: Int, data: Intent?) {
        if (code != ASK) return
        val result = asking ?: return
        asking = null
        try {
            answer(
                Identity.getAuthorizationClient(activity).getAuthorizationResultFromIntent(data),
                result,
            )
        } catch (e: Exception) {
            fail(e, result)
        }
    }

    /** La pantalla se va: quien esperaba no se queda colgado. */
    fun release() {
        asking = null
    }

    private fun answer(found: AuthorizationResult, result: MethodChannel.Result) {
        val token = found.accessToken
        // En la ventana de Google se puede seguir sin marcar el permiso.
        if (token == null || FOLDER !in found.grantedScopes) {
            result.error("denied", null, null)
        } else {
            result.success(token)
        }
    }

    private fun fail(e: Exception, result: MethodChannel.Result) {
        val code = when ((e as? ApiException)?.statusCode) {
            CommonStatusCodes.CANCELED -> "cancelled"
            CommonStatusCodes.NETWORK_ERROR, CommonStatusCodes.TIMEOUT -> "offline"
            else -> "failed"
        }
        result.error(code, e.message, null)
    }
}
