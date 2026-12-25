package com.jeydolen.take_your_meds

import android.content.Intent
import android.webkit.MimeTypeMap
import java.io.File

import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
  private val CHANNEL = "com.jeydolen.take_your_meds"
  private val WRITE_REQUEST_CODE = 1
  private val READ_REQUEST_CODE = 2
  private var temp_path = ""
  private var pendingWriteResult: MethodChannel.Result? = null
  private var pendingReadResult: MethodChannel.Result? = null

  override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
      call, result ->
      when (call.method) {
        "addItem" -> {
          if (pendingWriteResult != null) {
            result.error("BUSY", "A file picker is already open", null)
            return@setMethodCallHandler
          }
          val path = call.argument<String>("path")
          val name = call.argument<String>("name")
          if (path == null || name == null) {
            result.error("INVALID_ARGUMENT", "Missing path or name", null)
            return@setMethodCallHandler
          }
          // ACTION_CREATE_DOCUMENT uses the Storage Access Framework and does
          // not require any storage permission.
          pendingWriteResult = result
          addItem(path, name)
        }

        "importItem" -> {
          if (pendingReadResult != null) {
            result.error("BUSY", "A file picker is already open", null)
            return@setMethodCallHandler
          }
          pendingReadResult = result
          importItem()
        }

        else -> result.notImplemented()
      }
    }
  }

  private fun addItem(path: String, fileName: String) {
    temp_path = path

    val extension = MimeTypeMap.getFileExtensionFromUrl(path)
    var mimeType = MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)

    // Fallback
    if (mimeType == null) {
      mimeType = "*/*"
    }

    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
    intent.setType(mimeType)
    intent.putExtra(Intent.EXTRA_TITLE, fileName)
    startActivityForResult(intent, WRITE_REQUEST_CODE)
  }

  private fun importItem() {
    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
    intent.setType("application/json")
    startActivityForResult(intent, READ_REQUEST_CODE)
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)

    if (requestCode == WRITE_REQUEST_CODE) {
      val result = pendingWriteResult
      pendingWriteResult = null
      if (resultCode != RESULT_OK || data == null) {
        result?.success(false)
        return
      }
      val uri = data.data
      if (uri == null || temp_path.isEmpty()) {
        result?.success(false)
        return
      }
      try {
        val output = getContentResolver().openOutputStream(uri)
        if (output == null) {
          result?.success(false)
          return
        }
        output.use { os ->
          File(temp_path).inputStream().use { input -> input.copyTo(os) }
        }
        result?.success(true)
      } catch (e: Exception) {
        result?.error("WRITE_FAILED", e.message, null)
      }
      return
    }

    if (requestCode == READ_REQUEST_CODE) {
      val result = pendingReadResult
      pendingReadResult = null
      if (resultCode != RESULT_OK || data == null) {
        result?.success(null)
        return
      }
      val uri = data.data
      if (uri == null) {
        result?.success(null)
        return
      }
      try {
        val input = getContentResolver().openInputStream(uri)
        if (input == null) {
          result?.success(null)
          return
        }
        val byteArr = input.use { it.readBytes() }
        result?.success(String(byteArr))
      } catch (e: Exception) {
        result?.error("READ_FAILED", e.message, null)
      }
    }
  }
}
