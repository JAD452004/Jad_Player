package com.jad.player

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.content.IntentSender
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : AudioServiceActivity() {
    private val backgroundChannel = "com.jad.player/background"
    private val libraryChannel = "com.jad.player/library"
    private val imageRequestCode = 8421
    private val deleteRequestCode = 8422
    private val deletePermissionRequestCode = 8423
    private var pendingImageResult: MethodChannel.Result? = null
    private var pendingDeleteResult: MethodChannel.Result? = null
    private var pendingDeleteUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backgroundChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "pickBackgroundImage") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                if (pendingImageResult != null) {
                    result.error("picker_busy", "Le sélecteur est déjà ouvert.", null)
                    return@setMethodCallHandler
                }

                pendingImageResult = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "image/*"
                }
                try {
                    startActivityForResult(intent, imageRequestCode)
                } catch (error: Exception) {
                    pendingImageResult = null
                    result.error("picker_unavailable", error.message, null)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, libraryChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "deleteSong") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val songId = call.argument<Int>("songId")
                if (songId == null || songId < 0) {
                    result.error("invalid_song_id", "Identifiant audio invalide.", null)
                    return@setMethodCallHandler
                }
                deleteSong(songId, result)
            }
    }

    @Deprecated("Deprecated by Android, retained for the document picker result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == deleteRequestCode) {
            val result = pendingDeleteResult ?: return
            pendingDeleteResult = null
            result.success(resultCode == Activity.RESULT_OK)
            return
        }
        if (requestCode != imageRequestCode) return

        val result = pendingImageResult ?: return
        pendingImageResult = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return
        }

        try {
            result.success(copySelectedImage(data.data!!))
        } catch (error: Exception) {
            result.error("image_copy_failed", error.message, null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != deletePermissionRequestCode) return

        val result = pendingDeleteResult ?: return
        val uri = pendingDeleteUri
        pendingDeleteResult = null
        pendingDeleteUri = null
        if (uri == null || grantResults.firstOrNull() != PackageManager.PERMISSION_GRANTED) {
            result.success(false)
            return
        }
        try {
            result.success(deleteMediaUri(uri))
        } catch (error: Exception) {
            result.error("delete_failed", error.message, null)
        }
    }

    private fun deleteSong(songId: Int, result: MethodChannel.Result) {
        if (pendingDeleteResult != null) {
            result.error("delete_busy", "Une suppression est déjà en cours.", null)
            return
        }

        val uri = ContentUris.withAppendedId(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            songId.toLong(),
        )

        when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R -> {
                try {
                    val request = MediaStore.createDeleteRequest(contentResolver, listOf(uri))
                    requestDeleteApproval(request.intentSender, result)
                } catch (error: Exception) {
                    result.error("delete_request_failed", error.message, null)
                }
            }
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> {
                try {
                    result.success(deleteMediaUri(uri))
                } catch (error: android.app.RecoverableSecurityException) {
                    requestDeleteApproval(
                        error.userAction.actionIntent.intentSender,
                        result,
                    )
                } catch (error: Exception) {
                    result.error("delete_failed", error.message, null)
                }
            }
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) !=
                PackageManager.PERMISSION_GRANTED -> {
                pendingDeleteResult = result
                pendingDeleteUri = uri
                requestPermissions(
                    arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                    deletePermissionRequestCode,
                )
            }
            else -> {
                try {
                    result.success(deleteMediaUri(uri))
                } catch (error: Exception) {
                    result.error("delete_failed", error.message, null)
                }
            }
        }
    }

    private fun requestDeleteApproval(
        intentSender: IntentSender,
        result: MethodChannel.Result,
    ) {
        pendingDeleteResult = result
        try {
            startIntentSenderForResult(
                intentSender,
                deleteRequestCode,
                null,
                0,
                0,
                0,
            )
        } catch (error: Exception) {
            pendingDeleteResult = null
            result.error("delete_confirmation_failed", error.message, null)
        }
    }

    private fun deleteMediaUri(uri: Uri): Boolean =
        contentResolver.delete(uri, null, null) > 0

    private fun copySelectedImage(uri: Uri): String {
        val mimeType = contentResolver.getType(uri)
        val extension = MimeTypeMap.getSingleton()
            .getExtensionFromMimeType(mimeType)
            ?.lowercase()
            ?.takeIf { it in setOf("jpg", "jpeg", "png", "webp", "heic", "heif") }
            ?: "img"
        val target = File(filesDir, "jad_player_background.$extension")
        filesDir.listFiles()
            ?.filter { it.name.startsWith("jad_player_background.") && it != target }
            ?.forEach { it.delete() }

        contentResolver.openInputStream(uri).use { input ->
            requireNotNull(input) { "Impossible d’ouvrir cette image." }
            FileOutputStream(target).use { output -> input.copyTo(output) }
        }
        return target.absolutePath
    }
}
