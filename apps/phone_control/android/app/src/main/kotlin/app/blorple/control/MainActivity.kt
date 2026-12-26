package app.blorple.control

import android.content.Intent
import app.blorple.shared.ApkInstallerHandler
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var installer: ApkInstallerHandler
    private lateinit var link: BlorpleLink
    private lateinit var wake: WakeHandler

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        installer = ApkInstallerHandler(this)
        link = BlorpleLink(this)
        MethodChannel(messenger, "blorple_control/updater").setMethodCallHandler(installer)
        val linkChannel = MethodChannel(messenger, "blorple_control/link")
        linkChannel.setMethodCallHandler(link)
        BlorpleHold.onLost = { linkChannel.invokeMethod("lost", null) }
        wake = WakeHandler(this)
        MethodChannel(messenger, "blorple_control/wake").setMethodCallHandler(wake)
        PhoneControlHandler.attach(this, messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        BlorpleHold.onLost = null
        wake.close()
        PhoneControlHandler.detach(flutterEngine.dartExecutor.binaryMessenger)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onStart() {
        super.onStart()
        BlorpleHold.keep(this, "screen")
        // Android allows it now if it did not in the background.
        if (!WakeService.isListening) WakeService.sync(this)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (wake.onPermissions(requestCode)) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onStop() {
        BlorpleHold.release(this, "screen")
        super.onStop()
    }

    @Deprecated("The installer and Blorple answer this way.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (link.onActivityResult(requestCode, resultCode, data)) return
        if (installer.onActivityResult(requestCode, resultCode, data)) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }
}
