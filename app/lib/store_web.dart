/// The browser's own storage. It never leaves the device; private windows may refuse it.
library;

import 'package:web/web.dart';

String _name(String key) => 'homesweethome.$key'; // other pages of the same address have storage too

String? read(String key) => window.localStorage.getItem(_name(key));
void write(String key, String text) => window.localStorage.setItem(_name(key), text);
String? readOld() => window.localStorage.getItem('hauskauf-planer-v1');
