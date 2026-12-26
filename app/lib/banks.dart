/// Banks with a branch near a place, from OpenStreetMap; made by scripts/banks.py.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import 'spots.dart';

class Branch implements Located {
  const Branch(this.name, this.site, this.address, this.lat, this.lon, this.km);

  @override
  final String name;
  final String site, address;
  @override
  final double lat, lon;
  final double km;

  /// The bank's own website, or where its group lists all branches.
  String get link {
    if (site.isNotEmpty) return 'https://$site/';
    final low = name.toLowerCase();
    if (low.contains('sparkasse')) return 'https://www.sparkasse.de/';
    if (low.startsWith('sparda')) return 'https://www.sparda.de/';
    if (low.startsWith('psd')) return 'https://www.psd-bank.de/';
    return 'https://www.vr.de/';
  }
}

class Banks {
  Banks(this.day, this._names, this._branches);

  factory Banks.fromJson(Map<String, dynamic> j) => Banks(j['day'] as String, (j['banks'] as List).cast<List<dynamic>>(), (j['branches'] as List).cast<List<dynamic>>());

  static Future<Banks> load() async => Banks.fromJson(jsonDecode(await rootBundle.loadString('assets/banks.json')) as Map<String, dynamic>);

  final String day;
  final List<List<dynamic>> _names, _branches;

  /// The closest branch of every bank within [radius] kilometres, nearest first.
  List<Branch> near(Spot spot, int radius) {
    final best = <int, Branch>{};
    for (final b in _branches) {
      final lat = (b[1] as num).toDouble();
      if ((lat - spot.lat).abs() * 111.2 > radius) continue;
      final lon = (b[2] as num).toDouble(), km = spot.distanceTo(lat, lon), bank = b[0] as int;
      if (km > radius || (best[bank]?.km ?? double.infinity) <= km) continue;
      best[bank] = Branch(_names[bank][0] as String, _names[bank][1] as String, b[3] as String, lat, lon, km);
    }
    return best.values.toList()..sort((a, b) => a.km.compareTo(b.km));
  }
}
