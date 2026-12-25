import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class ClockButton extends StatefulWidget {
  const ClockButton(this.takeMed, {super.key});

  final Function takeMed;
  @override
  State<ClockButton> createState() => _ClockButtonState();
}

// Based on this: https://github.com/NotThatBowser/flutter_clock/blob/master/circle_clock/lib/components/the_clock.dart
class _ClockButtonState extends State<ClockButton> {
  DateTime _now = DateTime.now();
  late Timer _timer;

  Future<void> takeMed() async {
    await Navigator.pushNamed(context, '/took_med');

    if (!mounted) {
      return;
    }

    // TODO: Only rebuild when med is taken
    widget.takeMed();
  }

  void _updateTime() {
    setState(() {
      _now = DateTime.now();
      _timer = Timer(
        const Duration(seconds: 1) - Duration(milliseconds: _now.millisecond),
        _updateTime,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _updateTime();
  }

  @override
  void dispose() {
    // Cancel before super.dispose(): touching state after the base class
    // has been disposed throws.
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        textStyle: TextStyle(fontSize: MediaQuery.of(context).size.width / 10),
        minimumSize: const Size(100, 60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
      onPressed: takeMed,
      child: Text(DateFormat.Hms().format(_now)),
    );
  }
}
