import 'dart:async';

import 'package:alloy/app/bootstrap.dart';
import 'package:alloy/shared/widgets/app_error_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Entry point.
void main() {
  _startApp();
}

/// Boots the app and installs the friendly error screen.
///
/// The error screen calls this again to restart after a fatal widget error.
void _startApp() {
  ErrorWidget.builder = (details) => AppErrorWidget(
    exception: details.exception,
    stackTrace: details.stack,
    onRestart: _startApp,
  );
  unawaited(bootstrap());
}
