import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
// Only [ColorPicker] is used here; hiding the rest of the library keeps its
// String extensions (e.g. `capitalize`) from clashing with the project's.
import 'package:flex_color_picker/flex_color_picker.dart' show ColorPicker;

import 'package:take_your_meds/widgets/cancel_button.dart';

/// A button previewing the current colour that opens a colour-picker dialog
/// when pressed.
///
/// The dialog is owned by this widget, so it can be dropped into any page:
/// [onColorChanged] is called with every colour picked inside the dialog,
/// and the owner stores it (typically through setState) and feeds it back
/// through [color] to update the preview. A `null` [color] means "use the
/// theme surface": it is shown as the default and used as the picker's
/// starting point.
class ColorPickerButton extends StatefulWidget {
  const ColorPickerButton({
    super.key,
    required this.color,
    required this.onColorChanged,
  });

  /// Colour currently in effect; `null` when the user has not picked one.
  final Color? color;

  /// Called with each colour picked in the dialog, as soon as it is picked.
  final void Function(Color color) onColorChanged;

  @override
  State<StatefulWidget> createState() => _ColorPickerButtonState();
}

class _ColorPickerButtonState extends State<ColorPickerButton> {
  void _openPicker() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text("color".tr()),
          content: SingleChildScrollView(
            child: ColorPicker(
              // Read through widget so a colour picked in the dialog stays
              // the picker's source of truth if the dialog is rebuilt.
              color:
                  widget.color ??
                  Theme.of(dialogContext).colorScheme.surfaceContainerLowest,
              onColorChanged: widget.onColorChanged,
            ),
          ),
          actions: [
            const CancelButton(),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text("submit".tr()),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color previewColor = widget.color ?? colors.surfaceContainerHighest;
    final String colorLabel = widget.color == null
        ? "default_color".tr()
        : "#${widget.color!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}";

    return Tooltip(
      message: "choose_color".tr(),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.onSurface,
            backgroundColor: colors.surfaceContainerHighest,
            side: BorderSide(color: colors.outline),
            minimumSize: const Size(64, 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            alignment: Alignment.centerLeft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _openPicker,
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: previewColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.outline),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "color".tr(),
                      style: theme.textTheme.labelMedium
                          ?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                    Text(
                      colorLabel,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.palette_outlined,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}