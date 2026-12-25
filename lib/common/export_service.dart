import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:take_your_meds/common/mediastore.dart';

/// Outcome of an export or share operation.
enum ExportOutcome { shared, saved, canceled, failed }

/// Result returned by [ExportService].
class ExportResult {
  const ExportResult._(
    this.outcome, {
    this.path,
    this.usedFallback = false,
    this.shareFallback = false,
    this.error,
  });

  /// The file was handed to the platform share sheet.
  const ExportResult.shared({String? path})
    : this._(ExportOutcome.shared, path: path);

  /// The file was saved (through the native dialog, Android MediaStore or the
  /// documents-directory fallback).
  const ExportResult.saved({
    String? path,
    bool usedFallback = false,
    bool shareFallback = false,
  }) : this._(
         ExportOutcome.saved,
         path: path,
         usedFallback: usedFallback,
         shareFallback: shareFallback,
       );

  /// The user closed the save dialog without saving anything.
  const ExportResult.canceled() : this._(ExportOutcome.canceled);

  const ExportResult.failed(Object error)
    : this._(ExportOutcome.failed, error: error);

  final ExportOutcome outcome;

  /// Saved file path/URI when known (desktop save dialog or fallback).
  final String? path;

  /// True when the native save dialog failed and the file was written to the
  /// application documents directory instead.
  final bool usedFallback;

  /// True when sharing was not supported on this platform and the save flow
  /// was used instead.
  final bool shareFallback;

  final Object? error;
}

/// Cross-platform export and share helper.
///
/// - Android: exports go through [MediaStore] (`ACTION_CREATE_DOCUMENT`), shares
///   through `share_plus`.
/// - Windows/Linux (and other desktop platforms): exports use the native save
///   dialog from `file_picker`, shares use `share_plus` except on Linux where
///   sharing files is not supported (falls back to the save dialog).
class ExportService {
  static final RegExp _invalidFileNameChars = RegExp(r'[<>:"/\\|?*\x00-\x1F]');
  static final RegExp _whitespace = RegExp(r'\s+');
  static final RegExp _trailingDotsOrUnderscores = RegExp(r'[._]+$');

  static const Set<String> _windowsReservedNames = {
    'CON', 'PRN', 'AUX', 'NUL', //
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9', //
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9', //
  };

  /// Makes [name] safe to use as a file name on Windows, Linux and Android.
  static String sanitizeFileName(String name) {
    var result = name
        .replaceAll(_invalidFileNameChars, '-')
        .replaceAll(_whitespace, '_')
        .replaceAll(_trailingDotsOrUnderscores, '');
    if (result.isEmpty) {
      result = 'export';
    }
    final base = result.split('.').first.toUpperCase();
    if (_windowsReservedNames.contains(base)) {
      result = '_$result';
    }
    return result;
  }

  /// Sanitized timestamp derived from [time], valid on every platform.
  static String timestampForFileName(DateTime time) =>
      sanitizeFileName(time.toString());

  /// File name for a summary export, e.g. `2026-12-25_13-04-05.123456_summary.json`.
  static String summaryFileName(String format, {DateTime? time}) {
    final timestamp = timestampForFileName(time ?? DateTime.now());
    return sanitizeFileName('${timestamp}_summary.$format');
  }

  /// Whether [shareBytes] will open the save dialog instead of the share sheet
  /// because the platform cannot share files.
  static bool get shareFallsBackToSave =>
      defaultTargetPlatform == TargetPlatform.linux;

  /// Exports [bytes] to a file.
  static Future<ExportResult> exportBytes({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
    List<String>? allowedExtensions,
  }) async {
    final safeName = sanitizeFileName(fileName);
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _exportWithMediaStore(safeName, bytes);
    }
    return _exportWithSaveDialog(
      fileName: safeName,
      bytes: bytes,
      mimeType: mimeType,
      dialogTitle: dialogTitle,
      allowedExtensions: allowedExtensions,
    );
  }

  /// Shares [bytes] as a file, or saves it when sharing files is unsupported.
  static Future<ExportResult> shareBytes({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String subject,
    required String dialogTitle,
    List<String>? allowedExtensions,
  }) async {
    final safeName = sanitizeFileName(fileName);
    if (shareFallsBackToSave) {
      return _asShareFallback(
        await _exportWithSaveDialog(
          fileName: safeName,
          bytes: bytes,
          mimeType: mimeType,
          dialogTitle: dialogTitle,
          allowedExtensions: allowedExtensions,
        ),
      );
    }

    try {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, safeName));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: mimeType)],
          subject: subject,
        ),
      );
      return ExportResult.shared(path: file.path);
    } on UnimplementedError {
      // e.g. Windows older than 10 version 1803: file sharing is unavailable.
      return _asShareFallback(
        await _exportWithSaveDialog(
          fileName: safeName,
          bytes: bytes,
          mimeType: mimeType,
          dialogTitle: dialogTitle,
          allowedExtensions: allowedExtensions,
        ),
      );
    } on UnsupportedError {
      return _asShareFallback(
        await _exportWithSaveDialog(
          fileName: safeName,
          bytes: bytes,
          mimeType: mimeType,
          dialogTitle: dialogTitle,
          allowedExtensions: allowedExtensions,
        ),
      );
    } catch (e) {
      return ExportResult.failed(e);
    }
  }

  static ExportResult _asShareFallback(ExportResult result) {
    if (result.outcome != ExportOutcome.saved) {
      return result;
    }
    return ExportResult.saved(
      path: result.path,
      usedFallback: result.usedFallback,
      shareFallback: true,
    );
  }

  static Future<ExportResult> _exportWithMediaStore(
    String fileName,
    Uint8List bytes,
  ) async {
    File? tempFile;
    try {
      final dir = await getTemporaryDirectory();
      tempFile = File(p.join(dir.path, fileName));
      await tempFile.writeAsBytes(bytes, flush: true);
      final saved = await MediaStore.addItem(file: tempFile, name: fileName);
      if (!saved) {
        return const ExportResult.canceled();
      }
      return const ExportResult.saved();
    } catch (e) {
      return ExportResult.failed(e);
    } finally {
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {
        // Best-effort cleanup only.
      }
    }
  }

  static Future<ExportResult> _exportWithSaveDialog({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
    List<String>? allowedExtensions,
  }) async {
    String? initialDirectory;
    try {
      initialDirectory = (await getDownloadsDirectory())?.path;
    } catch (_) {
      initialDirectory = null;
    }

    try {
      final Uri? outputFile = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
        dialogTitle: dialogTitle,
        initialDirectory: initialDirectory,
        windowsOptions: WindowsOptions(
          saveExtensions: allowedExtensions,
          enforceSaveExtension: false,
        ),
        linuxOptions: LinuxOptions(saveExtensions: allowedExtensions),
      );
      if (outputFile == null) {
        return const ExportResult.canceled();
      }
      return ExportResult.saved(path: _uriToPath(outputFile));
    } catch (e) {
      // The native dialog could not be opened (for example no XDG desktop
      // portal is available on Linux): fall back to the documents directory.
      return _saveToDocumentsFallback(fileName, bytes, e);
    }
  }

  static Future<ExportResult> _saveToDocumentsFallback(
    String fileName,
    Uint8List bytes,
    Object cause,
  ) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final path = p.join(dir.path, fileName);
      await File(path).writeAsBytes(bytes, flush: true);
      return ExportResult.saved(path: path, usedFallback: true);
    } catch (_) {
      return ExportResult.failed(cause);
    }
  }

  static String _uriToPath(Uri uri) {
    if (uri.scheme == 'file') {
      return uri.toFilePath();
    }
    return uri.toString();
  }
}
