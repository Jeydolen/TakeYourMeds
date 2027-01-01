import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/utils.dart';

/// Allows digits with at most one decimal separator (`.` or `,`) for dose
/// fields, so keyboards without a dot key (e.g. French AZERTY) still work.
class _DecimalDoseInputFormatter extends TextInputFormatter {
  static final RegExp _pattern = RegExp(r'^\d*[.,]?\d*$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}

/// One text input of the medication form (name, dose or notes).
///
/// The [Field] drives the keyboard type, the localized label and the field
/// behaviour: dose fields accept `.` or `,` as decimal separator and are
/// parsed with [Medication.parseDose], plain number fields are restricted
/// to digits. When [existingMed] is set (edit mode) the field is pre-filled
/// from it; in add mode notes start from a "/" placeholder.
///
/// [onSaved] is called by the enclosing [Form] with the parsed value under
/// [Field.string]'s key, so the owning page only has to store it.
class MedField extends StatelessWidget {
  const MedField({
    super.key,
    required this.field,
    this.existingMed,
    required this.onSaved,
  });

  final Field field;

  /// Medication being edited; `null` when adding a new one.
  final Medication? existingMed;

  final void Function(String key, Object? value) onSaved;

  bool get _isDose => field == Field.dose;
  bool get _isNumeric => field.inputType == TextInputType.number;

  String? get _initialValue {
    if (existingMed != null) {
      return switch (field) {
        Field.name => existingMed!.name,
        Field.dose => existingMed!.formattedDose,
        Field.notes => existingMed!.notes,
        Field.unit => null,
      };
    }
    return field == Field.notes ? "/" : null;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: _initialValue,
      keyboardType: field.inputType,
      decoration: InputDecoration(labelText: field.string.tr().capitalize()),
      validator: (String? value) {
        if (value == null || value.isEmpty) {
          return "enter_field".tr(args: [field.string.tr()]);
        }
        if (_isDose && Medication.parseDose(value) == null) {
          return "enter_field".tr(args: [field.string.tr()]);
        }
        return null;
      },
      inputFormatters: _isDose
          ? <TextInputFormatter>[_DecimalDoseInputFormatter()]
          : _isNumeric
          ? <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
            ]
          : null,
      onSaved: (String? value) {
        if (_isDose) {
          // The validator runs before save, so the dose is parseable here.
          onSaved(field.string, Medication.parseDose(value)!);
          return;
        }
        if (_isNumeric) {
          onSaved(field.string, int.tryParse(value!));
          return;
        }
        onSaved(field.string, value);
      },
    );
  }
}
