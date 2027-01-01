import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homesweethome/banks.dart';
import 'package:homesweethome/houses.dart';
import 'package:homesweethome/interest.dart';
import 'package:homesweethome/lease_page.dart';
import 'package:homesweethome/lenders.dart';
import 'package:homesweethome/loan_page.dart';
import 'package:homesweethome/offers.dart';
import 'package:homesweethome/plan.dart';
import 'package:homesweethome/planner.dart';
import 'package:homesweethome/portals.dart';
import 'package:homesweethome/prompt_page.dart';
import 'package:homesweethome/spots.dart';
import 'package:homesweethome/store.dart';
import 'package:homesweethome/texts.dart';
import 'package:homesweethome/viewing.dart';
import 'package:homesweethome/what_if.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const de = Texts(Lang.de);
const luebeck = Spot('Lübeck', 53.8689, 10.6873, state: 'SH');

Planner planner([Store? store]) => Planner(store: store ?? MemoryStore(), textsFor: (lang) => Texts(lang ?? Lang.de));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Towns towns;
  setUpAll(() async => towns = await Towns.load());

  test('the viewing checklist is the same in both languages, and its short form is short', () {
    List<ViewingPoint> points(Lang lang) => [for (final part in viewingList(Texts(lang))) ...part.points];
    final german = points(Lang.de), english = points(Lang.en);
    expect({for (final p in german) p.id}.length, german.length);
    expect([for (final p in english) (p.id, p.important)], [for (final p in german) (p.id, p.important)]);
    expect(german.where((p) => p.important).length, inInclusiveRange(8, 15));
  });

  group('ground lease', () {
    test('the example adds up month by month', () {
      const e = LeaseExample();
      expect((e.rent.round(), e.instalment.round()), (283, 525));
      var debt = e.plot, months = 0;
      while (debt > 0) {
        debt += debt * e.interest / 1200 - e.instalment;
        months++;
      }
      expect(e.loanYears * 12, closeTo(months, 1));
      var years = 0, leased = 0.0, rent = e.rent * 12;
      while (leased < e.loanPaid) {
        leased += rent;
        rent *= 1 + e.rise / 100;
        years++;
      }
      expect(e.evenAfter, inInclusiveRange(years - 1, years));
      expect(e.rentPaid(e.evenAfter), closeTo(e.loanPaid, 1));
      expect(e.evenAfter, greaterThan(e.loanYears)); // else the text next to it would be wrong
    });

    test('the interest it names is still about what banks charge', () async {
      final rates = InterestRates(client: MockClient((_) async => http.Response('', 503)));
      await rates.load();
      expect(usualLoanInterest, closeTo(rates.latest(Fixed.overTen), 0.5));
      expect(usualGroundRent, lessThan(usualLoanInterest));
    });
  });

  group('advert', () {
    test('of a portal, copied as a whole', () {
      final h = readAdvert('''
Charmantes Einfamilienhaus mit großem Garten
Hauptstraße 5, 23617 Stockelsdorf
298.000 € Kaufpreis
2.734 €/m²
109 m² Wohnfläche
4 Zimmer
Grundstück: 1.250 m²
Baujahr 1964
Energieeffizienzklasse H
Käuferprovision 3,57 % inkl. MwSt.
https://www.immobilienscout24.de/expose/123456789.
''', towns, id: 1);
      expect(h.name, 'Charmantes Einfamilienhaus mit großem Garten');
      expect((h.price, h.area, h.plot, h.rooms, h.year, h.energy, h.agent), (298000, 109, 1250, 4, 1964, 'H', 3.57));
      expect(h.spot?.name, 'Stockelsdorf');
      expect(h.spot?.state, 'SH');
      expect(h.link, 'https://www.immobilienscout24.de/expose/123456789');
      expect(h.oldHouseLoan, isTrue);
    });

    test('written differently', () {
      final h = readAdvert('Reihenhaus von privat, provisionsfrei\nPreis: 185000 EUR\nWohnfläche ca. 96,5 qm, 5-Zimmer, 340 m² Grundstück\n23966 Wismar', towns, id: 2);
      expect((h.price, h.area, h.plot, h.rooms, h.agent), (185000, 96.5, 340, 5, 0));
      expect(h.spot?.name, 'Wismar');
    });

    test('takes the price, not the price per square metre or a rent', () {
      expect(readAdvert('3.100 €/m², Miete 1.200 €, Kaufpreis 1.250.000,00 €', towns, id: 3).price, 1250000);
      expect(readAdvert('Schönes Haus, Preis auf Anfrage, Tel. 0451 123456', towns, id: 4).price, 0);
    });

    test('nothing useful gives an empty house, and long nonsense takes no time', () {
      expect(readAdvert('', towns, id: 5).name, '');
      final watch = Stopwatch()..start();
      readAdvert('1 000 000 ' * 2000, towns, id: 6);
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });
  });

  group('house', () {
    final plan = Plan.example(de, year: 2026);

    test('fits, fits barely, or not at all', () {
      final prices = [for (final s in calculate(plan).scenarios) s.price];
      House at(double price) => House(id: 1, price: price, area: plan.area);
      expect(HouseCheck(at(prices[0] - 1000), plan).risk, 0);
      expect(HouseCheck(at(prices[1] - 1000), plan).risk, 1);
      expect(HouseCheck(at(prices[2] - 1000), plan).risk, 2);
      final tooMuch = HouseCheck(at(prices[2] + 50000), plan);
      expect(tooMuch.risk, isNull);
      expect(tooMuch.missing, closeTo(50000, 1));
    });

    test('size, state, agent and renovation change the limit', () {
      double limit(House h) => HouseCheck(h, plan).limits[1];
      final normal = limit(House(id: 1, price: 1, area: 120));
      expect(limit(House(id: 1, price: 1, area: 200)), lessThan(normal));
      expect(limit(House(id: 1, price: 1, area: 120, agent: 0)), greaterThan(normal));
      expect(limit(House(id: 1, price: 1, area: 120, renovation: 30000)), lessThan(normal));
      expect(limit(House(id: 1, price: 1, area: 120, spot: const Spot('Passau', 48.57, 13.46, state: 'BY'))), greaterThan(normal));
    });

    test('survives storing', () {
      final h = House(id: 7, name: 'Haus', price: 250000, area: 110, energy: 'G', agent: 0, link: 'https://example.org', spot: luebeck);
      expect(jsonEncode(h.copy().toJson()), jsonEncode(h.toJson()));
      expect(House.fromJson({'name': 'ohne Nummer'}), isNull);
      expect(House.fromJson({'id': 1, 'price': 'viel', 'energy': 'Z', 'spot': {'lat': 999}})!.toJson()['price'], 0);
    });
  });

  test('portals get place, radius, price and size, and nothing else', () {
    const wanted = Wanted(spot: luebeck, radius: 20, maxPrice: 337476, maxPriceWithoutAgent: 361234, minArea: 100, minRooms: 4);
    final links = {for (final p in portals) p.name: p.address(wanted)};
    expect(links['ImmoScout24'], contains('geocoordinates=53.8689;10.6873;20.0&price=-337000.0&livingspace=100.0-&numberofrooms=4.0-'));
    expect(links['Kleinanzeigen'], contains('categoryId=208&locationStr=L%C3%BCbeck&radius=20&maxPrice=337000'));
    expect(links['ohne-makler.net'], endsWith('haus-kaufen/schleswig-holstein/?price_max=361000&area_min=100'));
    expect(links['Sparkassen-Immobilien'], contains('perimeter=20'));
    for (final link in [...links.values, for (final s in swaps) s.address(wanted), auctions]) {
      expect(Uri.tryParse(link)?.scheme, 'https', reason: link);
    }
  });

  group('interest', () {
    const table = '\ufeffDATAFLOW;BBK_BS_MATURITY_ORIG;TIME_PERIOD;OBS_VALUE;OBS_STATUS\nX;O;2026-10;4.03;P\nX;P;2026-10;4.30;P\nX;I;2026-10;4.34;\nX;F;2026-10;4.70;\nX;P;2026-09;NaN;\n\n';

    test('the table of the Bundesbank is read', () {
      final series = InterestRates.read(table);
      expect(series[Fixed.upToTen], {'2026-10': 4.03});
      expect(series[Fixed.overTen], {'2026-10': 4.30});
      expect(() => InterestRates.read('<html>'), throwsFormatException);
    });

    test('without internet the included values are used', () async {
      final rates = InterestRates(client: MockClient((_) async => http.Response('', 503)));
      await rates.load();
      expect(rates.ready, isTrue);
      expect(rates.latest(Fixed.overTen), inInclusiveRange(0.5, 12));
    });

    test('are turned into rates for the plan', () async {
      expect(nominal(4.3), closeTo(4.217, 0.001));
      final rates = InterestRates(client: MockClient((_) async => throw const SocketException('offline')));
      await rates.load();
      final plan = Plan.example(de), proposed = rates.forPlan(plan);
      expect(proposed[0], closeTo(nominal(rates.latest(Fixed.overTen)), 0.006)); // fixed for 15 years
      expect(proposed[2] - proposed[1], closeTo(InterestRates.highLoanExtra, 0.011)); // hardly any own money
    });
  });

  group('offers', () {
    test('cost and effective interest', () {
      final o = Offer(id: 1, loan: 300000, interest: 4, fixedYears: 10, repayment: 2);
      expect(o.monthly, closeTo(1500, 0.01));
      expect(o.debtAfter, closeTo(226375, 5));
      expect(o.interestPaid, closeTo(1500 * 120 - (300000 - o.debtAfter), 0.01));
      expect(o.effective, closeTo(0.040742, 0.00001));
      expect((o.copy()..fees = 3000).effective, greaterThan(o.effective + 0.001));
    });

    test('that are paid off early, or incomplete, do no harm', () {
      final short = Offer(id: 1, loan: 10000, interest: 3, fixedYears: 10, repayment: 50);
      expect(short.debtAfter, 0);
      expect(short.cost, inInclusiveRange(0, 1000));
      expect(Offer(id: 2).effective, 0);
      expect(Offer.fromJson({'id': 3, 'interest': 'x', 'lender': 5})!.complete, isFalse);
    });

    test('are only compared under the same conditions', () {
      final a = Offer(id: 1, loan: 300000, interest: 4), b = Offer(id: 2, loan: 300000, interest: 3.9);
      expect(a.comparableTo(b), isTrue);
      expect(a.comparableTo(b..fixedYears = 15), isFalse);
    });
  });

  test('banks nearby: each only once, nearest first', () {
    final banks = Banks.fromJson(jsonDecode(File('assets/banks.json').readAsStringSync()) as Json);
    final near = banks.near(luebeck, 10);
    expect(near.map((b) => b.name), containsAll(['Sparkasse zu Lübeck', 'Commerzbank']));
    expect(near.map((b) => b.name).toSet().length, near.length);
    for (var i = 1; i < near.length; i++) {
      expect(near[i].km, greaterThanOrEqualTo(near[i - 1].km));
    }
    expect(near.last.km, lessThanOrEqualTo(10));
    expect(near.every((b) => Uri.parse(b.link).scheme == 'https'), isTrue);
  });

  test('every state has its development bank', () => expect(stateBanks.keys.toSet(), stateNames.keys.toSet()));

  test('postal codes lead to the town', () {
    expect(towns.withCode('23568')?.name, 'Lübeck');
    expect(towns.search('23966').first.name, 'Wismar');
  });

  group('planner', () {
    test('keeps everything and starts where it was left', () {
      final store = MemoryStore();
      planner(store)
        ..edit((p) => p.income.first.amount = 5000)
        ..set(() {})
        ..spot = luebeck
        ..houses.add(House(id: 1, name: 'Haus', price: 200000))
        ..offers.add(Offer(id: 2, lender: 'Bank'))
        ..save();
      final again = planner(store);
      expect(again.example, isFalse);
      expect(again.plan.income.first.amount, 5000);
      expect(again.spot?.name, 'Lübeck');
      expect(again.houses.single.name, 'Haus');
      expect(again.offers.single.lender, 'Bank');
      expect(again.newId(), 3);
    });

    test('every house keeps its own ticks of the viewing checklist', () {
      final store = MemoryStore();
      planner(store)
        ..houses.addAll([House(id: 1, name: 'A'), House(id: 2, name: 'B')])
        ..tick(1, 'damp', true)
        ..tick(1, 'roof', true)
        ..tick(1, 'roof', false)
        ..tick(noHouse, 'tools', true)
        ..tick(2, 'lead', true)
        ..save();
      final again = planner(store);
      expect(again.viewed, {1: {'damp'}, noHouse: {'tools'}, 2: {'lead'}});
      again.houses.removeLast();
      expect(again.newId(), 3); // not 2, or the next house would start with these ticks
      again.save();
      expect(planner(store).viewed.keys, {1, noHouse});
      expect(planner(MemoryStore(again.backup().replaceFirst('"viewed": {', '"viewed": {"x": 1, "1": 5, "7": [],'))).viewed.keys, isNot(contains(7)));
    });

    test('starts anew when the saved file is damaged', () {
      for (final text in ['', '{', '[]', '{"plan": 5}']) {
        expect(planner(MemoryStore(text)).example, isTrue, reason: text);
      }
    });

    test('takes over the plan of the first version', () {
      final old = Plan.example(de, year: 2026)..income.first.amount = 6100;
      final p = planner(_OldBrowser(jsonEncode({...old.toJson(), 'ts': 1})));
      expect(p.example, isFalse);
      expect(p.plan.income.first.amount, 6100);
    });

    test('backups come back, others are refused', () {
      final a = planner()..edit((p) => p.area = 133);
      final b = planner();
      expect(b.restore(a.backup()), isTrue);
      expect(b.plan.area, 133);
      expect(b.restore('{"app":"hauskauf-planer","schema":2,"daten":${jsonEncode((Plan.example(de)..area = 99).toJson())}}'), isTrue);
      expect(b.plan.area, 99);
      for (final text in ['', 'Hallo', '{}', '[1]', '{"app":"homesweethome"}']) {
        expect(b.restore(text), isFalse, reason: text);
      }
      expect(b.plan.area, 99);
      a.save();
      b.save();
    });

    test('the search uses tax of the place and no fee where there is no agent', () {
      final p = planner()..spot = const Spot('Passau', 48.57, 13.46, state: 'BY');
      final w = p.wanted!;
      expect(w.maxPrice, greaterThan(p.chosen.price)); // 3.5 instead of 6.5 percent
      expect(w.maxPriceWithoutAgent, greaterThan(w.maxPrice));
      expect(p.plan.state, 'SH'); // the plan itself stays as it is
    });

    test('tips name real gains, and switches can be undone', () {
      for (final texts in [de, const Texts(Lang.en)]) {
        final p = planner(), tips = tipsFor(p, texts);
        expect(tips, isNotEmpty);
        expect(tips.last.last, isTrue); // cutting the reserve comes last, however much it brings
        expect(tips.every((x) => x.gain.isFinite && x.gain >= 0 && !x.text.contains('null') && !x.text.contains('NaN')), isTrue);
      }
      final plan = Plan.example(de, year: 2026), before = jsonEncode(plan.toJson());
      for (final w in whatIfs) {
        w.set(plan, true);
        expect(w.isOn(plan), isTrue);
        w.set(plan, false);
        expect(jsonEncode(plan.toJson()), before);
      }
    });
  });

  group('text for an AI', () {
    test('to search holds the same as a portal gets', () {
      const wanted = Wanted(spot: luebeck, radius: 20, maxPrice: 337476, maxPriceWithoutAgent: 361234, minArea: 100, minRooms: 4);
      final text = searchPrompt(wanted, de).replaceAll('\u00a0', ' ');
      for (final part in ['Lübeck, Schleswig-Holstein, Umkreis 20 km', 'höchstens 337.000 €', 'höchstens 361.000 €', 'mindestens 100 m²', 'Zimmer: mindestens 4']) {
        expect(text, contains(part));
      }
      final short = searchPrompt(const Wanted(spot: Spot('Berlin', 52.52, 13.4, state: 'BE'), radius: 10, maxPrice: 300000, maxPriceWithoutAgent: 300400), const Texts(Lang.en));
      expect(short, contains('Place: Berlin, within 10 km'));
      for (final part in ['at least', 'pays no agent']) {
        expect(short, isNot(contains(part)));
      }
    });

    test('to assess holds the house and its limit, and nothing private', () {
      final p = planner()
        ..edit((p) => p.persons.first.name = 'Erika Muster')
        ..minRooms = 4;
      final full = House(id: 1, name: 'Haus am See', price: 250000, area: 109, plot: 1250, rooms: 4.5, year: 1964, energy: 'H', agent: 0, renovation: 20000, link: 'https://example.org/1', note: 'Erbe von Oma', spot: luebeck);
      for (final basis in [1, ownInstalment]) {
        p.basis = basis;
        final text = ratingPrompt([full], p, de).replaceAll('\u00a0', ' ');
        final limit = de.money((p.limitFor(full) / 1000).floor() * 1000).replaceAll('\u00a0', ' ');
        for (final part in ['Haus am See', 'https://example.org/1', 'Kaufpreis: 250.000 €', 'Höchstpreis für dieses Haus: $limit', 'Lübeck', '109 m²', '1.250 m²', '4,5', '1964', 'Energieklasse: H', 'Käuferprovision: keine', '20.000 €', 'mindestens 4 Zimmer']) {
          expect(text, contains(part));
        }
        for (final part in ['Erika', 'Oma', '4.500', 'Ordne']) {
          expect(text, isNot(contains(part)));
        }
      }
      p.basis = 1;
      expect(p.limitFor(full), HouseCheck(full, p.plan).limits[1]);
      p.save();
    });

    test('to compare several houses leaves out what is unknown', () {
      final text = ratingPrompt([House(id: 1, name: 'A', price: 200000), House(id: 2, link: 'http://example.org')], planner(), const Texts(Lang.en));
      expect(text, contains('1. A\n- Price: €200,000'));
      expect(text, contains('2. House without a name\n- The most'));
      expect(text, contains('rank the houses'));
      for (final part in ['Year built', 'Energy class', 'http://', 'null', 'Plot']) {
        expect(text, isNot(contains(part)));
      }
    });
  });

  test('the enquiry for banks holds nothing private', () {
    final p = planner()..edit((p) => p.persons.first.name = 'Erika Muster');
    final text = enquiry(p.chosen, p.plan, de);
    expect(text, contains('Darlehen'));
    expect(text, isNot(contains('Erika')));
    expect(text, isNot(contains('4.500')));
    p.save();
  });
}

class _OldBrowser extends MemoryStore {
  _OldBrowser(this.old);
  final String old;

  @override
  String? readOld() => old;
}
