/// Questions for an AI: looking for houses, or judging the ones that were found. The app only writes the text; the user shares or copies it.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'houses.dart';
import 'houses_page.dart';
import 'plan.dart' show stateNames;
import 'planner.dart';
import 'portals.dart';
import 'share.dart';
import 'spots.dart';
import 'texts.dart';
import 'ui.dart';

/// What an AI needs to look for houses: the same as a portal, and nothing about the family.
String searchPrompt(Wanted w, Texts t) {
  final price = _thousands(w.maxPrice), withoutAgent = _thousands(w.maxPriceWithoutAgent);
  return [
    t('Suche im Internet nach Häusern in Deutschland, die wir kaufen und selbst bewohnen können.', 'Search the internet for houses in Germany that we can buy and live in ourselves.'),
    '',
    t('Vorgaben:', 'Requirements:'),
    t('- Ort: ${_place(w.spot)}, Umkreis ${w.radius} km', '- Place: ${_place(w.spot)}, within ${w.radius} km'),
    t('- Kaufpreis: höchstens ${t.money(price)}', '- Price: at most ${t.money(price)}'),
    if (withoutAgent > price) t('- Kaufpreis ohne Käuferprovision: höchstens ${t.money(withoutAgent)}', "- Price if the buyer pays no agent's fee: at most ${t.money(withoutAgent)}"),
    if (w.minArea > 0) t('- Wohnfläche: mindestens ${t.short(w.minArea)} m²', '- Living space: at least ${t.short(w.minArea)} m²'),
    if (w.minRooms > 0) t('- Zimmer: mindestens ${w.minRooms}', '- Rooms: at least ${w.minRooms}'),
    '',
    t(
      'Nenne nur Inserate, die du selbst geöffnet hast und die noch online sind. Gib zu jedem Haus an: Link, Preis, Ort, Wohnfläche, Grundstück, Zimmer, Baujahr, Energieklasse und Käuferprovision. Schreibe „unbekannt“, wenn etwas nicht im Inserat steht, und erfinde nichts.',
      "Only name adverts that you have opened yourself and that are still online. For each house give: link, price, town, living space, plot, rooms, year built, energy class and the buyer's agent's fee. Write “unknown” if the advert does not say, and do not make anything up.",
    ),
    t(
      'Stelle die passendsten Häuser an den Anfang und weise auf Sanierungsbedarf, Erbbaurecht, Vermietung und Zwangsversteigerung hin. Wenn du nicht im Internet suchen kannst oder nichts Passendes findest, sage das.',
      'Put the best matches first, and point out needed renovation, ground lease (Erbbaurecht), sitting tenants and forced sales. If you cannot search the internet or find nothing suitable, say so.',
    ),
  ].join('\n');
}

/// What an AI needs to judge houses. Of the plan only the highest price for each house is told, and no notes.
String ratingPrompt(List<House> houses, Planner planner, Texts t) {
  final one = houses.length == 1;
  final wishes = [
    if (planner.minArea > 0) t('mindestens ${t.short(planner.minArea)} m² Wohnfläche', 'at least ${t.short(planner.minArea)} m² of living space'),
    if (planner.minRooms > 0) t('mindestens ${planner.minRooms} Zimmer', 'at least ${planner.minRooms} rooms'),
  ];
  return [
    one
        ? t('Bewerte dieses Haus in Deutschland, das wir kaufen und selbst bewohnen könnten.', 'Assess this house in Germany, which we could buy and live in ourselves.')
        : t('Bewerte und vergleiche diese Häuser in Deutschland, von denen wir eines kaufen und selbst bewohnen könnten.', 'Assess and compare these houses in Germany, one of which we could buy and live in ourselves.'),
    if (wishes.isNotEmpty) t('Wir suchen ${wishes.join(' und ')}.', 'We are looking for ${wishes.join(' and ')}.'),
    for (final (i, h) in houses.indexed) ...['', '${one ? '' : '${i + 1}. '}${houseName(h, t)}', ..._facts(h, planner.limitFor(h), t)],
    '',
    t('Was hier fehlt, wissen wir nicht. Öffne die Links, wenn du kannst.', 'We do not know what is missing here. Open the links if you can.'),
    '',
    one ? t('Beantworte kurz:', 'Answer briefly:') : t('Beantworte kurz für jedes Haus:', 'Answer briefly for each house:'),
    t('1. Ist der Preis für Lage, Größe, Alter und Zustand angemessen?', '1. Is the price reasonable for location, size, age and condition?'),
    t('2. Welche Sanierungen sind wahrscheinlich, und was kosten sie ungefähr?', '2. Which renovations are likely, and what do they cost roughly?'),
    t('3. Welche Vorteile, Nachteile und Risiken gibt es?', '3. What are the advantages, disadvantages and risks?'),
    t('4. Was sollten wir vor einer Besichtigung fragen?', '4. What should we ask before a viewing?'),
    '',
    if (!one) t('Ordne die Häuser danach vom besten zum schlechtesten und begründe es.', 'Then rank the houses from best to worst and say why.'),
    t('Trenne, was im Inserat steht, von dem, was du schätzt, nenne deine Quellen und erfinde nichts.', 'Separate what the advert says from what you estimate, name your sources and do not make anything up.'),
  ].join('\n');
}

List<String> _facts(House h, double limit, Texts t) => [
  if (h.link.startsWith('https://')) '- Link: ${h.link}',
  if (h.price > 0) t('- Kaufpreis: ${t.money(h.price)}', '- Price: ${t.money(h.price)}'),
  if (_thousands(limit) > 0) t('- Unser Höchstpreis für dieses Haus: ${t.money(_thousands(limit))}', '- The most we can pay for this house: ${t.money(_thousands(limit))}'),
  if (h.spot != null) t('- Ort: ${_place(h.spot!)}', '- Town: ${_place(h.spot!)}'),
  if (h.area > 0) t('- Wohnfläche: ${t.short(h.area)} m²', '- Living space: ${t.short(h.area)} m²'),
  if (h.plot > 0) t('- Grundstück: ${t.short(h.plot)} m²', '- Plot: ${t.short(h.plot)} m²'),
  if (h.rooms > 0) t('- Zimmer: ${t.short(h.rooms)}', '- Rooms: ${t.short(h.rooms)}'),
  if (h.year > 0) t('- Baujahr: ${h.year}', '- Year built: ${h.year}'),
  if (h.energy.isNotEmpty) t('- Energieklasse: ${h.energy}', '- Energy class: ${h.energy}'),
  if (h.agent case final fee?) t('- Käuferprovision: ${fee > 0 ? t.percent(fee / 100, 2) : 'keine'}', "- Agent's fee for the buyer: ${fee > 0 ? t.percent(fee / 100, 2) : 'none'}"),
  if (h.renovation > 0) t('- Von uns eingeplante Renovierung: ${t.money(h.renovation)}', '- Renovation we have planned for: ${t.money(h.renovation)}'),
];

double _thousands(double price) => (price / 1000).floorToDouble() * 1000;

String _place(Spot spot) => {spot.name, ?stateNames[spot.state]}.join(', ');

Future<void> openSearchPrompt(BuildContext context, Planner planner) => _open(context, planner, rating: false);
Future<void> openRatingPrompt(BuildContext context, Planner planner) => _open(context, planner, rating: true);

Future<void> _open(BuildContext context, Planner planner, {required bool rating}) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PromptPage(planner: planner, rating: rating)));

class PromptPage extends StatefulWidget {
  const PromptPage({super.key, required this.planner, required this.rating});

  final Planner planner;

  /// Judge the saved houses; otherwise look for new ones, which needs a place.
  final bool rating;

  @override
  State<PromptPage> createState() => _PromptPageState();
}

class _PromptPageState extends State<PromptPage> {
  late final _chosen = {for (final h in widget.planner.houses) h.id};

  Future<void> _copy(String text, Texts t) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(t('Kopiert. Fügt den Text jetzt in eure KI ein.', 'Copied. Now paste the text into your AI.'))));
  }

  Future<void> _share(String text, Texts t) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await shareText(text)) return;
    messenger.showSnackBar(SnackBar(content: Text(t('Teilen klappt hier nicht. Kopiert den Text stattdessen.', 'Sharing does not work here. Copy the text instead.'))));
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), planner = widget.planner, rating = widget.rating;
    final houses = [for (final h in planner.houses) if (_chosen.contains(h.id)) h];
    final text = rating ? (houses.isEmpty ? '' : ratingPrompt(houses, planner, t)) : searchPrompt(planner.wanted!, t);
    return Scaffold(
      appBar: AppBar(title: Text(rating ? t('Mit KI bewerten', 'Assess with AI') : t('Mit KI suchen', 'Search with AI'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  Text(
                    canShare
                        ? t('Teilt den Text mit einer KI eurer Wahl oder kopiert ihn. Am besten passt eine, die im Internet suchen kann.', 'Share the text with an AI of your choice, or copy it. Ideally it can search the internet.')
                        : t('Kopiert den Text und fügt ihn in eine KI eurer Wahl ein, am besten in eine, die im Internet suchen kann.', 'Copy the text and paste it into an AI of your choice, ideally one that can search the internet.'),
                    style: mutedText,
                  ),
                  const SizedBox(height: 8),
                  if (planner.example)
                    IconLine(
                      t('Der Höchstpreis gehört noch zur erfundenen Familie. Tragt zuerst unter „Budget“ eure Zahlen ein.', 'The highest price is still that of the invented family. Enter your own figures under “Budget” first.'),
                      icon: Icons.warning_amber,
                      color: Palette.warn,
                    ),
                  IconLine(
                    rating
                        ? t('Ohne euch verschickt die App nichts. Im Text stehen die Angaben zum Haus, eure Wunschgröße und euer Höchstpreis, aber nicht Einkommen, Erspartes oder Notizen.', 'The app sends nothing by itself. The text holds the details of the house, the size you want and your highest price, but not your income, savings or notes.')
                        : t('Ohne euch verschickt die App nichts. Im Text stehen nur Ort, Umkreis, Höchstpreis und Größe, aber nicht Einkommen oder Erspartes.', 'The app sends nothing by itself. The text only holds place, radius, highest price and size, but not your income or savings.'),
                    icon: Icons.lock_outline,
                    color: Palette.accent,
                  ),
                  const SizedBox(height: 10),
                  if (rating && planner.houses.length > 1) ...[
                    Heading(t('Welche Häuser?', 'Which houses?')),
                    const SizedBox(height: 10),
                    Panel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final h in planner.houses)
                            CheckboxListTile(
                              value: _chosen.contains(h.id),
                              onChanged: (on) => setState(() => on! ? _chosen.add(h.id) : _chosen.remove(h.id)),
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(houseName(h, t), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, height: 1.35)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (text.isNotEmpty) ...[
                    Heading(t('Text für die KI', 'Text for the AI')),
                    const SizedBox(height: 10),
                    Panel(child: SelectableText(text, style: const TextStyle(fontSize: 14, height: 1.45))),
                  ],
                  Text(t('Eine KI kann sich irren. Prüft Preise und Angaben im Inserat selbst nach.', 'An AI can be wrong. Check prices and details in the advert yourselves.'), style: mutedText),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (canShare) ...[
                    Expanded(child: FilledButton.icon(onPressed: text.isEmpty ? null : () => _share(text, t), icon: const Icon(Icons.share, size: 20), label: Text(t('Teilen', 'Share')))),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: (canShare ? FilledButton.tonalIcon : FilledButton.icon)(onPressed: text.isEmpty ? null : () => _copy(text, t), icon: const Icon(Icons.copy, size: 20), label: Text(t('Kopieren', 'Copy'))),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
