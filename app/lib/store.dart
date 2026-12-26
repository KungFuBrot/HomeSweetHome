/// A place for the few settings: a file on the phone, the browser's own storage on the website.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'store_none.dart' if (dart.library.js_interop) 'store_web.dart' as browser;

abstract class Store {
  Store._();

  /// For the phone in [folder], for the browser without one.
  factory Store(Directory? folder) => folder != null ? _FileStore(File('${folder.path}/settings.json')) : (kIsWeb ? _BrowserStore() : MemoryStore());

  String? read();
  void write(String text);

  /// What the first version of the planner has kept in the same browser.
  String? readOld() => null;
}

class _FileStore extends Store {
  _FileStore(this.file) : super._();
  final File file;

  @override
  String? read() => file.existsSync() ? file.readAsStringSync() : null;
  @override
  void write(String text) => file.writeAsStringSync(text, flush: true);
}

class _BrowserStore extends Store {
  _BrowserStore() : super._();

  @override
  String? read() => browser.read('settings');
  @override
  void write(String text) => browser.write('settings', text);
  @override
  String? readOld() => browser.readOld();
}

class MemoryStore extends Store {
  MemoryStore([this._text]) : super._();

  String? _text;

  @override
  String? read() => _text;
  @override
  void write(String text) => _text = text;
}
