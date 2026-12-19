// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

/// Temporary interop shim for the `package:material_ui` migration.
///
/// Several dependencies still build their widget tree on legacy
/// `package:flutter/material.dart` (at the time of writing: `table_calendar`
/// and `flutter_colorpicker`). Their [InkWell]/ink widgets assert at build
/// time via the *legacy* [debugCheckHasMaterial], which looks up a Material
/// ancestor **by exact type** — the modern [Material] widget provided by
/// material_ui's Scaffold/AppBar is a different type and does not qualify.
///
/// This widget inserts an invisible, legacy-typed [legacy.Material] so those
/// subtrees resolve their own lookup boundary again. It pairs with
/// [MaterialUiCompatibilityBridge] (set up in `MaterialApp.builder` in
/// `main.dart`) which covers the companion Theme/Localizations lookups.
///
/// TODO(material-ui): remove this shim when every dependency renders from
/// `package:material_ui` instead of `package:flutter/material.dart`.
class LegacyMaterialScope extends StatelessWidget {
  /// Wraps [child], providing it with a legacy-typed Material ancestor for
  /// ink effects coming from not-yet-migrated packages.
  const LegacyMaterialScope({super.key, required this.child});

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return legacy.Material(
      type: legacy.MaterialType.transparency,
      child: child,
    );
  }
}