import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

class DeleteButton extends StatelessWidget {
  const DeleteButton({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: colors.error,
        foregroundColor: colors.onError,
      ),
      onPressed: () => Navigator.of(context).pop(true),
      child: Text("delete".tr()),
    );
  }
}
