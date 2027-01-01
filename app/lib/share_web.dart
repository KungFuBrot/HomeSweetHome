/// The share menu of the browser. Not every browser has one, Firefox on computers for instance.
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart';

bool get canShare => window.navigator.has('share');

/// False if it did not work; closing the menu is no failure.
Future<bool> share(String text) async {
  try {
    await window.navigator.share(ShareData(text: text)).toDart;
    return true;
  } catch (e) {
    final error = e as JSAny?;
    return error.isA<DOMException>() && (error as DOMException).name == 'AbortError';
  }
}
