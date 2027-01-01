/// Everything the family has entered, kept on the device only.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'houses.dart';
import 'offers.dart';
import 'plan.dart';
import 'portals.dart';
import 'spots.dart';
import 'store.dart';
import 'texts.dart';

/// Which limit counts: one of the three levels of risk, or the family's own instalment.
const ownInstalment = 3;

/// Ticks of the viewing checklist that belong to no saved house.
const noHouse = 0;

class Planner extends ChangeNotifier {
  Planner({required this._store, required this._textsFor}) {
    _load();
  }

  final Store _store;
  final Texts Function(Lang?) _textsFor;
  Timer? _saving;

  Lang? _lang;
  late Plan plan;
  late Result result;

  /// The plan still shows the invented family.
  bool example = true;

  Spot? spot;
  int radius = 20;

  /// Which limit the house search and the loan page use.
  int basis = 1;
  double minArea = 100;
  int minRooms = 0;

  List<House> houses = [];
  List<Offer> offers = [];

  /// Ticked points of the viewing checklist, for each house by its id.
  Map<int, Set<String>> viewed = {};

  Lang? get lang => _lang;
  Texts get texts => _textsFor(_lang);
  set lang(Lang? value) {
    _lang = value;
    if (example) _startAnew();
    _changed();
  }

  void _startAnew() {
    plan = Plan.example(texts);
    example = true;
    result = calculate(plan);
  }

  void _load() {
    try {
      final saved = _store.read();
      if (saved != null && _take(jsonDecode(saved))) return;
    } on Object catch (e) {
      debugPrint('saved plan: $e'); // damaged: start again
    }
    _startAnew();
    try {
      final old = _store.readOld();
      if (old != null) restore(old);
    } on Object catch (e) {
      debugPrint('plan of the first version: $e');
    }
  }

  bool _take(Object? j) {
    if (j is! Json || j['plan'] is! Json) return false;
    _lang = Lang.values.asNameMap()[j['lang']];
    plan = Plan.fromJson(j['plan'] as Json);
    example = j['example'] == true;
    spot = Spot.tryJson(j['spot']);
    radius = portalRadii.contains(j['radius']) ? j['radius'] as int : radius;
    basis = switch (j['basis']) {
      final int b when b >= 0 && b <= ownInstalment => b,
      _ => basis,
    };
    if (j['minArea'] case final num v when v.isFinite) minArea = v.toDouble().clamp(0, 1000);
    if (j['minRooms'] case final int v) minRooms = v.clamp(0, 20);
    houses = [for (final h in j['houses'] is List ? j['houses'] as List : const []) ?House.fromJson(h)];
    offers = [for (final o in j['offers'] is List ? j['offers'] as List : const []) ?Offer.fromJson(o)];
    final kept = {noHouse, for (final h in houses) h.id};
    viewed = {
      if (j['viewed'] case final Json all)
        for (final MapEntry(:key, :value) in all.entries)
          if (int.tryParse(key) case final id? when kept.contains(id) && value is List) id: {...value.whereType<String>()},
    };
    result = calculate(plan);
    return true;
  }

  Json _toJson() => {
    'app': 'homesweethome', 'lang': ?_lang?.name, 'example': example, 'plan': plan.toJson(), 'spot': ?spot?.toJson(), 'radius': radius, 'basis': basis, 'minArea': minArea, 'minRooms': minRooms, //
    'houses': [for (final h in houses) h.toJson()], 'offers': [for (final o in offers) o.toJson()],
    'viewed': {for (final MapEntry(:key, :value) in viewed.entries) if (value.isNotEmpty) '$key': [...value]},
  };

  // ---------------------------------------------------------------- changes

  /// Changes the plan and calculates again.
  void edit(void Function(Plan plan) change) {
    change(plan);
    example = false;
    result = calculate(plan);
    _changed();
  }

  /// Changes anything else.
  void set(void Function() change) {
    change();
    _changed();
  }

  /// Ticks a point of the viewing checklist, or takes the tick away.
  void tick(int house, String point, bool on) => set(() {
    final ticks = viewed.putIfAbsent(house, () => {});
    on ? ticks.add(point) : ticks.remove(point);
  });

  void reset() {
    _startAnew();
    _changed();
  }

  void _changed() {
    notifyListeners();
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 400), save); // a slider changes many times a second
  }

  void save() {
    _saving?.cancel();
    _saving = null;
    try {
      _store.write(jsonEncode(_toJson()));
    } on Object catch (e) {
      debugPrint('saving: $e');
    }
  }

  @override
  void dispose() {
    if (_saving != null) save();
    super.dispose();
  }

  /// Also skips deleted houses that still have ticks, so that a new house does not take them over.
  int newId() => [0, ...houses.map((h) => h.id), ...offers.map((o) => o.id), ...viewed.keys].reduce(max) + 1;

  // ---------------------------------------------------------------- limits

  Scenario scenarioOf(int basis) => basis == ownInstalment ? result.own : result.scenarios[basis];
  Scenario get chosen => scenarioOf(basis);

  /// The highest price with other conditions, at the chosen level of risk.
  double priceWith(void Function(Plan plan) change) {
    final other = plan.copy();
    change(other);
    return _limit(other);
  }

  /// The highest price for a house like this one, at the chosen level of risk.
  double limitFor(House house) => _limit(house.applyTo(plan));

  double _limit(Plan plan) {
    final r = calculate(plan);
    return (basis == ownInstalment ? r.own : r.scenarios[basis]).price;
  }

  Wanted? get wanted => spot == null
      ? null
      : Wanted(
          spot: spot!,
          radius: radius,
          maxPrice: priceWith((p) => _in(p, spot!.state)),
          maxPriceWithoutAgent: priceWith((p) => _in(p..agent = 0, spot!.state)),
          minArea: minArea,
          minRooms: minRooms,
        );

  static void _in(Plan p, String state) {
    if (state == p.state) return; // keeps a tax the family has changed by hand
    p
      ..state = state
      ..tax = transferTax[state] ?? p.tax;
  }

  // ---------------------------------------------------------------- backup

  String backup() => const JsonEncoder.withIndent(' ').convert(_toJson());

  /// Takes over a backup of this app or of the first version. Returns false if the text is neither.
  bool restore(String text) {
    final Object? j;
    try {
      j = jsonDecode(text.trim());
    } on FormatException {
      return false;
    }
    if (j is! Json) return false;
    if (j['app'] == 'homesweethome') {
      final before = _lang;
      if (!_take(j)) return false;
      _lang = before;
    } else {
      final old = j['daten'] is Json ? j['daten'] as Json : j;
      if (old['income'] is! List || old['sz'] is! Json) return false;
      plan = Plan.fromJson(old);
      example = false;
      result = calculate(plan);
    }
    _changed();
    return true;
  }
}
