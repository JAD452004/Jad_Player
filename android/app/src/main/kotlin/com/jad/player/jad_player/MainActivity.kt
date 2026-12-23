package com.jad.player

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.webkit.MimeTypeMap
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : AudioServiceActivity() {
    private val backgroundChannel = "com.jad.player/background"
    private val imageRequestCode = 8421
    private var pendingImageResult: MethodChannel.Result? = null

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
    }

    @Deprecated("Deprecated by Android, retained for the document picker result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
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
