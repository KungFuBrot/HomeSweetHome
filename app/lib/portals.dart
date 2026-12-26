/// Searches on property portals with the family's own limits filled in.
///
/// None of the portals gives its adverts to other apps. So the app opens their own search.
/// The addresses were tried out on 26 December 2026.
library;

import 'spots.dart';
import 'texts.dart';

/// What to look for.
class Wanted {
  const Wanted({required this.spot, required this.radius, required this.maxPrice, this.maxPriceWithoutAgent = 0, this.minArea = 0, this.minRooms = 0});

  final Spot spot;
  final int radius;

  /// Without an agent the house itself may cost a little more.
  final double maxPrice, maxPriceWithoutAgent;
  final double minArea;
  final int minRooms;
}

class Portal {
  const Portal(this.name, this.about, this.address);

  final String name;

  /// What the search covers and what has to be set there by hand.
  final String Function(Texts t) about;
  final String Function(Wanted w) address;
}

/// Distances that every portal offers.
const portalRadii = [10, 20, 30, 50];

final portals = [
  Portal(
    'ImmoScout24',
    (t) => t('Das größte Portal, alle Filter gesetzt', 'The largest portal, all filters set'),
    (w) =>
        'https://www.immobilienscout24.de/Suche/radius/haus-kaufen?centerofsearchaddress=${_enc(w.spot.name)};;;;;&geocoordinates=${_deg(w.spot.lat)};${_deg(w.spot.lon)};${w.radius}.0'
        '&price=-${_round(w.maxPrice)}.0${w.minArea > 0 ? '&livingspace=${w.minArea.round()}.0-' : ''}${w.minRooms > 0 ? '&numberofrooms=${w.minRooms}.0-' : ''}',
  ),
  Portal(
    'Kleinanzeigen',
    (t) => t('Oft von privat; Ort, Umkreis und Preis gesetzt', 'Often private sellers; place, radius and price set'),
    (w) => 'https://www.kleinanzeigen.de/s-suchanfrage.html?keywords=&categoryId=208&locationStr=${_enc(w.spot.name)}&radius=${w.radius}&maxPrice=${_round(w.maxPrice)}',
  ),
  Portal(
    'ohne-makler.net',
    (t) => t('Ohne Provision, deshalb höhere Grenze; ganzes Bundesland', "No agent's fee, so a higher limit; the whole state"),
    (w) => 'https://www.ohne-makler.net/immobilien/haus-kaufen/${_states[w.spot.state] ?? ''}?price_max=${_round(w.maxPriceWithoutAgent > 0 ? w.maxPriceWithoutAgent : w.maxPrice)}${w.minArea > 0 ? '&area_min=${w.minArea.round()}' : ''}',
  ),
  Portal(
    'Sparkassen-Immobilien',
    (t) => t('Häuser der Sparkassen und Partner, alle Filter gesetzt', 'Houses of the savings banks and partners, all filters set'),
    (w) =>
        'https://immobilien.sparkasse.de/immobilien/treffer?estateTypeGroupingId=396&marketingType=buy&objectType=house&perimeter=${w.radius}&sortBy=default_asc&usageType=residential'
        '&maxPrice=${_round(w.maxPrice)}${w.minArea > 0 ? '&minLivingSpace=${w.minArea.round()}' : ''}&zipCityEstateId=${_deg(w.spot.lat)}%2F${_deg(w.spot.lon)}%2F0__${_enc(w.spot.name)}',
  ),
];

/// Swapping instead of buying: rented flats, and now and then a house for a house.
final swaps = [
  Portal(
    'Kleinanzeigen: Wohnungstausch',
    (t) => t('Tauschangebote in eurem Umkreis', 'Offers to swap within your radius'),
    (w) => 'https://www.kleinanzeigen.de/s-suchanfrage.html?keywords=wohnungstausch&categoryId=195&locationStr=${_enc(w.spot.name)}&radius=${w.radius}',
  ),
  Portal(
    'Kleinanzeigen: Haustausch',
    (t) => t('Haus gegen Haus oder Wohnung, selten', 'House for house or flat, rare'),
    (w) => 'https://www.kleinanzeigen.de/s-suchanfrage.html?keywords=haus+tausch&categoryId=195&locationStr=${_enc(w.spot.name)}&radius=${w.radius}',
  ),
  Portal('Tauschwohnung', (t) => t('Tauschbörse für Mietwohnungen, Ort dort eingeben', 'Swaps of rented flats, enter the town there'), (w) => 'https://www.tauschwohnung.com/suche'),
  Portal('Wohnungsswap', (t) => t('Tauschbörse für Mietwohnungen, Ort dort eingeben', 'Swaps of rented flats, enter the town there'), (w) => 'https://www.wohnungsswap.de/'),
];

/// Forced sales, published by the courts. The search cannot be filled in from outside.
const auctions = 'https://www.zvg-portal.de/index.php?button=Termine%20suchen';

String _enc(String text) => Uri.encodeComponent(text);
String _deg(double value) => value.toStringAsFixed(4);
int _round(double price) => (price / 1000).floor() * 1000;

const _states = {
  'BW': 'baden-wurttemberg/', 'BY': 'bayern/', 'BE': 'berlin/', 'BB': 'brandenburg/', 'HB': 'bremen/', 'HH': 'hamburg/', 'HE': 'hessen/', 'MV': 'mecklenburg-vorpommern/', //
  'NI': 'niedersachsen/', 'NW': 'nordrhein-westfalen/', 'RP': 'rheinland-pfalz/', 'SL': 'saarland/', 'SN': 'sachsen/', 'ST': 'sachsen-anhalt/', 'SH': 'schleswig-holstein/', 'TH': 'thuringen/', //
};
