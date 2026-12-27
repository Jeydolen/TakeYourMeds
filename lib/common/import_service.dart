import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'package:take_your_meds/common/mediastore.dart';

/// Outcome of a JSON file pick-and-read operation.
enum ImportOutcome { loaded, canceled, invalidFormat, failed }

/// Result returned by [ImportService].
class ImportResult {
  const ImportResult._(
    this.outcome, {
    this.data,
    this.fileName,
    this.error,
  });

  /// A JSON document was decoded successfully. [data] is the decoded JSON
  /// (a `Map<String, dynamic>` for exports produced by this app). [fileName]
  /// is `null` when the document came from the Android content picker.
  const ImportResult.loaded(dynamic data, {String? fileName})
    : this._(ImportOutcome.loaded, data: data, fileName: fileName);

  /// The user closed the picker without selecting a file.
  const ImportResult.canceled() : this._(ImportOutcome.canceled);

  /// A file was selected but its content is not valid JSON.
  const ImportResult.invalidFormat(Object error)
    : this._(ImportOutcome.invalidFormat, error: error);

  /// The picker itself failed (unsupported platform, IO error, ...).
  const ImportResult.failed(Object error)
    : this._(ImportOutcome.failed, error: error);

  final ImportOutcome outcome;

  /// Decoded JSON document when [outcome] is [ImportOutcome.loaded].
  final dynamic data;

  /// Name of the selected file, when known.
  final String? fileName;

  final Object? error;
}

/// Cross-platform helper to pick and decode a JSON data file.
///
/// - Android: goes through [MediaStore.importItem] (`ACTION_OPEN_DOCUMENT`
///   filtered on `application/json`). The native side returns the decoded
///   document (or `null` when the user canceled); invalid JSON raises a
///   `FormatException` inside the channel call and is mapped here.
/// - Other platforms: uses `file_picker`'s open dialog, reads the selected
///   bytes and decodes them as UTF-8 JSON.
class ImportService {
  /// Opens the platform file picker and decodes the selected JSON file.
  /// [dialogTitle] is localized by the caller (see `select_path`).
  static Future<ImportResult> pickAndReadJson({
    required String dialogTitle,
  }) async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final dynamic data = await MediaStore.importItem();
        if (data == null) {
          return const ImportResult.canceled();
        }
        return ImportResult.loaded(data);
      }

      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        dialogTitle: dialogTitle,
      );
      if (files.isEmpty) {
        return const ImportResult.canceled();
      }

      final PlatformFile file = files.first;
      final Uint8List bytes = await file.readAsBytes();
      final dynamic data = jsonDecode(utf8.decode(bytes));
      return ImportResult.loaded(data, fileName: file.name);
    } on FormatException catch (error) {
      return ImportResult.invalidFormat(error);
    } catch (error) {
      return ImportResult.failed(error);
    }
  }
}
