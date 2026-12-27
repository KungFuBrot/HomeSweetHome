/// The checklist for viewing a house. Every house keeps its own ticks.
library;

import 'package:material_ui/material_ui.dart';

import 'fields.dart';
import 'houses_page.dart';
import 'planner.dart';
import 'texts.dart';
import 'ui.dart';
import 'viewing.dart';

Future<void> openViewing(BuildContext context, Planner planner) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ViewingPage(planner: planner)));

class ViewingPage extends StatefulWidget {
  const ViewingPage({super.key, required this.planner});

  final Planner planner;

  @override
  State<ViewingPage> createState() => _ViewingPageState();
}

class _ViewingPageState extends State<ViewingPage> {
  bool _all = false;
  int _house = noHouse;

  void _clear(Texts t) {
    final planner = widget.planner, house = _house, before = planner.viewed[house];
    planner.set(() => planner.viewed.remove(house));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t('Häkchen gelöscht.', 'Ticks cleared.')),
        action: SnackBarAction(label: t('Rückgängig', 'Undo'), onPressed: () => planner.set(() => planner.viewed[house] = before!)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), planner = widget.planner;
    return Scaffold(
      appBar: AppBar(title: Text(t('Hausbesichtigung', 'Viewing a house'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: planner,
          builder: (context, _) {
            final ticks = planner.viewed[_house] ?? const <String>{};
            final parts = [
              for (final part in viewingList(t))
                (title: part.title, points: [for (final p in part.points) if (_all || p.important) p]),
            ].where((part) => part.points.isNotEmpty).toList();
            final shown = [for (final part in parts) ...part.points], done = shown.where((p) => ticks.contains(p.id)).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                Choice<bool>(selected: _all, options: {false: t('Das Wichtigste', 'The essentials'), true: t('Ganze Liste', 'Whole list')}, onChanged: (all) => setState(() => _all = all)),
                const SizedBox(height: 14),
                if (planner.houses.isNotEmpty) ...[
                  PickField<int>(
                    label: t('Welches Haus?', 'Which house?'),
                    value: _house,
                    options: {noHouse: t('Allgemein', 'In general'), for (final h in planner.houses) h.id: houseName(h, t)},
                    onChanged: (id) => setState(() => _house = id),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(t('$done von ${shown.length} geklärt', '$done of ${shown.length} settled'), style: mutedText),
                const SizedBox(height: 6),
                ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: done / shown.length, minHeight: 6, backgroundColor: Palette.raised, color: Palette.accent)),
                const SizedBox(height: 20),
                for (final part in parts) ...[
                  Heading(part.title),
                  const SizedBox(height: 10),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, point) in part.points.indexed) ...[
                          if (i > 0) const Divider(indent: 52),
                          _PointRow(point, ticked: ticks.contains(point.id), onChanged: (on) => planner.tick(_house, point.id, on)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (ticks.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(onPressed: () => _clear(t), icon: const Icon(Icons.restart_alt, size: 18), label: Text(t('Alle Häkchen löschen', 'Clear all ticks'))),
                  ),
                const SizedBox(height: 8),
                Text(
                  t(
                    'Die Liste ersetzt keinen Sachverständigen. Sie gilt für gebrauchte Häuser in Deutschland, die genannten Pflichten haben den Stand Dezember 2026.',
                    'The list does not replace a surveyor. It is for used houses in Germany; the duties mentioned are as of December 2026.',
                  ),
                  style: mutedText,
                ),
                const SizedBox(height: 4),
                LinkButton(t('Pflicht zum Dämmen: § 35 GModG', 'Duty to insulate: § 35 GModG'), 'https://www.gesetze-im-internet.de/geg/__35.html'),
                LinkButton(t('Bleirohre: Verbraucherzentrale', 'Lead pipes: Verbraucherzentrale'), 'https://www.verbraucherzentrale.de/wissen/umwelt-haushalt/wasser/bleileitungen-verboten-leitfaden-zum-austausch-von-bleirohren-ab-2026-116272'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PointRow extends StatelessWidget {
  const _PointRow(this.point, {required this.ticked, required this.onChanged});

  final ViewingPoint point;
  final bool ticked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!ticked),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 16, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: ticked, onChanged: (on) => onChanged(on!)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(point.text, style: TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w600, color: ticked ? Palette.muted : Palette.text)),
                    if (point.why != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(point.why!, style: mutedText)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
