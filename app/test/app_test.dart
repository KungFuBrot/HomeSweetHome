import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show FontLoader, MethodChannel, PlatformException, SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:homesweethome/banks.dart';
import 'package:homesweethome/houses.dart';
import 'package:homesweethome/interest.dart';
import 'package:homesweethome/main.dart';
import 'package:homesweethome/offers.dart';
import 'package:homesweethome/plan.dart';
import 'package:homesweethome/planner.dart';
import 'package:homesweethome/services.dart';
import 'package:homesweethome/spots.dart';
import 'package:homesweethome/steps.dart';
import 'package:homesweethome/store.dart';
import 'package:homesweethome/texts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

const luebeck = Spot('Lübeck', 53.8689, 10.6873, state: 'SH');

void main() {
  late Towns towns;
  late Banks banks;
  late InterestRates interest;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    towns = await Towns.load();
    interest = InterestRates(client: MockClient((_) async => http.Response('', 503)));
    await interest.load();
    banks = Banks.fromJson(jsonDecode(File('assets/banks.json').readAsStringSync()) as Json);
    for (final (weight, name) in [(400, 'regular'), (500, 'medium'), (700, 'bold')]) {
      // The real font, so that lines are as long as on the phone.
      assert(weight > 0);
      final loader = FontLoader('Roboto')..addFont(File('assets/fonts/roboto-$name.ttf').readAsBytes().then((b) => b.buffer.asByteData()));
      await loader.load();
    }
  });

  Services services(Lang lang, {bool full = false}) {
    final planner = Planner(store: MemoryStore(), textsFor: (chosen) => Texts(chosen ?? lang));
    if (full) {
      planner
        ..spot = luebeck
        ..houses = [
          House(id: 1, name: 'Charmantes Einfamilienhaus mit sehr großem Garten und Garage', price: 298000, area: 109, rooms: 4, year: 1964, energy: 'H', link: 'https://example.org', spot: luebeck),
          House(id: 2, name: 'Zu teuer', price: 900000, area: 200),
          House(id: 3, name: 'Ohne Preis'),
        ]
        ..offers = [Offer(id: 4, lender: 'Bank A', loan: 300000, interest: 3.9), Offer(id: 5, lender: 'Bank B', loan: 300000, interest: 4.1, fees: 900), Offer(id: 6)];
    }
    return Services(
      planner: planner,
      interest: interest,
      towns: towns,
      locate: (t) async => (lat: 53.87, lon: 10.69),
      banks: () async => banks,
    );
  }

  Future<void> open(WidgetTester tester, Services s, {Size size = const Size(360, 740), double text = 1}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(HomeSweetHomeApp(services: s));
    await tester.pumpAndSettle();
  }

  /// Reads everything on a page by scrolling to its end; an overflow anywhere fails the test.
  Future<void> scrollThrough(WidgetTester tester) async {
    final list = find.byType(ListView).hitTestable();
    for (var i = 0; i < 12; i++) {
      await tester.drag(list.first, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
  }

  /// Scrolls the page on screen until something can be tapped.
  Future<void> reach(WidgetTester tester, Finder wanted) async {
    for (var i = 0; i < 30 && wanted.hitTestable().evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).hitTestable().first, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
  }

  for (final lang in Lang.values) {
    for (final (name, size, text) in [('a small phone', const Size(320, 640), 1.0), ('large letters', const Size(360, 740), 1.6), ('a computer', const Size(1300, 900), 1.0)]) {
      testWidgets('all tabs fit on $name, ${lang.name}', (tester) async {
        final s = services(lang, full: true);
        await open(tester, s, size: size, text: text);
        for (final icon in [null, Icons.home_work_outlined, Icons.account_balance_outlined, Icons.lightbulb_outline]) {
          if (icon != null) await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(icon)));
          await tester.pumpAndSettle();
          await scrollThrough(tester);
        }
        s.planner.save();
      });

      testWidgets('all steps fit on $name, ${lang.name}', (tester) async {
        final s = services(lang, full: true);
        await open(tester, s, size: size, text: text);
        for (final step in PlanStep.values) {
          openStep(tester.element(find.byType(NavigationBar)), s.planner, step).ignore();
          await tester.pumpAndSettle();
          expect(find.text(step.title(Texts(lang))), findsWidgets);
          await scrollThrough(tester);
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        s.planner.save();
      });
    }
  }

  testWidgets('a few answers replace the example family', (tester) async {
    final s = services(Lang.de);
    await open(tester, s);
    await tester.tap(find.text('Eigene Zahlen eingeben'));
    await tester.pumpAndSettle();
    expect(find.text('Gehalt und Ausgaben fehlen noch'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Nettogehalt Person 1 im Monat'), '4.200');
    await tester.enterText(find.widgetWithText(TextField, 'Kinder'), '2');
    await tester.scrollUntilVisible(find.widgetWithText(TextField, 'Erspartes'), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.widgetWithText(TextField, 'Alle anderen Ausgaben im Monat'), '1900');
    await tester.enterText(find.widgetWithText(TextField, 'Erspartes'), '90.000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ergebnis zeigen'));
    await tester.pumpAndSettle();
    expect(s.planner.example, isFalse);
    expect(s.planner.result.basics.allIncome, 4200 + 2 * 259);
    expect(s.planner.result.basics.living, 1900);
    expect(s.planner.plan.oldHouse.children, 2);
    expect(find.text('Hier rechnet noch eine erfundene Familie'), findsNothing);
    expect(s.planner.chosen.possible, isTrue);
    s.planner.save();
  });

  testWidgets('an advert is read, checked and saved', (tester) async {
    final s = services(Lang.de, full: true);
    s.planner.houses.clear();
    await open(tester, s);
    await tester.tap(find.byIcon(Icons.home_work_outlined));
    await tester.pumpAndSettle();
    final add = find.text('Haus prüfen und merken');
    await reach(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Text des Inserats'), 'Reihenhaus in Wismar\n23966 Wismar\nKaufpreis 185.000 €\nWohnfläche 96 m²');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auslesen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Passt'), findsWidgets);
    await tester.tap(find.text('Merken'));
    await tester.pumpAndSettle();
    expect(s.planner.houses.single.spot?.name, 'Wismar');
    expect(s.planner.houses.single.price, 185000);
    s.planner.save();
  });

  for (final lang in Lang.values) {
    for (final (name, size, text) in [('a small phone', const Size(320, 640), 1.0), ('large letters', const Size(360, 740), 1.6)]) {
      testWidgets('texts for an AI fit, are copied and shared on $name, ${lang.name}', (tester) async {
        final copied = <String>[], shared = <String>[];
        const menu = MethodChannel('homesweethome/share');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(menu, (call) async {
          if (call.method == 'share') shared.add(call.arguments as String);
          return null;
        });
        addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(menu, null));
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
          return null;
        });
        addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
        final s = services(lang, full: true), t = Texts(lang);
        await open(tester, s, size: size, text: text);
        await tester.tap(find.byIcon(Icons.home_work_outlined));
        await tester.pumpAndSettle();
        for (final link in [t('Mit KI suchen', 'Search with AI'), t('Mit KI bewerten', 'Assess with AI')]) {
          await reach(tester, find.text(link));
          await tester.tap(find.text(link));
          await tester.pumpAndSettle();
          if (copied.isNotEmpty) {
            await reach(tester, find.text('Zu teuer'));
            await tester.tap(find.text('Zu teuer'));
            await tester.pumpAndSettle();
          }
          await scrollThrough(tester);
          await tester.tap(find.text(t('Teilen', 'Share')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(t('Kopieren', 'Copy')));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        expect(shared, copied);
        expect(copied.first, contains('Lübeck'));
        expect(copied.last, contains('Charmantes Einfamilienhaus'));
        expect(copied.last, isNot(contains('Zu teuer')));
        s.planner.save();
      });
    }
  }

  testWidgets('says so when the share menu does not open', (tester) async {
    const menu = MethodChannel('homesweethome/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(menu, (call) async => call.method == 'share' ? throw PlatformException(code: 'error') : null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(menu, null));
    final s = services(Lang.de, full: true);
    await open(tester, s);
    await tester.tap(find.byIcon(Icons.home_work_outlined));
    await tester.pumpAndSettle();
    await reach(tester, find.text('Mit KI suchen'));
    await tester.tap(find.text('Mit KI suchen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teilen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Teilen klappt hier nicht'), findsOneWidget);
    s.planner.save();
  });

  testWidgets('current interest is taken over', (tester) async {
    final s = services(Lang.de, full: true);
    await open(tester, s);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.account_balance_outlined)));
    await tester.pumpAndSettle();
    final button = find.text('Mit aktuellen Zinsen rechnen');
    await reach(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(s.planner.plan.interest, s.interest.forPlan(s.planner.plan));
    expect(find.text('Eure Rechnung nutzt diese Zinsen.'), findsOneWidget);
    s.planner.save();
  });

  for (final lang in Lang.values) {
    for (final (name, size, text) in [('a small phone', const Size(320, 640), 1.0), ('large letters', const Size(360, 740), 1.6)]) {
      testWidgets('the viewing checklist fits on $name, ${lang.name}', (tester) async {
        final s = services(lang, full: true), t = Texts(lang);
        await open(tester, s, size: size, text: text);
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.lightbulb_outline)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(t('Checkliste für die Besichtigung', 'Checklist for the viewing')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(t('Ganze Liste', 'Whole list')));
        await tester.pumpAndSettle();
        for (var i = 0; i < 30; i++) {
          await tester.drag(find.byType(ListView).hitTestable().first, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        expect(find.text(t('Bleirohre: Verbraucherzentrale', 'Lead pipes: Verbraucherzentrale')).hitTestable(), findsOneWidget); // the end
        s.planner.save();
      });
    }
  }

  for (final lang in Lang.values) {
    for (final (name, size, text) in [('a small phone', const Size(320, 640), 1.0), ('large letters', const Size(360, 740), 1.6)]) {
      testWidgets('the page about ground leases fits on $name, ${lang.name}', (tester) async {
        final s = services(lang, full: true), t = Texts(lang);
        await open(tester, s, size: size, text: text);
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.lightbulb_outline)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(t('Erbbaurecht (Erbpacht)', 'Ground lease (Erbbaurecht)')));
        await tester.pumpAndSettle();
        await reach(tester, find.text(t('Umfrage 2022: Heimfall', 'Survey 2022: Heimfall')));
        await scrollThrough(tester);
        expect(find.text(t('Umfrage 2022: Heimfall', 'Survey 2022: Heimfall')).hitTestable(), findsOneWidget); // the end
        s.planner.save();
      });
    }
  }

  testWidgets('from the ground lease straight to the expenses', (tester) async {
    final s = services(Lang.de, full: true);
    await open(tester, s);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.lightbulb_outline)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erbbaurecht (Erbpacht)'));
    await tester.pumpAndSettle();
    final button = find.text('Zu euren Ausgaben');
    await reach(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(PlanStep.expenses.title(const Texts(Lang.de))).hitTestable(), findsOneWidget);
    expect(find.text('Wohnungsmiete inkl. Nebenkosten').hitTestable(), findsOneWidget);
    s.planner.save();
  });

  testWidgets('points of the checklist are ticked for one house', (tester) async {
    final s = services(Lang.de, full: true);
    await open(tester, s);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(Icons.lightbulb_outline)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checkliste für die Besichtigung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allgemein'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zu teuer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(s.planner.viewed, {2: {'flood'}});
    expect(find.textContaining('1 von '), findsOneWidget);
    final clear = find.text('Alle Häkchen löschen');
    await reach(tester, clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(s.planner.viewed, isEmpty);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(s.planner.viewed, {2: {'flood'}});
    s.planner.save();
  });

  testWidgets('back leads to the first tab', (tester) async {
    final s = services(Lang.en);
    await open(tester, s);
    await tester.tap(find.byIcon(Icons.lightbulb_outline));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Your house may cost this much'), findsOneWidget);
  });
}
