import 'package:material_ui/material_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:take_your_meds/common/medication.dart';
import 'package:take_your_meds/data/providers.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class MedsList extends ConsumerStatefulWidget {
  const MedsList({super.key});

  @override
  ConsumerState<MedsList> createState() => MedsListState();
}

class MedsListState extends ConsumerState<MedsList> {
  bool edit = false;

  Widget emptyList() {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "no_meds".tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: addMed,
              icon: const Icon(Icons.add),
              label: Text("add_med".tr()),
            ),
          ],
        ),
      ),
    );
  }

  void reorderList(List<Medication> meds, int oldIndex, int newIndex) {
    // onReorderItem already provides the index relative to the list after
    // removal, no manual adjustment is needed here. The provider stream emits
    // the reordered list once the repository persisted the new order.
    final List<Medication> reordered = List<Medication>.of(meds);
    final Medication item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    MedRepository.reorder(reordered);
  }

  Future<void> removeMed(Medication element) async {
    final bool wasLast = (ref.read(medsProvider).value?.length ?? 0) <= 1;

    await MedRepository.deactivate(element.uid);

    if (mounted && wasLast) {
      setState(() {
        edit = false;
      });
    }
  }

  void showMed(Medication med) {
    Navigator.pushNamed(context, "/med_presentation", arguments: med);
  }

  Future<void> editMed(Medication med) async {
    await Navigator.pushNamed<Medication>(context, '/edit_med', arguments: med);
  }

  Future<void> addMed() async {
    await Navigator.pushNamed<Medication>(context, "/add_med");
  }

  void editList(List<Medication> meds) {
    if (meds.isEmpty) {
      return;
    }

    setState(() {
      edit = !edit;
    });
  }

  Future<void> removeMedDialog(Medication element) async {
    AlertDialog dialog = AlertDialog(
      title: Text("del_med_title".tr(args: [element.name])),
      content: Text("del_med".tr()),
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
      title: Text("del_favorite_title".tr()),
      content: Text("del_favorite".tr(args: [element.name])),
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
    }
  }

  Color _foregroundFor(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }

  List<Widget> generateElements(List<Medication> meds) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return meds.asMap().entries.map((entry) {
      final int index = entry.key;
      final Medication element = entry.value;
      final bool hasCustomColor = element.color != null;

      final Color backgroundColor = hasCustomColor
          ? Color(element.color!)
          : colors.surfaceContainerLow;
      final Color foregroundColor = hasCustomColor
          ? _foregroundFor(backgroundColor)
          : colors.onSurface;

      // Reordering is wired explicitly instead of through the library's
      // default handles (see [build]): holding a row starts a drag on every
      // platform, so nothing has to be stacked over the row buttons.
      return ReorderableDelayedDragStartListener(
        key: ValueKey<String>(element.uid),
        index: index,
        child: Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
          color: backgroundColor,
          shape: edit
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.outline, width: 1.5),
                )
              : null,
          child: ListTile(
            onTap: edit ? () => editMed(element) : () => showMed(element),
            contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    element.name,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "${element.formattedDose} ${element.unit.string.tr()}",
                  style: textTheme.bodyMedium?.copyWith(color: foregroundColor),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip:
                      (element.favorite ? "remove_favorite" : "add_favorite")
                          .tr(),
                  icon: Icon(
                    element.favorite ? Icons.star : Icons.star_outline,
                  ),
                  color: foregroundColor,
                  onPressed: () => updateFavorite(element),
                ),
                if (edit)
                  IconButton(
                    tooltip: "remove_medication".tr(),
                    icon: Icon(Icons.delete, color: foregroundColor),
                    onPressed: () => removeMedDialog(element),
                  )
                else
                  Tooltip(
                    message: "reorder_medication".tr(),
                    child: Semantics(
                      label: "reorder_medication".tr(),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(Icons.drag_handle, color: foregroundColor),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Medication>> asyncMeds = ref.watch(medsProvider);

    if (asyncMeds.isLoading && !asyncMeds.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (asyncMeds.hasError && !asyncMeds.hasValue) {
      return Scaffold(body: Center(child: Text('${asyncMeds.error}')));
    }

    final List<Medication> meds = asyncMeds.value ?? const <Medication>[];

    return Scaffold(
      appBar: AppBar(
        title: Text("took_med_general".tr()),
        actions: [
          IconButton(
            tooltip: (edit ? "cancel" : "edit").tr(),
            onPressed: () => editList(meds),
            icon: Icon(edit ? Icons.cancel : Icons.edit),
          ),
        ],
      ),
      body: meds.isEmpty
          ? emptyList()
          : Column(
              children: [
                if (edit)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Text(
                      "edit_mode_hint".tr(),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                Expanded(
                  child: ReorderableListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    onReorderItem: (int oldIndex, int newIndex) =>
                        reorderList(meds, oldIndex, newIndex),
                    // On desktop platforms the library would otherwise stack
                    // its own default drag handle over the trailing edge of
                    // every row, covering the delete button in edit mode. Drag
                    // handles are now built explicitly by generateElements,
                    // so no widget overlaps the row buttons.
                    buildDefaultDragHandles: false,
                    children: generateElements(meds),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: addMed,
                        icon: const Icon(Icons.add),
                        label: Text("add_med".tr()),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
