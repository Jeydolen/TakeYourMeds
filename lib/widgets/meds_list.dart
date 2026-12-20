import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:sqflite/sqflite.dart';
import 'package:take_your_meds/common/database.dart';

import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class MedsList extends StatefulWidget {
  const MedsList({super.key, required this.json});
  final List<dynamic> json;

  @override
  State<StatefulWidget> createState() => MedsListState();
}

class MedsListState extends State<MedsList> {
  bool edit = false;
  late List<dynamic> json;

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
    final dynamic item = json.removeAt(oldIndex);
    json.insert(newIndex, item);
    setState(() {});
    Batch batch = DatabaseHandler().batch();
    for (int i = 0; i < json.length; i++) {
      batch.update(
        "meds",
        {"order_int": i},
        where: "uid = ?",
        whereArgs: [json[i]["uid"]],
      );
    }
    batch.commit();
  }

  void removeMed(Map<String, dynamic> element) async {
    await DatabaseHandler().update(
      "meds",
      {"active": 0},
      where: "uid = ?",
      whereArgs: [element["uid"]],
    );

    if (mounted) {
      setState(() {
        json.remove(element);
        if (json.isEmpty) {
          edit = false;
        }
      });
    }
  }

  void showMed(Map<String, dynamic> json) {
    Navigator.pushNamed(context, "/med_presentation", arguments: json);
  }

  void addMed() async {
    dynamic result = await Navigator.pushNamed(context, "/add_med");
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

  void removeMedDialog(dynamic element) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_med_title").tr(args: [element["name"]]),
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

  Future<bool?> addFavoriteDialog(dynamic element) async {
    AlertDialog dialog = AlertDialog(
      title: const Text("del_favorite_title").tr(),
      content: const Text("del_favorite").tr(args: [element["name"]]),
      actions: const <Widget>[CancelButton(), DeleteButton()],
    );

    bool? doAdd = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => dialog,
    );

    return doAdd;
  }

  void updateFavorite(Map<String, dynamic> element) async {
    bool? doUpdate = true;
    bool favorite = element["favorite"] == 0 ? false : true;

    if (favorite == true) {
      // Show confirmation
      doUpdate = await addFavoriteDialog(element);
    }

    if (doUpdate == true) {
      Map<String, dynamic> updatedEl = {
        ...element,
        "favorite": !favorite ? 1 : 0,
      };

      DatabaseHandler().update(
        "meds",
        updatedEl,
        where: "uid = ?",
        whereArgs: [element["uid"]],
      );

      if (mounted) {
        setState(() {
          json[json.indexOf(element)] = updatedEl;
        });
      }
    }
  }

  List<Widget> generateElements(List<dynamic> json, Function onClick) {
    return json.asMap().entries.map((entry) {
      final int index = entry.key;
      final dynamic element = entry.value;

      Color backgroundColor = element["color"] is int && element["color"] != -1
          ? Color(element["color"])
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
                Text(element["name"]),
                Text(element["dose"].toString()),
                Text(element["unit"]).tr(),
                TextButton(
                  style: btnStyle,
                  onPressed: () => updateFavorite(element),
                  child: element["favorite"] == 1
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

    json = List.from(widget.json);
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
