import 'package:material_ui/material_ui.dart';

/// Tracks routes pushed above the main shell so mounted tab pages can reload
/// their data when those routes are dismissed (for example the alarm page
/// opened from a medication notification).
final RouteObserver<ModalRoute<dynamic>> appRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();
