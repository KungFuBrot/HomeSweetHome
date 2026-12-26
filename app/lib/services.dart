/// Everything the pages need, handed down from main().
library;

import 'package:material_ui/material_ui.dart';

import 'banks.dart';
import 'interest.dart';
import 'planner.dart';
import 'spot_sheet.dart';
import 'spots.dart';

class Services {
  Services({required this.planner, required this.interest, required this.towns, required this.locate, Future<Banks> Function()? banks}) : _loadBanks = banks ?? Banks.load;

  final Planner planner;
  final InterestRates interest;
  final Towns towns;
  final Locate locate;
  final Future<Banks> Function() _loadBanks;

  /// Read once, when first needed.
  late final Future<Banks> banks = _loadBanks();

  Future<void> changeSpot(BuildContext context) async {
    final spot = await chooseSpot(context, towns: towns, locate: locate);
    if (spot != null) planner.set(() => planner.spot = spot);
  }
}
