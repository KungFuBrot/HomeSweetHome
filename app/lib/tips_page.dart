/// What to do next, the largest effect first.
library;

import 'package:material_ui/material_ui.dart';

import 'planner.dart';
import 'services.dart';
import 'steps.dart';
import 'texts.dart';
import 'ui.dart';
import 'viewing_page.dart';
import 'what_if.dart';

class TipsPage extends StatelessWidget {
  const TipsPage({super.key, required this.services});

  final Services services;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return ListenableBuilder(
      listenable: services.planner,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          RowPanel(
            children: [
              LinkRow(
                icon: Icons.checklist,
                title: t('Checkliste für die Besichtigung', 'Checklist for the viewing'),
                text: t('Was ihr euch ansehen und fragen solltet', 'What to look at and what to ask'),
                onTap: () => openViewing(context, services.planner),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Heading(t('Mehr Haus fürs Geld', 'More house for the money')),
          const SizedBox(height: 6),
          Text(t('Was euren Kaufpreis am meisten hebt, bei mittlerem Risiko gerechnet.', 'What raises your price the most, calculated at medium risk.'), style: mutedText),
          const SizedBox(height: 14),
          for (final tip in tipsFor(services.planner, t)) _tip(context, tip, services.planner, t),
          const SizedBox(height: 10),
          Heading(t('Vor der Unterschrift', 'Before you sign')),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final text in [
                  t('Haus mit einem Gutachter ansehen. Das kostet einige Hundert Euro und kann Zehntausende sparen.', 'View the house with a surveyor. It costs a few hundred euros and can save tens of thousands.'),
                  t('Energieausweis, Baujahr der Heizung und echte Verbrauchswerte zeigen lassen.', 'Ask for the energy certificate, the age of the heating and the real consumption.'),
                  t('Förderung beantragen, bevor ihr den Kaufvertrag unterschreibt.', 'Apply for subsidies before you sign the purchase contract.'),
                  t('Erst mit der schriftlichen Zusage der Bank zum Notar gehen.', 'Go to the notary only with the written commitment of the bank.'),
                  t('Doppelte Wohnkosten in der Übergangszeit einplanen.', 'Plan for paying rent and loan at the same time for a while.'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.check_circle_outline, size: 20, color: Palette.accent)),
                        const SizedBox(width: 10),
                        Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _tip(BuildContext context, Tip tip, Planner planner, Texts t) => Panel(
    onTap: tip.step == null ? null : () => openStep(context, planner, tip.step!),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tip.title, style: titleText),
        const SizedBox(height: 7),
        if (tip.urgent)
          Tag(t('Risiko', 'Risk'), color: Palette.riskText[2], icon: Icons.warning_amber)
        else if (tip.gain > 500)
          Tag('+${t.money((tip.gain / 1000).round() * 1000)}${tip.highOnly ? t(', nur bei hohem Risiko', ', only at high risk') : ''}', color: tip.highOnly ? Palette.muted : Palette.accent),
        const SizedBox(height: 7),
        Text(tip.text, style: mutedText),
      ],
    ),
  );
}
