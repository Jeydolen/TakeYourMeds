import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/supported_formats.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';

class ExportDialog extends StatefulWidget {
  const ExportDialog({
    super.key,
    required this.doShare,
    required this.changeMoodExport,
  });

  final bool doShare;
  final Function changeMoodExport;

  @override
  State<StatefulWidget> createState() => ExportDialogState();
}

class ExportDialogState extends State<ExportDialog> {
  bool addMoods = true;

  void switchAddMoods(bool? t) {
    setState(() {
      addMoods = t!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("export_summary".tr()),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "select_format".tr(
              args: [widget.doShare ? "share".tr() : "export".tr()],
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text("summary_contains_mood".tr()),
            value: addMoods,
            onChanged: (bool? value) {
              widget.changeMoodExport();
              switchAddMoods(value);
            },
          ),
        ],
      ),
      actions: [
        const CancelButton(),
        for (final SupportedFormats format in SupportedFormats.values)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(format.index),
            child: Text(format.name.toUpperCase()),
          ),
      ],
    );
  }
}
