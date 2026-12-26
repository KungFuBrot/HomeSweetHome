/// What banks in Germany currently charge for new house loans: the averages of the Bundesbank, month by month.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'plan.dart';

/// How long the interest is fixed. The letters are those of the Bundesbank.
enum Fixed {
  variable('F'),
  upToFive('I'),
  upToTen('O'),
  overTen('P');

  const Fixed(this.letter);
  final String letter;

  static Fixed forYears(double years) => years > 10 ? overTen : (years > 5 ? upToTen : (years > 1 ? upToFive : variable));
}

/// The yearly interest that, charged month by month, gives an effective rate of [percent].
double nominal(double percent) => 1200 * (pow(1 + percent / 100, 1 / 12).toDouble() - 1);

class InterestRates extends ChangeNotifier {
  InterestRates({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  Map<Fixed, Map<String, double>> _series = const {};
  bool _asked = false;

  /// Months in order, "2026-10".
  List<String> months = const [];

  String get lastMonth => months.last;
  bool get ready => months.isNotEmpty;

  double? at(Fixed fixed, String month) => _series[fixed]?[month];
  double latest(Fixed fixed) => _series[fixed]![lastMonth]!;

  /// First what came with the app, then what the Bundesbank says today.
  Future<void> load() async {
    if (_asked) return;
    _asked = true;
    try {
      final json = jsonDecode(await rootBundle.loadString('assets/interest.json')) as Json;
      _take({for (final f in Fixed.values) f: (json[f.letter] as Json).map((k, v) => MapEntry(k, (v as num).toDouble()))});
    } on Object catch (e) {
      debugPrint('interest, included: $e');
    }
    try {
      final letters = Fixed.values.map((f) => f.letter).join('+');
      final answer = await _client
          .get(Uri.parse('https://api.statistiken.bundesbank.de/rest/data/BBIM1/M.DE.B.A2C.$letters.R.A.2250.EUR.N?startPeriod=2016-01&detail=dataonly'), headers: {'Accept': 'application/vnd.sdmx.data+csv;version=1.0.0'})
          .timeout(const Duration(seconds: 20));
      if (answer.statusCode == 200) _take(read(utf8.decode(answer.bodyBytes)));
    } on Object catch (e) {
      debugPrint('interest: $e'); // offline: the included values stay, with their month next to them
      _asked = false;
    }
  }

  void _take(Map<Fixed, Map<String, double>> series) {
    // Only months for which all four values are known, and never older ones than before.
    final common = series[Fixed.overTen]!.keys.where((m) => Fixed.values.every((f) => series[f]?[m] != null)).toList()..sort();
    if (common.length < 12 || ready && common.last.compareTo(lastMonth) < 0) return;
    _series = series;
    months = common;
    notifyListeners();
  }

  /// The table of the Bundesbank: one line per value, separated by semicolons.
  static Map<Fixed, Map<String, double>> read(String csv) {
    final lines = const LineSplitter().convert(csv.replaceFirst('\ufeff', ''));
    final head = lines.first.split(';');
    final letter = head.indexOf('BBK_BS_MATURITY_ORIG'), month = head.indexOf('TIME_PERIOD'), value = head.indexOf('OBS_VALUE');
    if (letter < 0 || month < 0 || value < 0) throw const FormatException('unknown columns');
    final result = {for (final f in Fixed.values) f: <String, double>{}};
    for (final line in lines.skip(1)) {
      final cells = line.split(';');
      if (cells.length <= value) continue;
      final fixed = Fixed.values.where((f) => f.letter == cells[letter]).firstOrNull, number = double.tryParse(cells[value]);
      if (fixed != null && number != null && number.isFinite && RegExp(r'^\d{4}-\d\d$').hasMatch(cells[month])) result[fixed]![cells[month]] = number;
    }
    return result;
  }

  /// Interest for the three levels of risk, in percent. Banks charge more if they finance nearly the whole price.
  List<double> forPlan(Plan plan) => [
    for (var k = 0; k < risks; k++) ((nominal(latest(Fixed.forYears(plan.fixedYears[k]))) + (plan.minCapital[k] < 10 ? highLoanExtra : 0)) * 100).round() / 100,
  ];

  /// The same surcharge as between the example values of the plan.
  static const highLoanExtra = 0.4;
}
