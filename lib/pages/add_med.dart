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

class AddMedPage extends StatefulWidget {
  const AddMedPage({super.key});

  @override
  State<StatefulWidget> createState() => AddMedPageState();
}

class AddMedPageState extends State<AddMedPage> {
  Unit dropdownValue = Unit.values.first;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> formData = {};
  Color? color;

  Future<void> saveData() async {
    if (!mounted) {
      return;
    }

    // A null colour means "use the theme surface"; any explicitly picked
    // colour is stored as ARGB.
    final int? medColor = color?.toARGB32();

    final Medication inserted = await MedRepository.insert(
      Medication(
        formData["name"] as String,
        formData["dose"] as int,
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
        formField = TextFormField(
          initialValue: field == "notes" ? "/" : null,
          keyboardType: f.inputType,
          decoration: InputDecoration(labelText: field.tr().capitalize()),
          validator: (String? value) => (value == null || value.isEmpty)
              ? "enter_field".tr(args: [field.tr()])
              : null,
          inputFormatters: f.inputType == TextInputType.number
              ? <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9]')),
                ]
              : null,
          onSaved: (String? value) {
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
    final Color previewColor =
        color ?? theme.colorScheme.surfaceContainerHighest;
    final Color previewForeground =
        ThemeData.estimateBrightnessForColor(previewColor) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Scaffold(
      appBar: AppBar(title: Text("add_med".tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Form(
            key: _formKey,
            child: Column(
              children: [
                ...genFormFields(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "color".tr(),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: previewColor,
                        foregroundColor: previewForeground,
                        minimumSize: const Size(56, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: changeColor,
                      child: const Icon(Icons.palette_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      _formKey.currentState!.save();
                      saveData();
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: Text("submit".tr()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
