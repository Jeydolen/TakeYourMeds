import 'package:material_ui/material_ui.dart';

/// Decorative drop filled with a medication's saved colour.
///
/// Falls back to the theme's primary colour when the medication has no custom
/// colour. A soft shadow keeps light colours visible on light surfaces.
class MedicationColorDrop extends StatelessWidget {
  const MedicationColorDrop({super.key, this.color});

  final int? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color dropColor = color == null
        ? theme.colorScheme.primary
        : Color(color!);

    return Icon(
      Icons.water_drop_rounded,
      color: dropColor,
      size: 28,
      shadows: <Shadow>[
        Shadow(
          color: theme.colorScheme.shadow.withValues(alpha: 0.4),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }
}
