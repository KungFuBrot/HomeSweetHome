/// Text that another Android app shares with this one, such as an advert of a property portal.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
