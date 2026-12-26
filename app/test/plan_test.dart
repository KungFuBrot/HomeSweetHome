import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:homesweethome/plan.dart';
import 'package:homesweethome/texts.dart';

void main() {
  final cases = (jsonDecode(File('test/fixtures/plans.json').readAsStringSync()) as List).cast<Json>();

  void same(Object? expected, double actual, String what) {
    if (expected == 'inf') return expect(actual, double.infinity, reason: what);
    final wanted = (expected as num).toDouble();
    expect(actual, closeTo(wanted, 1e-5 + wanted.abs() * 1e-9), reason: what);
  }

  void compare(Json old, Scenario s, String where) {
    final values = <String, double>{
      'eink': s.income, 'rateMax': s.maxRate, 'rate': s.rate, 'annuPct': s.annuity, 'darlehenMax': s.maxLoan, 'kfwMax': s.maxKfw, 'vermAnr': s.assets, 'notgroschen': s.reserve, 'ek': s.capital,
      'preisA': s.priceFromRate, 'preisB': s.priceFromCapital, 'preis': s.price, 'ekFehlt': s.capitalMissing, 'preisMitEk': s.priceWithCapital, 'nk': s.extras, 'gesamt': s.total,
      'ekEingesetzt': s.capitalUsed, 'darlehen': s.loan, 'kfw': s.kfw, 'rateEff': s.monthly, 'iBlend': s.mixedInterest, 'beleihung': s.loanToPrice, 'wohnNeu': s.housing, 'rest': s.debtAfterFixed,
      'laufzeitJ': s.years, 'rate2': s.laterRate, 'stressDelta': s.laterExtra, 'fehlbetrag': s.shortfall, 'reicht': s.monthsCovered, 'restRente': s.debtAtRetirement, 'rateNoetig': s.rateNeeded,
      'tilgNoetig': s.yearlyRepaymentNeeded, 'jahrFertig': s.yearDone, 'alterEnde': s.ageDone, //
    };
    for (final MapEntry(:key, :value) in values.entries) {
      same(old[key], value, '$where $key');
    }
    expect(s.doneBeforeRetirement, old['fertigVorRente'], reason: '$where fertigVorRente');
  }

  test('comes to the same numbers as the first version of the planner', () {
    expect(cases.length, greaterThan(30));
    for (final (n, c) in cases.indexed) {
      final result = calculate(Plan.fromJson(c['plan'] as Json));
      final basics = c['basics'] as Json;
      same(basics['leben'], result.basics.living, '$n leben');
      same(basics['entfaellt'], result.basics.ending, '$n entfaellt');
      same(basics['einkVoll'], result.basics.allIncome, '$n einkVoll');
      same(basics['bisRente'], result.basics.yearsToRetirement, '$n bisRente');
      for (var k = 0; k < risks; k++) {
        compare((c['scenarios'] as List)[k] as Json, result.scenarios[k], '$n/$k');
      }
      final own = c['own'] as Json;
      compare(own, result.own, '$n/own');
      same(own['uebrig'], result.ownLeft, '$n uebrig');
      same(own['ueberRate'], result.ownAboveLimit, '$n ueberRate');
    }
  });

  test('the example family of the app is the one of the first version', () {
    final mine = Plan.example(const Texts(Lang.de), year: 2026);
    final prices = [for (final s in calculate(mine).scenarios) s.price];
    final old = [for (final s in cases.first['scenarios'] as List) ((s as Json)['preis'] as num).toDouble()];
    for (var k = 0; k < risks; k++) {
      expect(prices[k], closeTo(old[k], 0.01));
    }
  });

  test('a plan survives storing, and nonsense in a backup does no harm', () {
    final plan = Plan.example(const Texts(Lang.en), year: 2026)..state = 'BY';
    expect(jsonEncode(plan.copy().toJson()), jsonEncode(plan.toJson()));

    final odd = Plan.fromJson({'land': 'XX', 'grest': 'viel', 'flaeche': -4, 'personen': 7, 'income': [null, 'x', {'name': 5, 'betrag': double.nan, 'w': [1, 2]}], 'sz': {'zins': [1, 2], 'quote': [500, 35, 40]}, 'custom': {'basis': 9}});
    expect(odd.state, 'SH');
    expect(odd.area, 0);
    expect(odd.income.single.amount, 0);
    expect(odd.interest, [4.7, 4.5, 4.9]);
    expect(odd.share, [100, 35, 40]);
    expect(odd.ownBasis, 2);
    expect(calculate(odd).scenarios.every((s) => s.price == 0), isTrue);
  });

  test('a house at the highest price has the same financing as the limit itself', () {
    final plan = Plan.example(const Texts(Lang.de), year: 2026);
    for (var k = 0; k < risks; k++) {
      final limit = calculate(plan).scenarios[k], house = financing(plan, k, limit.price);
      expect(house.loan, closeTo(limit.loan, 1));
      expect(house.monthly, closeTo(limit.monthly, 0.1));
    }
  });

  test('transfer tax is known for every state', () => expect(transferTax.keys.toSet(), stateNames.keys.toSet()));

  test('numbers are read the way people type them', () {
    const de = Texts(Lang.de), en = Texts(Lang.en);
    expect([for (final s in ['298.000 €', '1.234,5', '4.5', '4,5', '', 'abc', '3,57 %']) de.parse(s)], [298000, 1234.5, 4.5, 4.5, null, null, 3.57]);
    expect([for (final s in ['€298,000', '1,234.5', '4.5']) en.parse(s)], [298000, 1234.5, 4.5]);
    expect(de.money(298000.4), '298.000\u00a0€');
    expect(de.money(-0.2), '0\u00a0€');
    expect(en.money(-1500), '−€1,500');
    expect([de.short(3), de.short(3.57), de.short(1200), en.short(0.5)], ['3', '3,57', '1.200', '0.5']);
  });
}
