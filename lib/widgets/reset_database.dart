import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:take_your_meds/common/notification_handler.dart';
import 'package:take_your_meds/data/app_database.dart';
import 'package:take_your_meds/data/repositories.dart';
import 'package:take_your_meds/pages/misc.dart';
import 'package:take_your_meds/widgets/cancel_button.dart';
import 'package:take_your_meds/widgets/delete_button.dart';

class ResetDatabaseWidget extends StatefulWidget {
  const ResetDatabaseWidget({super.key, this.database});

  /// Database to reset. Defaults to the app-wide one; tests inject an
  /// in-memory [AppDatabase] instead.
  final AppDatabase? database;

  @override
  State<StatefulWidget> createState() => ResetDatabaseWidgetState();
}

class ResetDatabaseWidgetState extends State<ResetDatabaseWidget> {
  bool _resetting = false;

  Future<void> reset() async {
    if (_resetting) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("reset_db_title".tr()),
        content: Text("reset_db_body".tr()),
        actions: const <Widget>[CancelButton(), DeleteButton()],
      ),
    );
    if (confirmed != true) {
      return;
    }

    setState(() => _resetting = true);
    try {
      await DatabaseRepository.resetAll(widget.database ?? appDatabase);

      // The reminders table is now empty: drop any alarms that were already
      // scheduled. Restoring reminders would simply cancel everything and
      // reschedule nothing, but it also re-reads the global database.
      await NotificationHandler.cancelAllNotifications();

      if (!mounted) {
        return;
      }
      MiscPage.reloadPage(context);
      _showSnackBar(context, "reset_db_done");
    } catch (_) {
      // A failed transaction (locked or corrupt database, ...) leaves the
      // data untouched: just tell the user the reset could not be applied.
      if (mounted) {
        _showSnackBar(context, "reset_db_failed");
      }
    } finally {
      if (mounted) {
        setState(() => _resetting = false);
      }
    }
  }

  void _showSnackBar(BuildContext context, String key) {
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(key.tr())),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: TextButton(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.all(
              Theme.of(context).colorScheme.error,
            ),
            foregroundColor: WidgetStateProperty.all(
              Theme.of(context).colorScheme.onError,
            ),
          ),
          onPressed: _resetting ? null : reset,
          child: Text("reset_db".tr()),
        ),
      ),
    );
  }
}