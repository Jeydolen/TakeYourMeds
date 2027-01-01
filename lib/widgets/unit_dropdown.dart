import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/unit.dart';

/// The unit selector of the medication form: a dropdown listing every
/// [Unit] with its localized label. [onChanged] reports the picked unit so
/// the owning page can store it (the dropdown itself holds no state).
class UnitDropdown extends StatelessWidget {
  const UnitDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Unit value;

  final void Function(Unit value) onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<Unit>(
      isExpanded: true,
      initialValue: value,
      items: Unit.values
          .map(
            (Unit e) => DropdownMenuItem<Unit>(
              value: e,
              child: Text(e.string.tr()),
            ),
          )
          .toList(),
      onChanged: (Unit? newValue) {
        onChanged(newValue!);
      },
    );
  }
}