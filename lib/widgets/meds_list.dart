import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class MedsList extends StatefulWidget {
  const MedsList({super.key, required this.medications});
  final List<Medication> medications;

  @override
  State<StatefulWidget> createState() => MedsListState();
}

class MedsListState extends State<MedsList> {
  bool edit = false;
  late List<Medication> json;

  Widget emptyList() => Center(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: const Text("no_meds").tr()),
        ElevatedButton(onPressed: addMed, child: const Icon(Icons.add)),
      ],
    ),
  );

  void reorderList(int oldIndex, int newIndex) {
    // onReorderItem already provides the index relative to the list after
    // removal, no manual adjustment is needed here.
    final Medication item = json.removeAt(oldIndex);
    json.insert(newIndex, item);
    setState(() {});
    MedRepository.reorder(json);
  }

  Future<void> removeMed(Medication element) async {
    await MedRepository.deactivate(element.uid);

    if (mounted) {
      setState(() {
        json.remove(element);
        if (json.isEmpty) {
          edit = false;
        }
      });
    }
  }

  void showMed(Medication med) {
    Navigator.pushNamed(context, "/med_presentation", arguments: med);
  }

  Future<void> addMed() async {
    Medication? result = await Navigator.pushNamed<Medication>(
      context,
      "/add_med",
    );
    if (result == null) {
      return;
    }

    setState(() {
      json.add(result);
    });
  }

  void editList() {
    if (json.isEmpty) {
      return;
    }

    setState(() {
      edit = !edit;
    });
  }

  Future<void> removeMedDialog(Medication element) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_med_title").tr(args: [element.name]),
      content: const Text("del_med").tr(),
      actions: const <Widget>[CancelButton(), DeleteButton()],
    );

    bool? doRemove = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => dialog,
    );

    if (doRemove == true) {
      removeMed(element);
    }
  }

  Future<bool?> addFavoriteDialog(Medication element) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_favorite_title").tr(),
      content: const Text("del_favorite").tr(args: [element.name]),
      actions: const <Widget>[CancelButton(), DeleteButton()],
    );

    bool? doAdd = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => dialog,
    );

    return doAdd;
  }

  Future<void> updateFavorite(Medication element) async {
    bool? doUpdate = true;
    bool favorite = element.favorite;

    if (favorite == true) {
      // Show confirmation
      doUpdate = await addFavoriteDialog(element);
    }

    if (doUpdate == true) {
      MedRepository.toggleFavorite(element.uid, !favorite);

      if (mounted) {
        setState(() {
          json[json.indexOf(element)] = element.copyWith(favorite: !favorite);
        });
      }
    }
  }

  List<Widget> generateElements(List<Medication> json, Function onClick) {
    return json.asMap().entries.map((entry) {
      final int index = entry.key;
      final Medication element = entry.value;

      Color backgroundColor = element.color != null
          ? Color(element.color!)
          : Theme.of(context).canvasColor;

      Color foregroundColor = backgroundColor.computeLuminance() > .5
          ? Colors.black
          : Colors.white;

      ButtonStyle btnStyle = TextButton.styleFrom(
        foregroundColor: foregroundColor,
      );

      // Reordering is wired explicitly instead of through the library's
      // default handles (see [build]): holding a row starts a drag on every
      // platform, so nothing has to be stacked over the row buttons.
      return ReorderableDelayedDragStartListener(
        key: UniqueKey(),
        index: index,
        child: ListTile(
          tileColor: backgroundColor,
          contentPadding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
          title: TextButton(
            style: btnStyle,
            onPressed: () => edit ? {} : onClick(element),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(element.name),
                Text(element.dose.toString()),
                Text(element.unit.string).tr(),
                TextButton(
                  style: btnStyle,
                  onPressed: () => updateFavorite(element),
                  child: element.favorite
                      ? const Icon(Icons.star)
                      : const Icon(Icons.star_outline),
                ),
              ],
            ),
          ),
          trailing: TextButton(
            style: btnStyle,
            child: Icon(
              edit ? Icons.delete : Icons.drag_handle,
              color: foregroundColor,
            ),
            onPressed: () => edit ? onClick(element) : {},
          ),
        ),
      );
    }).toList();
  }

  @override
  void initState() {
    super.initState();

    json = List.from(widget.medications);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("took_med_general").tr(),
        actions: [
          ElevatedButton(
            onPressed: editList,
            child: Icon(edit ? Icons.cancel : Icons.edit),
          ),
        ],
      ),
      body: json.isEmpty
          ? emptyList()
          : ReorderableListView(
              onReorderItem: reorderList,
              // On desktop platforms the library would otherwise stack its
              // own default drag handle over the trailing edge of every
              // row, covering the delete button in edit mode. Drag handles
              // are now built explicitly by generateElements instead, so no
              // widget overlaps the row buttons.
              buildDefaultDragHandles: false,
              children: generateElements(
                json,
                edit ? removeMedDialog : showMed,
              ),
            ),
    );
  }
}