import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:uuid/uuid.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import 'package:take_your_meds/common/utils.dart';
import 'package:take_your_meds/common/database.dart';
import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/common/legacy_material_scope.dart';

class AddMedPage extends StatefulWidget {
  const AddMedPage({super.key});

  @override
  State<StatefulWidget> createState() => AddMedPageState();
}

class AddMedPageState extends State<AddMedPage> {
  String dropdownValue = Unit.values.first.string;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> formData = {};
  Color? color;

  Future<void> saveData() async {
    formData["unit"] = dropdownValue;
    Medication med = Medication(
      formData["name"],
      formData["dose"],
      dropdownValue,
      formData["notes"],
      const Uuid().v4(),
    );

    Map<String, dynamic> medJson = med.toJson();
    if (mounted && color != null && color != Theme.of(context).canvasColor) {
      medJson["color"] = color!.toARGB32();
    } else {
      medJson["color"] = -1;
    }

    List<Map<String, Object?>> lastId = await DatabaseHandler()
        .rawQuery("SELECT last_insert_rowid() as last_id FROM meds");

    int? orderInt = 0;
    if (lastId.isNotEmpty) {
      orderInt = lastId[0]["last_id"] as int?;
    }

    medJson["order_int"] = orderInt;
    await DatabaseHandler().insert("meds", medJson);

    if (mounted) {
      Navigator.pop(context, medJson);
    }
  }

  void changeColor() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          content: SingleChildScrollView(
            // flutter_colorpicker still renders on legacy flutter/material;
            // its swatch InkWell requires a legacy-typed Material ancestor.
            child: LegacyMaterialScope(
              child: ColorPicker(
                enableAlpha: false,
                pickerColor: color ?? Theme.of(context).canvasColor,
                onColorChanged: (Color color) {
                  setState(() {
                    this.color = color;
                  });
                },
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              child: const Text("submit").tr(),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  List genFormFields() {
    List formFields = [];
    for (Field f in Field.values) {
      String field = f.string;
      formFields.add(const SizedBox(height: 10));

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
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9]'))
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
        formField = DropdownButtonFormField(
          isDense: false,
          decoration: const InputDecoration(contentPadding: EdgeInsets.zero),
          initialValue: dropdownValue,
          items: Unit.values
              .map((e) => e.string)
              .map(
                  (String v) => DropdownMenuItem(value: v, child: Text(v.tr())))
              .toList(),
          onChanged: (String? value) {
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
    return Scaffold(
      appBar: AppBar(title: const Text("add_med").tr()),
      body: ListView(
        children: [
          Form(
            key: _formKey,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  ...genFormFields(),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Text("color").tr(),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: color,
                        ),
                        onPressed: changeColor,
                        child: const SizedBox(),
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: ElevatedButton(
                      onPressed: () {
                        // Validate will return true if the form is valid, or false if
                        // the form is invalid.
                        if (_formKey.currentState!.validate()) {
                          _formKey.currentState!.save();
                          saveData();
                        }
                      },
                      child: const Text("submit").tr(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
