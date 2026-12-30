import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:uuid/uuid.dart';
import 'package:easy_localization/easy_localization.dart';
// Only [ColorPicker] is used here; hiding the rest of the library keeps its
// String extensions (e.g. `capitalize`) from clashing with the project's.
import 'package:flex_color_picker/flex_color_picker.dart' show ColorPicker;

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';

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

class AddMedPage extends StatefulWidget {
  const AddMedPage({super.key});

  @override
  State<StatefulWidget> createState() => AddMedPageState();
}

class AddMedPageState extends State<AddMedPage> {
  Medication? existingMed;

  bool _routeArgumentsRead = false;

  Unit dropdownValue = Unit.values.first;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final Map<String, dynamic> formData = {};

  Color? color;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read the route arguments exactly once: didChangeDependencies can run
    // again later (e.g. when a dialog closes), and re-running it would
    // reset the user's colour pick back to the stored one.
    if (_routeArgumentsRead) {
      return;
    }

    _routeArgumentsRead = true;

    existingMed = ModalRoute.of(context)?.settings.arguments as Medication?;
    if (existingMed != null) {
      dropdownValue = existingMed!.unit;
      color = existingMed!.color == null ? null : Color(existingMed!.color!);
    }
  }

  Future<void> saveData() async {
    if (!mounted) {
      return;
    }

    // A null colour means "use the theme surface"; any explicitly picked
    // colour is stored as ARGB.
    final int? medColor = color?.toARGB32();

    if (existingMed != null) {
      final Medication updated = existingMed!.copyWith(
        name: formData["name"] as String,
        dose: formData["dose"] as double,
        unit: dropdownValue,
        notes: (formData["notes"] as String?) ?? "",
        color: medColor,
      );
      await MedRepository.update(updated);

      if (mounted) {
        Navigator.pop(context, updated);
      }
      return;
    }

    final Medication inserted = await MedRepository.insert(
      Medication(
        formData["name"] as String,
        formData["dose"] as double,
        dropdownValue,
        (formData["notes"] as String?) ?? "",
        const Uuid().v4(),
        color: medColor,
        orderInt: await MedRepository.nextOrderInt(),
      ),
    );

    if (mounted) {
      Navigator.pop(context, inserted);
    }
  }

  void changeColor() {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text("color".tr()),
          content: SingleChildScrollView(
            child: ColorPicker(
              color:
                  color ??
                  Theme.of(dialogContext).colorScheme.surfaceContainerLowest,
              onColorChanged: (Color pickedColor) {
                setState(() {
                  color = pickedColor;
                });
              },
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

  List<Widget> genFormFields() {
    final List<Widget> formFields = [];
    for (Field f in Field.values) {
      final String field = f.string;
      formFields.add(const SizedBox(height: 12));

      Widget formField;
      if (field != "unit") {
        final bool isDose = f == Field.dose;
        formField = TextFormField(
          initialValue: existingMed != null
              ? (field == "name"
                    ? existingMed!.name
                    : field == "dose"
                    ? existingMed!.formattedDose
                    : field == "notes"
                    ? existingMed!.notes
                    : null)
              : (field == "notes" ? "/" : null),
          keyboardType: f.inputType,
          decoration: InputDecoration(labelText: field.tr().capitalize()),
          validator: (String? value) {
            if (value == null || value.isEmpty) {
              return "enter_field".tr(args: [field.tr()]);
            }
            if (isDose && Medication.parseDose(value) == null) {
              return "enter_field".tr(args: [field.tr()]);
            }
            return null;
          },
          inputFormatters: isDose
              ? <TextInputFormatter>[_DecimalDoseInputFormatter()]
              : f.inputType == TextInputType.number
              ? <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                ]
              : null,
          onSaved: (String? value) {
            if (isDose) {
              formData[field] = Medication.parseDose(value)!;
              return;
            }
            if (f.inputType == TextInputType.number) {
              formData[field] = int.tryParse(value!);
              return;
            }
            formData[field] = value;
          },
        );
      } else {
        formField = DropdownButtonFormField<Unit>(
          isExpanded: true,
          initialValue: dropdownValue,
          items: Unit.values
              .map(
                (e) => DropdownMenuItem<Unit>(
                  value: e,
                  child: Text(e.string.tr()),
                ),
              )
              .toList(),
          onChanged: (Unit? value) {
            setState(() {
              dropdownValue = value!;
            });
          },
        );
      }
      formFields.add(formField);
    }
    return formFields;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color previewColor = color ?? colors.surfaceContainerHighest;
    final String colorLabel = color == null
        ? "default_color".tr()
        : "#${color!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}";

    return Scaffold(
      appBar: AppBar(
        title: Text((existingMed != null ? "edit_med" : "add_med").tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    ...genFormFields(),
                    const SizedBox(height: 20),
                    Tooltip(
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
                          onPressed: changeColor,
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
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            _formKey.currentState!.save();
                            saveData();
                          }
                        },
                        icon: const Icon(Icons.check),
                        label: Text("submit".tr()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
