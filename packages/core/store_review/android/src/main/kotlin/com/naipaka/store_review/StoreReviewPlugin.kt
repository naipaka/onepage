package com.naipaka.store_review

import android.app.Activity
import com.google.android.play.core.review.ReviewException
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext

/** Starts the review flow of Google Play. */
class StoreReviewPlugin :
    FlutterPlugin,
    ActivityAware,
    StoreReviewHostApi {
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        StoreReviewHostApiRegistrar().register(this, binding)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        StoreReviewHostApiRegistrar().unregister(this, binding)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override suspend fun requestReview(): Boolean = withContext(Dispatchers.Main.immediate) {
        val activity = activity ?: return@withContext false
        val manager = ReviewManagerFactory.create(activity)
        val info = try {
            manager.requestReviewFlow().await()
        } catch (e: ReviewException) {
            return@withContext false
        }
        manager.launchReviewFlow(activity, info).await()
        true
    }
}
