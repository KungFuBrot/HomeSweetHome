/// The start page: how expensive the house may be.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'charts.dart';
import 'fields.dart';
import 'plan.dart';
import 'planner.dart';
import 'quick_start.dart';
import 'services.dart';
import 'steps.dart';
import 'texts.dart';
import 'ui.dart';
import 'what_if.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key, required this.services});

  final Services services;

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> with AutomaticKeepAliveClientMixin {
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
        final result = _planner.result, basis = _planner.basis, s = _planner.chosen;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            if (_planner.example) _ExampleNote(_planner),
            _Answer(planner: _planner),
            if (basis == ownInstalment) _OwnRate(_planner),
            if (s.possible)
              Panel(
                child: Column(
                  children: [
                    Fact(t('Monatsrate', 'Instalment'), t.money(s.monthly), strong: true),
                    Fact(t('Rate plus Hauskosten', 'Instalment plus house costs'), t.money(s.housing), note: t('heute zahlt ihr ${t.money(result.basics.ending)} fürs Wohnen', 'today you pay ${t.money(result.basics.ending)} for housing')),
                    Fact(t('Darlehen', 'Loan'), t.money(s.loan)),
                    Fact(t('Eigenkapital', 'Own money'), t.money(s.capitalUsed), note: t('davon ${t.money(s.extras)} Kaufnebenkosten', 'of that ${t.money(s.extras)} for extra costs')),
                    Fact(t('Abbezahlt nach', 'Paid off after'), t.years(s.years)),
                  ],
                ),
              ),
            Heading(t('Im Vergleich', 'Compared')),
            const SizedBox(height: 8),
            Panel(
              child: Bars(
                onTap: (k) => _planner.set(() => _planner.basis = k),
                [
                  for (var k = 0; k <= ownInstalment; k++)
                    BarRow(
                      k == ownInstalment ? t('Eure Rate', 'Your rate') : t('Risiko ${riskName(k, t)}', '${_capital(riskName(k, t))} risk'),
                      t.money(_planner.scenarioOf(k).roundPrice),
                      [(max(0, _planner.scenarioOf(k).price), Palette.risk[k])],
                      marked: k == basis,
                    ),
                ],
              ),
            ),
            Heading(t('Schnell ausprobieren', 'Try out quickly')),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final w in whatIfs) _whatIf(w, t)]),
            const SizedBox(height: 22),
            Heading(t('Eure Zahlen', 'Your figures')),
            const SizedBox(height: 10),
            RowPanel(children: [for (final step in PlanStep.own) _step(step, t)]),
            Heading(t('So wird gerechnet', 'How it is calculated')),
            const SizedBox(height: 10),
            RowPanel(children: [for (final step in PlanStep.calculated) _step(step, t)]),
            Text(
              t('Eine Rechenhilfe mit vereinfachten Annahmen, keine Finanzierungs-, Steuer- oder Rechtsberatung. Zins und Kredithöhe legt die Bank fest.', 'A calculator with simplified assumptions, not financial, tax or legal advice. The bank decides on interest and loan.'),
              style: mutedText.copyWith(fontSize: 13),
            ),
          ],
        );
      },
    );
  }

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  Widget _step(PlanStep step, Texts t) => LinkRow(icon: step.icon, title: step.title(t), text: step.about(t), trailing: step.result(_planner, t), onTap: () => openStep(context, _planner, step));

  Widget _whatIf(WhatIf w, Texts t) {
    final on = w.isOn(_planner.plan);
    var text = w.name(t);
    if (!on) {
      final gain = _planner.priceWith((p) => w.set(p, true)) - _planner.chosen.price;
      if (gain.abs() >= 500) text += '  ${gain > 0 ? '+' : ''}${t.money((gain / 1000).round() * 1000)}';
    }
    return Pill(text, selected: on, icon: on ? Icons.check : null, onTap: () => _planner.edit((p) => w.set(p, !on)));
  }
}

/// The answer to the question the app is made for.
class _Answer extends StatelessWidget {
  const _Answer({required this.planner});

  final Planner planner;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), basis = planner.basis, s = planner.chosen;
    return Panel(
      border: Palette.risk[basis].withValues(alpha: 0.55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('So viel darf euer Haus kosten', 'Your house may cost this much'), style: const TextStyle(fontSize: 15, color: Palette.muted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(s.possible ? t.money(s.roundPrice) : t('Kein Kauf möglich', 'No purchase possible'), style: TextStyle(fontSize: s.possible ? 42 : 28, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
          ),
          const SizedBox(height: 6),
          Text(_why(s, t), style: mutedText),
          const SizedBox(height: 14),
          Text(t('Risiko', 'Risk'), style: mutedText.copyWith(fontSize: 13)),
          const SizedBox(height: 6),
          Choice<int>(selected: basis, options: {for (var k = 0; k <= ownInstalment; k++) k: riskName(k, t)}, onChanged: (k) => planner.set(() => planner.basis = k)),
          const SizedBox(height: 10),
          Text(_about(basis, t), style: mutedText.copyWith(fontSize: 13.5)),
        ],
      ),
    );
  }

  static String _why(Scenario s, Texts t) {
    if (!s.possible) return s.rate <= 0 ? t('Nach Leben und Hauskosten bleibt nichts für eine Rate.', 'Nothing is left for an instalment after living and house costs.') : t('Nach Notgroschen und Umzug bleibt kein Eigenkapital.', 'No own money is left after reserve and moving.');
    return s.limit == Limit.rate ? t('Begrenzt durch die Monatsrate', 'Limited by the instalment') : t('Begrenzt durch das Eigenkapital', 'Limited by your own money');
  }

  static String _about(int k, Texts t) => [
    t('Vorsichtig gerechnet: nur sicheres Einkommen, hohe Rücklagen, viel Eigenkapital, lange Zinsbindung.', 'Calculated carefully: only safe income, a large reserve, much of your own money, interest fixed for long.'),
    t('Ausgewogen: Sonderzahlungen zählen zum Teil, solide Rücklagen, etwas Eigenkapital.', 'Balanced: extra pay counts in part, a solid reserve, some of your own money.'),
    t('Ausgereizt: alles Einkommen verplant, kleine Rücklagen, der Preis wird fast ganz finanziert.', 'Stretched: all income planned in, a small reserve, nearly the whole price financed.'),
    t('Ihr gebt die Rate vor, die App rechnet zurück auf den Preis.', 'You set the instalment, the app works back to the price.'),
  ][k];
}

/// The slider for the instalment the family would like to pay.
class _OwnRate extends StatelessWidget {
  const _OwnRate(this.planner);

  final Planner planner;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), r = planner.result, own = r.own, plan = planner.plan;
    final top = max(1000.0, (max(r.scenarios[2].maxRate * 1.25, plan.ownRate) / 100).ceil() * 100.0);
    final hints = [
      if (own.possible && own.limit == Limit.capital)
        t('Mehr Rate bringt nichts mehr: Das Eigenkapital begrenzt, dafür genügen ${t.money(own.monthly)}.', 'A higher instalment changes nothing: your own money is the limit, ${t.money(own.monthly)} are enough for that.'),
      if (r.ownAboveLimit > 1) t('Achtung: ${t.money(r.ownAboveLimit)} mehr, als bei Risiko „${riskName(plan.ownBasis, t)}“ tragbar ist.', 'Careful: ${t.money(r.ownAboveLimit)} more than affordable at ${riskName(plan.ownBasis, t)} risk.'),
    ];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(t('Eure Wunschrate', 'The instalment you would like'), style: titleText)),
              Text(t.money(plan.ownRate), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Palette.accent)),
            ],
          ),
          Slider(
            value: plan.ownRate.clamp(0, top),
            max: top,
            divisions: (top / 10).round(),
            label: t.money(plan.ownRate),
            semanticFormatterCallback: t.money,
            onChanged: (v) => planner.edit((p) => p.ownRate = (v / 10).round() * 10),
          ),
          Fact(t('Bleibt im Monat übrig', 'Left over per month'), t.money(r.ownLeft)),
          for (final hint in hints) Padding(padding: const EdgeInsets.only(top: 6), child: Text(hint, style: const TextStyle(fontSize: 14, height: 1.4, color: Palette.warn))),
          const SizedBox(height: 12),
          Text(t('Alles andere wie bei Risiko', 'Everything else as at risk'), style: mutedText),
          const SizedBox(height: 6),
          Choice<int>(selected: plan.ownBasis, options: {for (var k = 0; k < risks; k++) k: riskName(k, t)}, onChanged: (k) => planner.edit((p) => p.ownBasis = k)),
        ],
      ),
    );
  }
}

class _ExampleNote extends StatelessWidget {
  const _ExampleNote(this.planner);

  final Planner planner;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Panel(
      border: Palette.accent.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HouseMark(size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(t('Hier rechnet noch eine erfundene Familie', 'These are the figures of an invented family'), style: titleText)),
            ],
          ),
          const SizedBox(height: 8),
          Text(t('Mit acht Angaben seht ihr eure eigenen Zahlen. Sie bleiben auf dem Gerät.', 'Eight answers show your own figures. They stay on the device.'), style: mutedText),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => QuickStartPage(planner: planner))),
              child: Text(t('Eigene Zahlen eingeben', 'Enter your own figures')),
            ),
          ),
        ],
      ),
    );
  }
}
