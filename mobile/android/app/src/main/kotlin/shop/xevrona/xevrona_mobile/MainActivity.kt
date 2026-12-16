package shop.xevrona.xevrona_mobile

import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "shop.xevrona.app_update/install"
    private val preferences by lazy { getSharedPreferences("xevrona_app_update", Context.MODE_PRIVATE) }
    private val downloadManager by lazy { getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager }

    private val downloadReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != DownloadManager.ACTION_DOWNLOAD_COMPLETE) return
            val completedId = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L)
            val pendingId = preferences.getLong("pending_download_id", -1L)
            if (completedId == pendingId) handleCompletedDownload(completedId)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(downloadReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(downloadReceiver, filter)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "downloadAndInstall") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val url = call.argument<String>("url")
                val uri = url?.let { Uri.parse(it) }
                val segments = uri?.pathSegments.orEmpty()
                val isOfficialReleaseAsset =
                    uri?.scheme == "https" &&
                    uri.host == "github.com" &&
                    uri.userInfo == null &&
                    uri.port == -1 &&
                    uri.query == null &&
                    uri.fragment == null &&
                    segments.size == 6 &&
                    segments[0] == "Rashed24170937" &&
                    segments[1] == "XEVRONA" &&
                    segments[2] == "releases" &&
                    segments[3] == "download" &&
                    segments[4].matches(Regex("mobile-v\\d+\\.\\d+\\.\\d+")) &&
                    segments[5] == "xevrona-android.apk"

                if (!isOfficialReleaseAsset || uri == null) {
                    result.error("INVALID_URL", "Only the official XEVRONA Android release APK is allowed.", null)
                    return@setMethodCallHandler
                }
                try {
                    val request = DownloadManager.Request(uri)
                        .setTitle("XEVRONA update")
                        .setDescription("Downloading the latest XEVRONA Android update")
                        .setMimeType("application/vnd.android.package-archive")
                        .setAllowedOverMetered(true)
                        .setAllowedOverRoaming(false)
                        .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                        .setDestinationInExternalFilesDir(
                            this,
                            Environment.DIRECTORY_DOWNLOADS,
                            "xevrona-update.apk"
                        )
                    val id = downloadManager.enqueue(request)
                    preferences.edit()
                        .putLong("pending_download_id", id)
                        .putBoolean("install_permission_prompted", false)
                        .apply()
                    result.success(id)
                } catch (error: Exception) {
                    result.error("DOWNLOAD_FAILED", error.message, null)
                }
            }
    }

    private fun handleCompletedDownload(downloadId: Long) {
        val query = DownloadManager.Query().setFilterById(downloadId)
        downloadManager.query(query).use { cursor ->
            if (!cursor.moveToFirst()) return
            val statusColumn = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS)
            val status = if (statusColumn >= 0) cursor.getInt(statusColumn) else -1
            when (status) {
                DownloadManager.STATUS_SUCCESSFUL -> openInstaller(downloadId)
                DownloadManager.STATUS_FAILED -> {
                    preferences.edit()
                        .remove("pending_download_id")
                        .putBoolean("install_permission_prompted", false)
                        .apply()
                }
                // A resumed app may find the download still pending, running, or
                // paused. Keep its ID so ACTION_DOWNLOAD_COMPLETE can handle it.
                else -> Unit
            }
        }
    }

    private fun openInstaller(downloadId: Long) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
            if (!preferences.getBoolean("install_permission_prompted", false)) {
                preferences.edit().putBoolean("install_permission_prompted", true).apply()
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(settingsIntent)
            }
            return
        }

        val apkUri = downloadManager.getUriForDownloadedFile(downloadId)
        if (apkUri == null) return
        val installIntent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(apkUri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        try {
            startActivity(installIntent)
            preferences.edit()
                .remove("pending_download_id")
                .putBoolean("install_permission_prompted", false)
                .apply()
        } catch (_: Exception) {
            // Keep the completed download ID so the user can retry after returning to the app.
        }
    }

    override fun onResume() {
        super.onResume()
        val pendingId = preferences.getLong("pending_download_id", -1L)
        if (pendingId >= 0L) handleCompletedDownload(pendingId)
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(downloadReceiver)
        } catch (_: IllegalArgumentException) {
            // Receiver was not registered.
        }
        super.onDestroy()
    }
}
