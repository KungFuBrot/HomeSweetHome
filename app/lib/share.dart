/// Text that another Android app shares with this one, such as an advert of a property portal, and text handed to another app.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'share_none.dart' if (dart.library.js_interop) 'share_web.dart' as browser;

const _channel = MethodChannel('homesweethome/share');

/// Calls [onText] for what the app was opened with and for everything shared later.
Future<void> listenForShared(void Function(String text) onText) async {
  if (kIsWeb) return;
  _channel.setMethodCallHandler((call) async {
    if (call.method == 'text' && call.arguments is String) onText(call.arguments as String);
  });
  try {
    final first = await _channel.invokeMethod<String>('take');
    if (first != null) onText(first);
  } on MissingPluginException {
    return; // tests
  } on PlatformException catch (e) {
    debugPrint('share: $e');
  }
}

/// Whether this device has a share menu.
bool get canShare => kIsWeb ? browser.canShare : defaultTargetPlatform == TargetPlatform.android;

/// Opens the share menu, where the user picks the app that gets [text]. Returns false if it did not open.
Future<bool> shareText(String text) async {
  try {
    if (kIsWeb) return await browser.share(text);
    await _channel.invokeMethod<void>('share', text);
    return true;
  } on Object catch (e) {
    debugPrint('share: $e');
    return false;
  }
}
