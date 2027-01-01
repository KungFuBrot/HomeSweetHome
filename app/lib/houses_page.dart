/// Which houses come into question: searches on the portals within the budget, and the houses the family has found.
library;

import 'package:material_ui/material_ui.dart';

import 'fields.dart';
import 'house_page.dart';
import 'houses.dart';
import 'map_page.dart';
import 'planner.dart';
import 'portals.dart';
import 'prompt_page.dart';
import 'services.dart';
import 'spot_sheet.dart';
import 'spots.dart';
import 'texts.dart';
import 'ui.dart';

class HousesPage extends StatefulWidget {
  const HousesPage({super.key, required this.services});

  final Services services;

  @override
  State<HousesPage> createState() => _HousesPageState();
}

class _HousesPageState extends State<HousesPage> with AutomaticKeepAliveClientMixin {
  Planner get _planner => widget.services.planner;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = Texts.of(context);
    return ListenableBuilder(
      listenable: _planner,
      builder: (context, _) {
        final wanted = _planner.wanted, checked = [for (final h in _planner.houses) (h, HouseCheck(h, _planner.plan))];
        // What fits best first, then the cheaper one.
        checked.sort((a, b) {
          final fit = (a.$2.risk ?? 9).compareTo(b.$2.risk ?? 9);
          return fit != 0 ? fit : a.$1.price.compareTo(b.$1.price);
        });
        return ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            if (wanted == null)
              _place(t)
            else ...[
              SpotBar(spot: wanted.spot, radius: wanted.radius, onSpot: () => widget.services.changeSpot(context), onRadius: (r) => _planner.set(() => _planner.radius = r)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _search(wanted, t)),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _found(checked, t)),
            ),
            if (wanted != null) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: _more(wanted, t)),
          ],
        );
      },
    );
  }

  Widget _place(Texts t) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('Wo sucht ihr?', 'Where are you looking?'), style: titleText),
          const SizedBox(height: 4),
          Text(t('Dann öffnet die App die Suche der Portale mit eurem Höchstpreis.', 'Then the app opens the search of the portals with your highest price.'), style: mutedText),
          const SizedBox(height: 14),
          SpotSearch(towns: widget.services.towns, locate: widget.services.locate, onChosen: (spot) => _planner.set(() => _planner.spot = spot)),
        ],
      ),
    ),
  );

  Widget _search(Wanted w, Texts t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Panel(
        onTap: () => _changeWanted(t),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Häuser bis ${t.money((w.maxPrice / 1000).floor() * 1000)}', 'Houses up to ${t.money((w.maxPrice / 1000).floor() * 1000)}'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25)),
                  const SizedBox(height: 4),
                  Text(
                    [
                      _planner.basis == ownInstalment ? t('mit eurer Rate', 'with your instalment') : t('Risiko ${riskName(_planner.basis, t)}', '${riskName(_planner.basis, t)} risk'),
                      if (w.minArea > 0) t('ab ${t.short(w.minArea)} m²', 'from ${t.short(w.minArea)} m²'),
                      if (w.minRooms > 0) t('ab ${w.minRooms} Zimmer', 'from ${w.minRooms} rooms'),
                    ].join(' · '),
                    style: mutedText,
                  ),
                ],
              ),
            ),
            const Icon(Icons.tune, color: Palette.accent),
          ],
        ),
      ),
      if (w.maxPrice < 10000)
        Text(t('Mit diesen Zahlen ist gerade kein Kauf möglich. Schaut unter Tipps, was am meisten hilft.', 'No purchase is possible with these figures. See Tips for what helps most.'), style: const TextStyle(color: Palette.warn, height: 1.4))
      else
        RowPanel(
          children: [
            for (final p in portals) LinkRow(icon: Icons.search, title: p.name, text: p.about(t), external: true, onTap: () => openLink(context, p.address(w))),
            LinkRow(
              icon: Icons.auto_awesome,
              title: t('Mit KI suchen', 'Search with AI'),
              text: t('Fertiger Text für eine KI eurer Wahl', 'Ready-made text for an AI of your choice'),
              onTap: () => openSearchPrompt(context, _planner),
            ),
          ],
        ),
    ],
  );

  void _changeWanted(Texts t) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: ListenableBuilder(
        listenable: _planner,
        builder: (sheet, _) => SheetBody(
          done: t('Fertig', 'Done'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Heading(t('Was sucht ihr?', 'What are you looking for?')),
              const SizedBox(height: 14),
              Text(t('Höchstpreis nach', 'Highest price according to'), style: mutedText),
              const SizedBox(height: 8),
              Choice<int>(selected: _planner.basis, options: {for (var k = 0; k <= ownInstalment; k++) k: riskName(k, t)}, onChanged: (k) => _planner.set(() => _planner.basis = k)),
              const SizedBox(height: 8),
              Text(t('Das sind ${t.money(_planner.wanted?.maxPrice ?? _planner.chosen.price)}. Steuer des Bundeslands und Makler sind eingerechnet.', 'That is ${t.money(_planner.wanted?.maxPrice ?? _planner.chosen.price)}, with the tax of the state and an agent included.'), style: mutedText),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: NumberField(label: t('Wohnfläche ab', 'Living space from'), unit: 'm²', high: 1000, whole: true, value: _planner.minArea, onChanged: (v) => _planner.set(() => _planner.minArea = v))),
                  const SizedBox(width: 12),
                  Expanded(child: NumberField(label: t('Zimmer ab', 'Rooms from'), high: 20, whole: true, value: _planner.minRooms.toDouble(), onChanged: (v) => _planner.set(() => _planner.minRooms = v.round()))),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  List<Widget> _found(List<(House, HouseCheck)> checked, Texts t) {
    final onMap = [for (final (h, _) in checked) if (h.spot != null) h];
    return [
      Row(
        children: [
          Expanded(child: Heading(t('Eure Häuser', 'Your houses'))),
          if (onMap.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.map_outlined, size: 19),
              label: Text(t('Karte', 'Map')),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MapPage(
                    title: t('Eure Häuser', 'Your houses'),
                    spot: _planner.spot ?? onMap.first.spot,
                    radius: _planner.radius,
                    pins: [
                      for (final (h, check) in checked)
                        if (h.spot != null) (item: _Pinned(h), icon: Icons.home, color: check.risk == null ? Palette.muted : Palette.riskText[check.risk!], open: (context) => openHouse(context, widget.services, h)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (checked.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            t('Ein Haus gefunden? Kopiert den Text aus dem Inserat hierher, und ihr seht sofort, ob es zu euren Zahlen passt.', 'Found a house? Copy the text of the advert here and see at once whether it fits your figures.'),
            style: mutedText,
          ),
        ),
      for (final (house, check) in checked) HouseCard(house: house, check: check, from: _planner.spot, onTap: () => openHouse(context, widget.services, house)),
      FilledButton.icon(icon: const Icon(Icons.add), label: Text(t('Haus prüfen und merken', 'Check and save a house')), onPressed: () => addHouse(context, widget.services)),
      if (checked.isNotEmpty) ...[
        const SizedBox(height: 6),
        TextButton.icon(icon: const Icon(Icons.auto_awesome, size: 19), label: Text(t('Mit KI bewerten', 'Assess with AI')), onPressed: () => openRatingPrompt(context, _planner)),
      ],
      const SizedBox(height: 12),
    ];
  }

  Widget _more(Wanted w, Texts t) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Heading(t('Andere Wege', 'Other ways')),
      const SizedBox(height: 10),
      RowPanel(
        children: [
          LinkRow(
            icon: Icons.gavel,
            title: t('Zwangsversteigerungen', 'Forced sales'),
            text: t('Amtliches Portal der Gerichte; Bundesland dort wählen', 'Official portal of the courts; choose the state there'),
            external: true,
            onTap: () => openLink(context, auctions),
          ),
          for (final p in swaps) LinkRow(icon: Icons.swap_horiz, title: p.name, text: p.about(t), external: true, onTap: () => openLink(context, p.address(w))),
        ],
      ),
      MoreText(
        t('Wann sich ein Tausch lohnt', 'When a swap makes sense'),
        t(
          'Reicht das Eigenkapital noch nicht, kann eine passendere Mietwohnung die Zeit überbrücken. Beim Wohnungstausch übernehmen beide die Wohnung des anderen; die Vermieter müssen zustimmen, und die Miete kann im neuen Vertrag höher sein. Beim Tausch von Haus gegen Haus fallen Notar und in der Regel auch Grunderwerbsteuer an.',
          'If your own money is not enough yet, a rented flat that suits you better can bridge the time. In a swap both take over the flat of the other; the landlords have to agree, and the rent may be higher in the new contract. Swapping a house for a house costs a notary and usually property transfer tax as well.',
        ),
      ),
    ],
  );
}

/// A house where its town is; adverts rarely tell the street.
class _Pinned implements Located {
  _Pinned(this.house);
  final House house;

  @override
  String get name => house.name;
  // A little apart, so that several houses in one town do not lie on top of each other.
  @override
  double get lat => house.spot!.lat + (house.id % 5 - 2) * 0.0016;
  @override
  double get lon => house.spot!.lon + (house.id % 7 - 3) * 0.002;
}

String houseName(House h, Texts t) => h.name.isEmpty ? t('Haus ohne Namen', 'House without a name') : h.name;

/// "Passt bei mittlerem Risiko" and the like, with its colour and icon.
(String, Color, IconData) verdict(HouseCheck check, double price, Texts t) {
  if (price <= 0) return (t('Preis fehlt', 'No price yet'), Palette.muted, Icons.help_outline);
  return switch (check.risk) {
    0 => (t('Passt auch vorsichtig gerechnet', 'Fits even when calculated carefully'), Palette.riskText[3], Icons.check_circle),
    1 => (t('Passt bei mittlerem Risiko', 'Fits at medium risk'), Palette.riskText[1], Icons.check_circle_outline),
    2 => (t('Passt nur bei hohem Risiko', 'Fits only at high risk'), Palette.riskText[2], Icons.warning_amber),
    _ => (t('${t.money((check.missing / 1000).ceil() * 1000)} zu teuer', '${t.money((check.missing / 1000).ceil() * 1000)} too expensive'), Palette.muted, Icons.block),
  };
}

class HouseCard extends StatelessWidget {
  const HouseCard({super.key, required this.house, required this.check, required this.onTap, this.from});

  final House house;
  final HouseCheck check;
  final Spot? from;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), h = house;
    final (text, color, icon) = verdict(check, h.price, t);
    final at = check.at[check.risk ?? 2];
    final km = from == null || h.spot == null ? null : from!.distanceTo(h.spot!.lat, h.spot!.lon);
    return Panel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(houseName(h, t), maxLines: 2, overflow: TextOverflow.ellipsis, style: titleText),
          const SizedBox(height: 4),
          Text(
            [
              if (h.spot != null) h.spot!.name,
              if (km != null && km > 1) t.distance(km),
              if (h.area > 0) '${t.short(h.area)} m²',
              if (h.rooms > 0) t('${t.short(h.rooms)} Zimmer', '${t.short(h.rooms)} rooms'),
              if (h.energy.isNotEmpty) t('Klasse ${h.energy}', 'class ${h.energy}'),
            ].join(' · '),
            style: mutedText,
          ),
          const SizedBox(height: 10),
          if (h.price > 0)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(t.money(h.price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                Expanded(child: Text(t('${t.money(at.monthly)} im Monat', '${t.money(at.monthly)} a month'), style: mutedText)),
              ],
            ),
          const SizedBox(height: 8),
          Tag(text, color: color, icon: icon),
        ],
      ),
    );
  }
}
