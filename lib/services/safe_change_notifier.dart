import 'dart:async';

import 'package:flutter/foundation.dart';

/// A thin wrapper around [ChangeNotifier] that defers notifications and
/// guards against calling listeners after the notifier is disposed.
///
/// This helps avoid rebuilds while the widget tree is being torn down
/// (for example during dialog/overlay teardown) which can lead to
/// framework assertions like "_dependents.isEmpty" or "used after
/// being disposed" when widgets are still wired to the notifier.
class SafeChangeNotifier extends ChangeNotifier {
  bool _disposed = false;
  bool _notificationScheduled = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Schedule a microtask to notify listeners (if not already scheduled).
  /// If the notifier was disposed, the notification is dropped.
  void notifyListenersSafely() {
    if (_disposed) return;
    if (_notificationScheduled) return;
    _notificationScheduled = true;
    scheduleMicrotask(() {
      _notificationScheduled = false;
      if (_disposed) return;
      try {
        super.notifyListeners();
      } catch (_) {
        // Swallow any unexpected errors to avoid killing the app from
        // notification races. The safer behaviour is to ignore them
        // rather than crash in release mode.
      }
    });
  }

  /// Override notifyListeners to route through the safe scheduler.
  @override
  void notifyListeners() => notifyListenersSafely();
}
