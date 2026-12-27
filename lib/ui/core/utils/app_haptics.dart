import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppHaptics {
  const AppHaptics._();

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static void taskCompleted() {
    if (!_supported) return;
    HapticFeedback.mediumImpact();
  }

  static void subtaskToggled() {
    if (!_supported) return;
    HapticFeedback.selectionClick();
  }

  static void selection() {
    if (!_supported) return;
    HapticFeedback.selectionClick();
  }

  static void swipeTriggered() {
    if (!_supported) return;
    HapticFeedback.lightImpact();
  }

  static void subtleConfirm() {
    if (!_supported) return;
    HapticFeedback.lightImpact();
  }
}
