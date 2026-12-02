package com.naipaka.device_photos

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import java.io.File
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext

/** Gives Dart access to the photos the user allows. */
class DevicePhotosPlugin :
    FlutterPlugin,
    ActivityAware,
    DevicePhotosHostApi,
    PluginRegistry.ActivityResultListener {
    private lateinit var context: Context
    private var binding: ActivityPluginBinding? = null
    private var pendingRequest: PhotosRequest? = null

    private class PhotosRequest(
        val photos: Map<String, Uri>,
        val continuation: CancellableContinuation<Map<String, String>?>,
    )

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        DevicePhotosHostApiRegistrar().register(this, binding)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        DevicePhotosHostApiRegistrar().unregister(this, binding)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        binding?.removeActivityResultListener(this)
        binding = null
    }

    override fun sdkInt(): Long = Build.VERSION.SDK_INT.toLong()

    override fun shouldShowRationale(): Boolean =
        binding?.activity?.shouldShowRequestPermissionRationale(
            Manifest.permission.READ_EXTERNAL_STORAGE,
        ) ?: false

    @RequiresApi(Build.VERSION_CODES.R)
    override suspend fun availablePhotos(ids: List<String>): List<String> =
        withContext(Dispatchers.IO) { availablePhotoUris(ids).keys.toList() }

    @RequiresApi(Build.VERSION_CODES.R)
    override suspend fun requestPhotos(ids: List<String>): Map<String, String>? {
        val photos = withContext(Dispatchers.IO) { availablePhotoUris(ids) }
        if (photos.isEmpty()) {
            return emptyMap()
        }
        return withContext(Dispatchers.Main.immediate) {
            val activity = binding?.activity
                ?: throw FlutterError(ERROR_CODE, "No activity is attached.")
            if (pendingRequest != null) {
                throw FlutterError(ERROR_CODE, "A request for photos is already shown.")
            }
            val request = MediaStore.createWriteRequest(context.contentResolver, photos.values)
            suspendCancellableCoroutine { continuation ->
                pendingRequest = PhotosRequest(photos, continuation)
                try {
                    activity.startIntentSenderForResult(
                        request.intentSender,
                        REQUEST_PHOTOS_REQUEST,
                        null,
                        0,
                        0,
                        0,
                    )
                } catch (e: IntentSender.SendIntentException) {
                    pendingRequest = null
                    continuation.resumeWithException(e)
                }
            }
        }
    }

    override suspend fun copyDocument(document: String): String = withContext(Dispatchers.IO) {
        val copy = File.createTempFile("device_photo", null, context.cacheDir)
        context.contentResolver.openInputStream(Uri.parse(document))!!.use { input ->
            copy.outputStream().use { output -> input.copyTo(output) }
        }
        copy.path
    }

    // A write request fails for the whole list if one photo is missing, so
    // each photo is checked with a request of its own, which is never shown.
    @RequiresApi(Build.VERSION_CODES.R)
    private fun availablePhotoUris(ids: List<String>): Map<String, Uri> = ids
        .associateWith { id ->
            ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id.toLong())
        }
        .filterValues { uri ->
            try {
                MediaStore.createWriteRequest(context.contentResolver, listOf(uri))
                true
            } catch (e: IllegalArgumentException) {
                false
            }
        }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PHOTOS_REQUEST) {
            return false
        }
        val request = pendingRequest ?: return true
        pendingRequest = null
        val photos = if (resultCode == Activity.RESULT_OK) {
            request.photos.mapValues { (_, uri) -> uri.toString() }
        } else {
            null
        }
        request.continuation.resume(photos)
        return true
    }

    private companion object {
        const val ERROR_CODE = "device_photos"
        const val REQUEST_PHOTOS_REQUEST = 0x5053
    }
}
