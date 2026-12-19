import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

class CancelButton extends StatelessWidget {
  const CancelButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      child: const Text("cancel").tr(),
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}
