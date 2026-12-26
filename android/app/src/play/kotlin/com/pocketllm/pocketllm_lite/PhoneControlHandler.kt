package com.pocketllm.pocketllm_lite

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger

/**
 * Google Play does not allow an app to act in other apps for the user, so the
 * Play build has no phone control. The real one is in src/github.
 */
object PhoneControlHandler {
    @Suppress("UNUSED_PARAMETER")
    fun attach(context: Context, messenger: BinaryMessenger) = Unit
}
