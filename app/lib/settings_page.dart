import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'planner.dart';
import 'services.dart';
import 'texts.dart';
import 'ui.dart';

/// Must match `version` in pubspec.yaml; a test checks that.
const appVersion = '1.2.0';

const repoUrl = 'https://github.com/KungFuBrot/HomeSweetHome';
const appSite = 'https://kungfubrot.github.io/HomeSweetHome/';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.services});

  final Services services;

  Planner get _planner => services.planner;

  void _say(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _copyBackup(BuildContext context) async {
    final t = Texts.of(context);
    await Clipboard.setData(ClipboardData(text: _planner.backup()));
    if (context.mounted) _say(context, t('Sicherung kopiert. Fügt sie zum Beispiel in eine Notiz ein.', 'Backup copied. Paste it into a note, for example.'));
  }

  Future<void> _restore(BuildContext context) async {
    final t = Texts.of(context);
    final text = await showModalBottomSheet<String>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _RestoreSheet());
    if (text == null || !context.mounted) return;
    _say(context, _planner.restore(text) ? t('Sicherung übernommen.', 'Backup restored.') : t('Das ist keine Sicherung dieser App.', 'This is not a backup of this app.'));
  }

  Future<void> _reset(BuildContext context) async {
    final t = Texts.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: Palette.raised,
        title: Text(t('Zahlen zurücksetzen?', 'Reset the figures?')),
        content: Text(t('Eure Zahlen werden durch die der Beispielfamilie ersetzt. Gemerkte Häuser und Angebote bleiben.', 'Your figures are replaced by those of the example family. Saved houses and offers stay.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: Text(t('Zurücksetzen', 'Reset'))),
        ],
      ),
    );
    if (sure ?? false) _planner.reset();
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    Widget button(IconData icon, String text, VoidCallback onTap) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)), onPressed: onTap, icon: Icon(icon, size: 18), label: Text(text)),
    );
    return Scaffold(
      appBar: AppBar(title: Text(t('Einstellungen', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text(t('Sprache', 'Language'), style: titleText),
          const SizedBox(height: 10),
          Choice<Lang?>(
            selected: _planner.lang,
            options: {null: kIsWeb ? t('Automatisch', 'Automatic') : t('Wie das Handy', 'Like the phone'), Lang.de: 'Deutsch', Lang.en: 'English'},
            onChanged: (lang) => _planner.lang = lang,
          ),
          const SizedBox(height: 24),
          Text(t('Eure Zahlen', 'Your figures'), style: titleText),
          const SizedBox(height: 4),
          Text(t('Auch die Sicherung aus der ersten Version des Planers passt hier.', 'The backup of the first version of the planner fits here too.'), style: mutedText),
          button(Icons.copy_all_outlined, t('Sicherung kopieren', 'Copy a backup'), () => _copyBackup(context)),
          button(Icons.content_paste_go, t('Sicherung einfügen', 'Paste a backup'), () => _restore(context)),
          button(Icons.restart_alt, t('Auf die Beispielfamilie zurücksetzen', 'Reset to the example family'), () => _reset(context)),
          const SizedBox(height: 20),
          Text(t('Datenschutz', 'Privacy'), style: titleText),
          const SizedBox(height: 6),
          Text(
            t(
              'Kein Konto, kein Tracking, keine Werbung. Einkommen, Vermögen, Häuser und Angebote bleiben auf dem Gerät. Tippt ihr auf ein Portal, bekommt es Ort, Umkreis, Höchstpreis und Größe, sonst nichts. Texte für eine KI gehen nur dorthin, wo ihr sie selbst teilt oder einfügt.',
              'No account, no tracking, no ads. Income, savings, houses and offers stay on the device. If you tap a portal, it gets place, radius, highest price and size, nothing else. Texts for an AI only go where you share or paste them yourselves.',
            ),
            style: const TextStyle(height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            t(
              'Die App lädt die Zinsen von der Bundesbank und Kartenbilder von OpenStreetMap. Beide sehen dabei die Internetadresse des Geräts. Den Standort fragt sie nur ab, wenn ihr auf „Meinen Standort verwenden“ tippt.',
              "The app loads interest rates from the Bundesbank and map images from OpenStreetMap. Both see the device's internet address. It only asks for your position when you tap “Use my position”.",
            ),
            style: mutedText,
          ),
          const SizedBox(height: 24),
          Text(t('Quellen', 'Sources'), style: titleText),
          LinkButton(t('Zinsen: Deutsche Bundesbank, MFI-Zinsstatistik', 'Interest: Deutsche Bundesbank, MFI interest rate statistics'), 'https://www.bundesbank.de/de/statistiken/geld-und-kapitalmaerkte/zinssaetze-und-renditen/mfi-zinsstatistik-bestaende-neugeschaeft--650658'),
          LinkButton(t('Bankfilialen und Karte: OpenStreetMap (ODbL)', 'Bank branches and map: OpenStreetMap (ODbL)'), 'https://www.openstreetmap.org/copyright'),
          LinkButton(t('Orte: GeoNames (CC BY 4.0)', 'Towns: GeoNames (CC BY 4.0)'), 'https://www.geonames.org/'),
          LinkButton(t('Grunderwerbsteuer: Dr. Klein, Stand Januar 2026', 'Property transfer tax: Dr. Klein, January 2026'), 'https://www.drklein.de/grunderwerbsteuer.html'),
          LinkButton(t('Förderkredit: KfW, Beträge seit 3. August 2026', 'Subsidised loan: KfW, amounts since 3 August 2026'), 'https://www.kfw.de/308'),
          const SizedBox(height: 20),
          Row(
            children: [
              const HouseMark(size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(t('HomeSweetHome $appVersion\nEin privates Projekt.', 'HomeSweetHome $appVersion\nA private project.'), style: const TextStyle(height: 1.45))),
            ],
          ),
          const SizedBox(height: 6),
          if (kIsWeb) LinkButton(t('Als App für Android holen', 'Get the Android app'), '$repoUrl#install') else LinkButton(t('Im Browser öffnen, auch am Computer', 'Open in the browser, also on a computer'), appSite),
          LinkButton(t('Neue Versionen und Quellcode', 'New versions and source code'), '$repoUrl/releases'),
          button(Icons.description_outlined, t('Lizenzen der verwendeten Software', 'Licences of the software used'), () => showLicensePage(context: context, applicationName: 'HomeSweetHome', applicationVersion: appVersion)),
        ],
      ),
    );
  }
}

class _RestoreSheet extends StatefulWidget {
  const _RestoreSheet();

  @override
  State<_RestoreSheet> createState() => _RestoreSheetState();
}

class _RestoreSheetState extends State<_RestoreSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Heading(t('Sicherung einfügen', 'Paste a backup')),
          const SizedBox(height: 6),
          Text(t('Sie ersetzt eure jetzigen Zahlen.', 'It replaces your current figures.'), style: mutedText),
          const SizedBox(height: 14),
          TextField(controller: _text, minLines: 4, maxLines: 8, style: const TextStyle(fontSize: 13), decoration: InputDecoration(hintText: t('Hier den kopierten Text einfügen', 'Paste the copied text here'))),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(t('Übernehmen', 'Restore'))),
        ],
      ),
    );
  }
}
