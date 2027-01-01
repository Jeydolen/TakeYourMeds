import 'package:material_ui/material_ui.dart';

import 'package:uuid/uuid.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/enums/unit.dart';
import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/color_picker_button.dart';
import 'package:take_your_meds/widgets/med_field.dart';
import 'package:take_your_meds/widgets/unit_dropdown.dart';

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

  List<Widget> genFormFields() {
    final List<Widget> formFields = [];
    for (Field f in Field.values) {
      formFields.add(const SizedBox(height: 12));

      Widget formField;
      if (f == Field.unit) {
        formField = UnitDropdown(
          value: dropdownValue,
          onChanged: (Unit value) {
            setState(() {
              dropdownValue = value;
            });
          },
        );
      } else {
        formField = MedField(
          field: f,
          existingMed: existingMed,
          onSaved: (String key, Object? value) {
            formData[key] = value;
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
                    ColorPickerButton(
                      color: color,
                      onColorChanged: (Color pickedColor) {
                        setState(() {
                          color = pickedColor;
                        });
                      },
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
