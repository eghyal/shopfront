package id.pavingjoss.shop

import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var google: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        google = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "id.pavingjoss.shop/google"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "signIn") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val clientId = call.argument<String>("clientId")
                val nonce = call.argument<String>("nonce")
                if (clientId.isNullOrBlank() || nonce.isNullOrBlank()) {
                    result.error("GOOGLE_NOT_CONFIGURED", null, null)
                    return@setMethodCallHandler
                }
                signIn(clientId, nonce, result)
            }
        }
    }

    private fun signIn(clientId: String, nonce: String, result: MethodChannel.Result) {
        val option = GetSignInWithGoogleOption.Builder(clientId).setNonce(nonce).build()
        val request = GetCredentialRequest.Builder().addCredentialOption(option).build()
        CredentialManager.create(this).getCredentialAsync(
            this, request, null, { task -> runOnUiThread(task) },
            object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                override fun onResult(response: GetCredentialResponse) {
                    val credential = response.credential
                    if (credential !is CustomCredential ||
                        credential.type != GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
                    ) {
                        result.error("GOOGLE_CREDENTIAL_UNAVAILABLE", null, null)
                        return
                    }
                    try {
                        result.success(GoogleIdTokenCredential.createFrom(credential.data).idToken)
                    } catch (_: GoogleIdTokenParsingException) {
                        result.error("GOOGLE_CREDENTIAL_UNAVAILABLE", null, null)
                    }
                }

                override fun onError(error: GetCredentialException) {
                    if (error is GetCredentialCancellationException) result.success(null)
                    else result.error("GOOGLE_CREDENTIAL_UNAVAILABLE", null, null)
                }
            }
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        google?.setMethodCallHandler(null)
        google = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
