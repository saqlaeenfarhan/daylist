import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

bool get _isAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<void> saveWidgetData(String key, Object? value) async {
  if (!_isAndroid) return;
  await HomeWidget.saveWidgetData(key, value);
}

Future<void> updateAndroidWidget(String androidName) async {
  if (!_isAndroid) return;
  await HomeWidget.updateWidget(androidName: androidName);
}

Future<bool> isPinWidgetSupported() async {
  if (!_isAndroid) return false;
  return (await HomeWidget.isRequestPinWidgetSupported()) ?? false;
}

Future<void> requestPinAndroidWidget(String androidName) async {
  if (!_isAndroid) return;
  await HomeWidget.requestPinWidget(androidName: androidName);
}
