/// Houses the family has found, and whether they fit the plan.
library;

import 'dart:math';

import 'plan.dart';
import 'spots.dart';

const energyClasses = ['A+', 'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];

class House {
  House({required this.id, this.name = '', this.price = 0, this.area = 0, this.plot = 0, this.rooms = 0, this.year = 0, this.energy = '', this.agent, this.renovation = 0, this.link = '', this.note = '', this.spot});

  final int id;
  String name, energy, link, note;

  /// Euros, square metres and number; 0 for unknown.
  double price, area, plot, rooms;
  int year;

  /// Share of the buyer in percent; null: as in the plan.
  double? agent;

  /// What has to be put into the house right after the purchase.
  double renovation;
  Spot? spot;

  double get perSquareMetre => area > 0 ? price / area : 0;

  /// Old houses in these classes can get the loan "Jung kauft Alt".
  bool get oldHouseLoan => const ['F', 'G', 'H'].contains(energy);

  Json toJson() => {
    'id': id, 'name': name, 'price': price, 'area': area, 'plot': plot, 'rooms': rooms, 'year': year, 'energy': energy, 'agent': ?agent, 'renovation': renovation, 'link': link, 'note': note, //
    if (spot != null) 'spot': spot!.toJson(),
  };

  /// Null for something that is no house at all, for instance in a damaged backup.
  static House? fromJson(Object? j) {
    if (j is! Json || j['id'] is! int) return null;
    double number(String key, double high) => switch (j[key]) {
      final num v when v.isFinite => v.toDouble().clamp(0, high),
      _ => 0,
    };
    String text(String key, int most) => switch (j[key]) {
      final String s => s.length > most ? s.substring(0, most) : s,
      _ => '',
    };
    return House(
      id: j['id'] as int,
      name: text('name', 160),
      price: number('price', 1e8),
      area: number('area', 5000),
      plot: number('plot', 1e6),
      rooms: number('rooms', 99),
      year: number('year', 2100).round(),
      energy: energyClasses.contains(j['energy']) ? j['energy'] as String : '',
      agent: j['agent'] == null ? null : number('agent', 10),
      renovation: number('renovation', 1e7),
      link: text('link', 600),
      note: text('note', 2000),
      spot: Spot.tryJson(j['spot']),
    );
  }

  House copy() => House.fromJson(toJson())!;

  /// The plan with what is special about this house.
  Plan applyTo(Plan plan) {
    final p = plan.copy();
    if (area > 0) p.area = area;
    if (transferTax[spot?.state] case final tax? when spot!.state != plan.state) {
      p.state = spot!.state;
      p.tax = tax;
    }
    p.agent = agent ?? plan.agent;
    p.moving = [for (final m in plan.moving) m + renovation];
    return p;
  }
}

/// What the plan says about a house.
class HouseCheck {
  HouseCheck(House house, Plan plan) : _plan = house.applyTo(plan) {
    final result = calculate(_plan);
    limits = [for (final s in result.scenarios) s.price];
    risk = house.price > 0 ? result.riskOf(house.price) : null;
    basics = result.basics;
    at = [for (var k = 0; k < risks; k++) financing(_plan, k, house.price)];
    missing = max(0, house.price - limits.reduce(max));
  }

  final Plan _plan;
  late final Basics basics;

  /// The highest price at each level of risk, for a house of this size in this place.
  late final List<double> limits;

  /// The lowest level of risk at which it fits; null: too expensive.
  late final int? risk;

  /// Euros above the highest limit.
  late final double missing;

  /// The financing of exactly this house at each level of risk.
  late final List<Scenario> at;

  double get extraPercent => _plan.extraPercent;
}

/// Reads what it can from the text of an advert that somebody copied or shared. Only fills what is stated clearly.
House readAdvert(String text, Towns towns, {required int id}) {
  final house = House(id: id);
  final flat = text.replaceAll('\u00a0', ' ').replaceAll('\u202f', ' ');
  double number(String s) => double.tryParse(s.replaceAll(RegExp(r'[. ]'), '').replaceAll(',', '.')) ?? 0;
  double first(List<RegExp> patterns, bool Function(double) fits) {
    for (final pattern in patterns) {
      for (final m in pattern.allMatches(flat)) {
        final value = number(m[1]!);
        if (fits(value)) return value;
      }
    }
    return 0;
  }

  const amount = r'(\d{1,3}(?:[. ]\d{3})+|\d{5,8})(?:,\d{2}|,-+)?\s*(?:€|EUR\b|Euro\b)(?!\s*(?:/|pro|je)\s*(?:m|qm))';
  bool isPrice(double v) => v >= 10000 && v < 2e7;
  house.price = first([RegExp('(?:Kaufpreis|Preis)[^\\d€]{0,30}$amount', caseSensitive: false), RegExp(amount, caseSensitive: false)], isPrice);

  const size = r'(\d{1,3}(?:[. ]\d{3})*(?:,\d{1,2})?|\d{2,5}(?:,\d{1,2})?)';
  const metres = r'\s*(?:m²|m2|qm)';
  house.area = first([
    RegExp('Wohnfl(?:ä|ae)che[^\\d]{0,25}$size$metres', caseSensitive: false),
    RegExp('$size$metres[ ,]*(?:Wohnfl|Wfl)', caseSensitive: false),
    RegExp('$size$metres(?!\\s*(?:Grund|gro(?:ß|ss)es Grund))', caseSensitive: false),
  ], (v) => v >= 25 && v <= 900);
  house.plot = first([RegExp('Grundst(?:ü|ue)ck[^\\d]{0,30}$size$metres', caseSensitive: false), RegExp('$size$metres[ ,]*(?:gro(?:ß|ss)es )?Grund', caseSensitive: false)], (v) => v >= 40 && v <= 200000);
  house.rooms = first([RegExp(r'(\d{1,2}(?:,5)?)\s*(?:-\s*)?(?:Zimmer|Zi\b)', caseSensitive: false), RegExp(r'Zimmer(?:anzahl)?[^\d]{0,12}(\d{1,2}(?:,5)?)\b', caseSensitive: false)], (v) => v >= 1 && v <= 30);
  house.year = int.tryParse(RegExp(r'Baujahr[^\d]{0,15}(1[4-9]\d\d|20\d\d)\b', caseSensitive: false).firstMatch(flat)?[1] ?? '') ?? 0;
  house.energy = RegExp(r'(?:effizienzklasse|energieklasse)[^A-Za-z]{0,12}([A-H]\+?)(?![A-Za-z])', caseSensitive: false).firstMatch(flat)?[1]?.toUpperCase() ?? '';
  if (!energyClasses.contains(house.energy)) house.energy = '';

  if (RegExp(r'provisionsfrei|keine (?:K(?:ä|ae)ufer)?provision|ohne makler|von privat', caseSensitive: false).hasMatch(flat)) {
    house.agent = 0;
  } else if (RegExp(r'(?:Provision|Courtage)[^\d%]{0,60}(\d(?:[,.]\d{1,3})?)\s*%', caseSensitive: false).firstMatch(flat)?[1] case final fee?) {
    house.agent = double.parse(fee.replaceAll(',', '.'));
  }

  final link = RegExp(r'https://[^\s<>"]+').firstMatch(flat)?[0] ?? '';
  house.link = link.replaceFirst(RegExp(r'[).,;]+$'), '');
  for (final m in RegExp(r'(?<!\d)(\d{5})\s+[A-ZÄÖÜ]').allMatches(flat)) {
    final town = towns.withCode(m[1]!);
    if (town == null) continue;
    house.spot = town.spot;
    break;
  }
  final lines = flat.split('\n').map((l) => l.replaceAll(RegExp(r'https?://\S+'), '').trim()).where((l) => l.length > 7 && RegExp('[A-Za-zäöü]{4}').hasMatch(l));
  if (lines.isNotEmpty) house.name = lines.first.length > 90 ? '${lines.first.substring(0, 88)} …' : lines.first;
  return house;
}
