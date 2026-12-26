/// Entering a house and checking it against the plan.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'charts.dart';
import 'edit_sheets.dart';
import 'fields.dart';
import 'houses.dart';
import 'houses_page.dart';
import 'plan.dart';
import 'services.dart';
import 'spot_sheet.dart';
import 'texts.dart';
import 'ui.dart';

Future<void> openHouse(BuildContext context, Services services, House house, {bool isNew = false}) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => HousePage(services: services, house: house.copy(), isNew: isNew)));

/// Asks for the text of an advert first; [shared] is one that came from another app.
Future<void> addHouse(BuildContext context, Services services, {String? shared}) async {
  final id = services.planner.newId();
  final text = shared ?? await showModalBottomSheet<String>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _AdvertSheet());
  if (text == null || !context.mounted) return;
  final house = text.trim().isEmpty ? House(id: id) : readAdvert(text, services.towns, id: id);
  await openHouse(context, services, house, isNew: true);
}

class _AdvertSheet extends StatefulWidget {
  const _AdvertSheet();

  @override
  State<_AdvertSheet> createState() => _AdvertSheetState();
}

class _AdvertSheetState extends State<_AdvertSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (mounted && data?.text != null) setState(() => _text.text = data!.text!);
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Heading(t('Haus prüfen', 'Check a house')),
            const SizedBox(height: 6),
            Text(t('Markiert im Inserat alles, kopiert es und fügt es hier ein. Preis, Fläche, Ort und Energieklasse liest die App heraus.', 'Select everything in the advert, copy it and paste it here. The app reads price, size, town and energy class from it.'), style: mutedText),
            const SizedBox(height: 14),
            TextField(controller: _text, onChanged: (_) => setState(() {}), minLines: 4, maxLines: 7, style: const TextStyle(fontSize: 14), decoration: InputDecoration(hintText: t('Text des Inserats', 'Text of the advert'))),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: _paste, icon: const Icon(Icons.content_paste, size: 18), label: Text(t('Einfügen', 'Paste'))),
            ),
            const SizedBox(height: 6),
            FilledButton(onPressed: _text.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text), child: Text(t('Auslesen', 'Read it'))),
            const SizedBox(height: 6),
            TextButton(onPressed: () => Navigator.pop(context, ''), child: Text(t('Selbst eintragen', 'Enter it myself'))),
          ],
        ),
      ),
    );
  }
}

class HousePage extends StatefulWidget {
  const HousePage({super.key, required this.services, required this.house, required this.isNew});

  final Services services;

  /// A copy; the saved one only changes with the button.
  final House house;
  final bool isNew;

  @override
  State<HousePage> createState() => _HousePageState();
}

class _HousePageState extends State<HousePage> {
  House get _house => widget.house;

  void _set(VoidCallback change) => setState(change);

  void _save() {
    final planner = widget.services.planner;
    planner.set(() {
      final i = planner.houses.indexWhere((h) => h.id == _house.id);
      i < 0 ? planner.houses.add(_house) : planner.houses[i] = _house;
    });
    Navigator.pop(context);
  }

  void _delete() {
    final planner = widget.services.planner, t = Texts.of(context), messenger = ScaffoldMessenger.of(context);
    final i = planner.houses.indexWhere((h) => h.id == _house.id);
    if (i < 0) return;
    final gone = planner.houses[i];
    planner.set(() => planner.houses.removeAt(i));
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(t('Haus gelöscht.', 'House deleted.')),
        action: SnackBarAction(label: t('Rückgängig', 'Undo'), onPressed: () => planner.set(() => planner.houses.insert(i.clamp(0, planner.houses.length), gone))),
      ),
    );
  }

  Future<void> _town() async {
    final spot = await chooseSpot(context, towns: widget.services.towns, locate: widget.services.locate);
    if (spot != null) _set(() => _house.spot = spot);
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), plan = widget.services.planner.plan;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? t('Neues Haus', 'New house') : t('Haus', 'House')),
        actions: [
          if (_house.link.startsWith('https://')) IconButton(tooltip: t('Inserat öffnen', 'Open the advert'), icon: const Icon(Icons.open_in_new), onPressed: () => openLink(context, _house.link)),
          if (!widget.isNew) IconButton(tooltip: t('Haus löschen', 'Delete house'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  if (_house.price > 0) ..._check(HouseCheck(_house, plan), t),
                  Heading(t('Angaben zum Haus', 'About the house')),
                  const SizedBox(height: 14),
                  ..._fields(plan, t),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _house.price > 0 || _house.name.isNotEmpty ? _save : null, child: Text(widget.isNew ? t('Merken', 'Save') : t('Speichern', 'Save')))),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _check(HouseCheck check, Texts t) {
    final (text, color, icon) = verdict(check, _house.price, t);
    final k = check.risk ?? 2, s = check.at[k];
    final hints = [
      if (_house.oldHouseLoan) t('Energieklasse ${_house.energy}: Der Förderkredit „Jung kauft Alt“ kann passen. Plant dafür die Sanierung ein.', 'Energy class ${_house.energy}: the subsidised loan “Jung kauft Alt” may fit. Plan for the renovation.'),
      if (_house.year > 0 && _house.year < 1979 && _house.renovation == 0) t('Baujahr ${_house.year}: Fragt nach Dach, Heizung, Leitungen und Dämmung und tragt unten Kosten dafür ein.', 'Built in ${_house.year}: ask about roof, heating, pipes and insulation, and enter costs for them below.'),
      if (s.loanToPrice > 0.9) t('Der Kredit deckt ${t.percent(s.loanToPrice, 0)} des Preises. Banken verlangen dafür mehr Zinsen.', 'The loan covers ${t.percent(s.loanToPrice, 0)} of the price. Banks charge more interest for that.'),
      if (!s.doneBeforeRetirement) t('Das Darlehen wäre erst nach dem Rentenbeginn abbezahlt.', 'The loan would only be paid off after retirement.'),
    ];
    return [
      Panel(
        border: color.withValues(alpha: 0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3))),
              ],
            ),
            const SizedBox(height: 12),
            Bars([
              for (var r = 0; r < risks; r++) BarRow(t('Höchstens bei Risiko ${riskName(r, t)}', 'At most at ${riskName(r, t)} risk'), t.money((check.limits[r] / 1000).floor() * 1000), [(check.limits[r], Palette.risk[r])], marked: r == check.risk),
            ], line: _house.price),
            const SizedBox(height: 4),
            Text(t('Die Linie ist der Preis des Hauses. Größe, Bundesland und Makler dieses Hauses sind eingerechnet.', "The line is the price of the house. Size, state and agent's fee of this house are included."), style: mutedText.copyWith(fontSize: 13)),
          ],
        ),
      ),
      Panel(
        child: Column(
          children: [
            Fact(t('Monatsrate', 'Instalment'), t.money(s.monthly), strong: true, note: t('gerechnet mit Risiko ${riskName(k, t)}', 'calculated at ${riskName(k, t)} risk')),
            Fact(t('Laufende Kosten des Hauses', 'Running costs of the house'), t.money(s.houseCosts)),
            Fact(t('Kaufnebenkosten', 'Extra costs'), t.money(s.extras), note: t.percent(check.extraPercent / 100, 2)),
            Fact(t('Eigenkapital', 'Own money'), t.money(s.capitalUsed)),
            Fact(t('Darlehen', 'Loan'), t.money(s.loan)),
            if (_house.area > 0) Fact(t('Preis pro m² Wohnfläche', 'Price per m² of living space'), t.money(_house.perSquareMetre)),
          ],
        ),
      ),
      for (final hint in hints)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.lightbulb_outline, size: 20, color: Palette.warn)),
              const SizedBox(width: 10),
              Expanded(child: Text(hint, style: const TextStyle(fontSize: 14.5, height: 1.45))),
            ],
          ),
        ),
      const SizedBox(height: 10),
    ];
  }

  List<Widget> _fields(Plan plan, Texts t) {
    final h = _house;
    Widget pair(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
    return [
      for (final field in <Widget>[
        WordField(label: t('Name oder Titel', 'Name or title'), value: h.name, most: 160, onChanged: (v) => _set(() => h.name = v)),
        NumberField(label: t('Kaufpreis', 'Price'), unit: '€', value: h.price, onChanged: (v) => _set(() => h.price = v)),
        pair(
          NumberField(label: t('Wohnfläche', 'Living space'), unit: 'm²', high: 5000, value: h.area, onChanged: (v) => _set(() => h.area = v)),
          NumberField(label: t('Grundstück', 'Plot'), unit: 'm²', high: 1e6, value: h.plot, onChanged: (v) => _set(() => h.plot = v)),
        ),
        pair(
          NumberField(label: t('Zimmer', 'Rooms'), high: 99, value: h.rooms, onChanged: (v) => _set(() => h.rooms = v)),
          YearField(label: t('Baujahr', 'Year built'), value: h.year, low: 1200, high: DateTime.now().year + 5, onChanged: (v) => _set(() => h.year = v)),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _town,
          child: InputDecorator(
            isEmpty: h.spot == null,
            decoration: InputDecoration(labelText: t('Ort', 'Town'), suffixIcon: const Icon(Icons.search)),
            child: h.spot == null ? null : Text('${h.spot!.name}, ${stateNames[h.spot!.state] ?? ''}', overflow: TextOverflow.ellipsis),
          ),
        ),
        pair(
          PickField<String>(label: t('Energieklasse', 'Energy class'), value: h.energy, options: {'': t('unbekannt', 'unknown'), for (final c in energyClasses) c: c}, onChanged: (v) => _set(() => h.energy = v)),
          NumberField(label: t('Makler, euer Anteil', 'Agent, your share'), unit: '%', high: 10, emptyIsZero: false, value: h.agent ?? plan.agent, onChanged: (v) => _set(() => h.agent = v)),
        ),
        NumberField(label: t('Sofort nötige Renovierung', 'Renovation needed right away'), unit: '€', high: 1e7, value: h.renovation, helper: t('Geht zusätzlich zum Umzugsbudget vom Eigenkapital ab', 'Taken from your own money on top of the budget for moving'), onChanged: (v) => _set(() => h.renovation = v)),
        WordField(label: t('Link zum Inserat', 'Link to the advert'), value: h.link, most: 600, url: true, onChanged: (v) => _set(() => h.link = v.trim())),
        WordField(label: t('Notizen', 'Notes'), value: h.note, lines: 3, most: 2000, onChanged: (v) => h.note = v),
      ])
        Padding(padding: const EdgeInsets.only(bottom: 14), child: field),
    ];
  }
}
