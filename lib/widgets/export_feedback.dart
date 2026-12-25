import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/export_service.dart';

/// Shows a snackbar describing the outcome of an export/share operation.
void showExportResultSnackBar(BuildContext context, ExportResult result) {
  if (!context.mounted) {
    return;
  }

  final String? message = switch (result.outcome) {
    ExportOutcome.shared => null,
    ExportOutcome.canceled => "aborted".tr(),
    ExportOutcome.failed => "export_failed".tr(),
    ExportOutcome.saved =>
      result.shareFallback
          ? "share_unsupported_saved".tr(args: [result.path ?? ""])
          : result.path != null
          ? "file_saved".tr(args: [result.path!])
          : "export_success".tr(),
  };

  if (message == null) {
    return;
  }

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
