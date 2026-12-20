package com.samyukt.lifefvault

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.pm.PackageInfoCompat
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodChannel

/**
 * Official Google Play In-App Updates, In-App Review, Package metadata,
 * native Sharesheet, and Play Store listing handoffs.
 */
class PlayEcosystemManager(
    private val activity: FlutterFragmentActivity,
    private val channel: MethodChannel,
) {
    private val appUpdateManager: AppUpdateManager = AppUpdateManagerFactory.create(activity)
    private var isUpdateFlowActive = false
    private var currentUpdateType: Int? = null

    private val updateLauncher: ActivityResultLauncher<IntentSenderRequest> =
        activity.registerForActivityResult(
            ActivityResultContracts.StartIntentSenderForResult(),
        ) { result ->
            isUpdateFlowActive = false
            if (result.resultCode != Activity.RESULT_OK) {
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf("state" to "cancelled", "type" to currentUpdateType),
                )
            }
        }

    private val installStateListener = InstallStateUpdatedListener { state ->
        when (state.installStatus()) {
            InstallStatus.DOWNLOADING -> {
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf(
                        "state" to "downloading",
                        "bytesDownloaded" to state.bytesDownloaded(),
                        "totalBytesToDownload" to state.totalBytesToDownload(),
                    ),
                )
            }
            InstallStatus.DOWNLOADED -> {
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf("state" to "downloaded"),
                )
            }
            InstallStatus.INSTALLED -> {
                unregisterListenerSafe()
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf("state" to "installed"),
                )
            }
            InstallStatus.FAILED -> {
                unregisterListenerSafe()
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf("state" to "failed"),
                )
            }
            else -> Unit
        }
    }

    fun onResume() {
        // Resume or complete any in-progress Play update when returning to foreground.
        appUpdateManager.appUpdateInfo.addOnSuccessListener { info ->
            if (info.installStatus() == InstallStatus.DOWNLOADED) {
                channel.invokeMethod(
                    "onUpdateStateChanged",
                    mapOf("state" to "downloaded"),
                )
            } else if (
                info.updateAvailability() ==
                UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS &&
                info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE) &&
                !isUpdateFlowActive
            ) {
                launchUpdateFlow(info, AppUpdateType.IMMEDIATE)
            }
        }
    }

    fun onDestroy() {
        unregisterListenerSafe()
    }

    private fun unregisterListenerSafe() {
        try {
            appUpdateManager.unregisterListener(installStateListener)
        } catch (_: Exception) {
        }
    }

    fun handleMethodCall(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPackageMetadata" -> result.success(getPackageMetadata())
            "checkAndStartUpdate" -> checkAndStartUpdate(result)
            "completeFlexibleUpdate" -> {
                appUpdateManager.completeUpdate()
                result.success(true)
            }
            "requestInAppReview" -> requestInAppReview(result)
            "shareApp" -> {
                val text = call.argument<String>("text") ?: ""
                val subject = call.argument<String>("subject") ?: "LifeVault"
                shareText(text, subject, result)
            }
            "openPlayStoreListing" -> {
                val pkg = call.argument<String>("packageName") ?: activity.packageName
                openPlayStoreListing(pkg, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun getPackageMetadata(): Map<String, Any> {
        val pm = activity.packageManager
        val pkgName = activity.packageName
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(pkgName, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(pkgName, 0)
            }
            val appName = pm.getApplicationLabel(activity.applicationInfo).toString()
            val versionName = info.versionName ?: "1.0.0"
            val buildNumber = PackageInfoCompat.getLongVersionCode(info)
            mapOf(
                "appName" to appName,
                "packageName" to pkgName,
                "versionName" to versionName,
                "buildNumber" to buildNumber,
            )
        } catch (_: Exception) {
            mapOf(
                "appName" to "LifeVault",
                "packageName" to pkgName,
                "versionName" to "1.0.0",
                "buildNumber" to 1L,
            )
        }
    }

    private fun checkAndStartUpdate(result: MethodChannel.Result) {
        if (isUpdateFlowActive) {
            result.success(mapOf("status" to "already_active"))
            return
        }
        try {
            appUpdateManager.appUpdateInfo
                .addOnSuccessListener { info ->
                    if (info.installStatus() == InstallStatus.DOWNLOADED) {
                        channel.invokeMethod(
                            "onUpdateStateChanged",
                            mapOf("state" to "downloaded"),
                        )
                        result.success(mapOf("status" to "downloaded"))
                        return@addOnSuccessListener
                    }

                    if (info.updateAvailability() != UpdateAvailability.UPDATE_AVAILABLE) {
                        result.success(mapOf("status" to "no_update"))
                        return@addOnSuccessListener
                    }

                    // Priority >= 4 triggers Immediate flow if allowed; otherwise Flexible.
                    val type = if (
                        info.updatePriority() >= 4 &&
                        info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)
                    ) {
                        AppUpdateType.IMMEDIATE
                    } else if (info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)) {
                        AppUpdateType.FLEXIBLE
                    } else if (info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)) {
                        AppUpdateType.IMMEDIATE
                    } else {
                        result.success(mapOf("status" to "not_allowed"))
                        return@addOnSuccessListener
                    }

                    if (type == AppUpdateType.FLEXIBLE) {
                        unregisterListenerSafe()
                        appUpdateManager.registerListener(installStateListener)
                    }
                    val started = launchUpdateFlow(info, type)
                    result.success(
                        mapOf("status" to if (started) "started" else "failed"),
                    )
                }
                .addOnFailureListener {
                    // Gracefully ignore when Play Store is unavailable (e.g., offline or sideloaded).
                    result.success(mapOf("status" to "unavailable"))
                }
        } catch (_: Exception) {
            result.success(mapOf("status" to "unavailable"))
        }
    }

    private fun launchUpdateFlow(
        info: com.google.android.play.core.appupdate.AppUpdateInfo,
        updateType: Int,
    ): Boolean {
        return try {
            isUpdateFlowActive = true
            currentUpdateType = updateType
            appUpdateManager.startUpdateFlowForResult(
                info,
                updateLauncher,
                AppUpdateOptions.newBuilder(updateType).build(),
            )
        } catch (_: Exception) {
            isUpdateFlowActive = false
            false
        }
    }

    private fun requestInAppReview(result: MethodChannel.Result) {
        try {
            val reviewManager = ReviewManagerFactory.create(activity)
            reviewManager.requestReviewFlow()
                .addOnCompleteListener { task ->
                    if (task.isSuccessful) {
                        val reviewInfo = task.result
                        reviewManager.launchReviewFlow(activity, reviewInfo)
                            .addOnCompleteListener {
                                result.success(true)
                            }
                    } else {
                        result.success(false)
                    }
                }
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun shareText(text: String, subject: String, result: MethodChannel.Result) {
        try {
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, subject)
                putExtra(Intent.EXTRA_TEXT, text)
            }
            val chooser = Intent.createChooser(sendIntent, null)
            activity.startActivity(chooser)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun openPlayStoreListing(packageName: String, result: MethodChannel.Result) {
        try {
            val marketIntent = Intent(
                Intent.ACTION_VIEW,
                Uri.parse("market://details?id=$packageName"),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(marketIntent)
            result.success(true)
        } catch (_: Exception) {
            try {
                val webIntent = Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/apps/details?id=$packageName"),
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                activity.startActivity(webIntent)
                result.success(true)
            } catch (_: Exception) {
                result.success(false)
            }
        }
    }
}
