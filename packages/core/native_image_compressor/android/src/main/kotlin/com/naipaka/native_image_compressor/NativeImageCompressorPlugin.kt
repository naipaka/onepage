package com.naipaka.native_image_compressor

import android.graphics.Bitmap
import io.flutter.embedding.engine.plugins.FlutterPlugin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

class NativeImageCompressorPlugin :
    FlutterPlugin,
    NativeImageCompressorHostApi {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeImageCompressorHostApiRegistrar().register(this, binding)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeImageCompressorHostApiRegistrar().unregister(this, binding)
    }

    override suspend fun size(path: String): ImageSize = runInBackground {
        val size = ImageCompressor.size(path)
        ImageSize(size.width.toLong(), size.height.toLong())
    }

    override suspend fun compress(
        path: String,
        width: Long,
        height: Long,
        format: ImageFormat,
        quality: Long,
    ): ByteArray = runInBackground {
        ImageCompressor.compress(
            path = path,
            width = width.toInt(),
            height = height.toInt(),
            format = when (format) {
                ImageFormat.JPEG -> Bitmap.CompressFormat.JPEG
                ImageFormat.PNG -> Bitmap.CompressFormat.PNG
            },
            quality = quality.toInt(),
        )
    }

    private suspend fun <T> runInBackground(task: () -> T): T = withContext(Dispatchers.IO) {
        try {
            task()
        } catch (e: Exception) {
            throw FlutterError(ERROR_CODE, e.message ?: e.toString())
        } catch (e: OutOfMemoryError) {
            throw FlutterError(ERROR_CODE, e.message ?: e.toString())
        }
    }

    private companion object {
        const val ERROR_CODE = "native_image_compressor"
    }
}
