import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homesweethome/settings_page.dart';

/// What makes the website keep to itself, and what has to be changed together.
void main() {
  final page = File('web/index.html').readAsStringSync();
  final policy = RegExp(r'Content-Security-Policy" content="([^"]+)"').firstMatch(page)![1]!;

  test('the page may only talk to the services the app uses', () {
    final hosts = RegExp(r'https://[\w.]+').allMatches(policy).map((m) => m[0]!).toSet();
    expect(hosts, {'https://api.statistiken.bundesbank.de', 'https://tile.openstreetmap.org'});
    expect(policy, startsWith("default-src 'none'"));
    expect(page, isNot(contains('google')));
  });

  test('nothing is fetched from Google', () {
    expect(File('web/flutter_bootstrap.js').readAsStringSync(), contains("fontFallbackBaseUrl: 'no-other-fonts/'"));
    expect(File('../.github/workflows/publish.yml').readAsStringSync(), contains('--no-web-resources-cdn'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('family: Roboto'));
  });

  test('no signs in the texts that the font lacks: arrows, symbols, emojis', () {
    final sign = RegExp(r'[\u2190-\u21ff\u2300-\u2bff\u{1f000}-\u{1faff}]', unicode: true);
    for (final file in Directory('lib').listSync().whereType<File>()) {
      for (final line in file.readAsLinesSync()) {
        if (!line.trimLeft().startsWith('//') && sign.hasMatch(line)) fail('${file.path}: $line');
      }
    }
  });

  test('version and download link belong together', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
    expect(File('../README.md').readAsStringSync(), contains('releases/download/v$appVersion/HomeSweetHome-$appVersion.apk'));
  });
}
