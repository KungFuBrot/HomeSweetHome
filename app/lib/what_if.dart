/// Changes to try out with one tap, and what to do next.
library;

import 'plan.dart';
import 'planner.dart';
import 'steps.dart';
import 'texts.dart';

/// Something that can be switched on and off to see what it does.
class WhatIf {
  const WhatIf(this.name, {required this.isOn, required this.set});

  final String Function(Texts t) name;
  final bool Function(Plan p) isOn;
  final void Function(Plan p, bool on) set;
}

final whatIfs = [
  WhatIf((t) => t('Ohne Makler', 'No estate agent'), isOn: (p) => p.agent == 0, set: (p, on) => p.agent = on ? 0 : usualAgentFee),
  WhatIf((t) => t('Förderkredit', 'Subsidised loan'), isOn: (p) => p.kfwLoan > 0, set: (p, on) => p.kfwLoan = on ? p.oldHouse.maxLoan : 0),
  WhatIf((t) => t('Ohne Rentengrenze', 'No retirement limit'), isOn: (p) => !p.untilRetirement, set: (p, on) => p.untilRetirement = !on),
];

class Tip {
  const Tip(this.title, this.text, {this.gain = 0, this.highOnly = false, this.step, this.urgent = false, this.last = false});

  final String title, text;

  /// Euros more for the house.
  final double gain;

  /// [gain] only applies at high risk; at medium risk something else is the limit.
  final bool highOnly;
  final PlanStep? step;

  /// [last] is for what helps but should only be done if nothing else does.
  final bool urgent, last;
}

/// What helps most, the largest effect first. Like in the first version, measured at medium risk.
List<Tip> tipsFor(Planner planner, Texts t) {
  final plan = planner.plan, r = planner.result, g = r.basics, medium = r.scenarios[1], high = r.scenarios[2];
  final byCapital = medium.limit == Limit.capital;
  final left = g.allIncome - g.spending;
  final tips = <Tip>[];

  (double, double, Result) effect(void Function(Plan p) change) {
    final other = plan.copy();
    change(other);
    final result = calculate(other);
    return (result.scenarios[1].price - medium.price, result.scenarios[2].price - high.price, result);
  }

  bool highOnly((double, double, Result) e) => e.$1 < 500 && e.$2 >= 500;
  double best((double, double, Result) e) => highOnly(e) ? e.$2 : (e.$1 > 0 ? e.$1 : 0);

  if (byCapital && medium.capitalMissing > 0) {
    final months = left > 0 ? (medium.capitalMissing / left).ceil() : 0;
    tips.add(
      Tip(
        t('Eigenkapital aufbauen', 'Save more of your own money'),
        t('Das Eigenkapital ist der Engpass, nicht die Rate. Mit ${t.money(medium.capitalMissing)} mehr wären ${t.money(medium.priceWithCapital)} möglich.', 'Your own money is the limit, not the instalment. With ${t.money(medium.capitalMissing)} more, ${t.money(medium.priceWithCapital)} would be possible.') +
            (months > 0
                ? t(
                    ' Bei ${t.money(left)} Überschuss im Monat dauert das ${months == 1 ? 'etwa einen Monat' : 'etwa $months Monate'}.',
                    ' With ${t.money(left)} left over a month, that takes about ${months == 1 ? 'a month' : '$months months'}.',
                  )
                : ''),
        gain: medium.priceWithCapital - medium.price,
        step: PlanStep.savings,
      ),
    );
  }

  final second = plan.income.indexWhere((i) => i.amount == 0 && !i.yearly);
  if (second >= 0) {
    final e = effect((p) => p.income[second].amount = 1000);
    final name = plan.income[second].name;
    tips.add(
      Tip(
        t('Zweites Einkommen', 'Second income'),
        e.$1 < 500 && byCapital
            ? t('1.000 € im Monat bei „$name“ helfen erst über die Zeit, weil gerade das Eigenkapital begrenzt: Ihr könntet ${t.money(left + 1000)} statt ${t.money(left)} im Monat sparen.', '€1,000 a month for “$name” help only over time, as your own money is the limit: you could save ${t.money(left + 1000)} instead of ${t.money(left)} a month.')
            : t('Mit 1.000 € netto im Monat bei „$name“ läge der Kaufpreis bei ${t.money(e.$3.scenarios[1].price)}.', 'With €1,000 a month after tax for “$name”, the price could be ${t.money(e.$3.scenarios[1].price)}.'),
        gain: best(e),
        highOnly: highOnly(e),
        step: PlanStep.income,
      ),
    );
  }

  if (plan.agent > 0) {
    final e = effect((p) => p.agent = 0);
    tips.add(
      Tip(
        t('Ohne Makler kaufen', 'Buy without an agent'),
        t('Die Provision von ${t.short(plan.agent)} % geht vom Eigenkapital ab. Privatverkäufe findet ihr über Kleinanzeigen, ohne-makler.net, Zeitungen und Nachfragen vor Ort.', "The agent's fee of ${t.short(plan.agent)}% comes out of your own money. Private sales can be found on Kleinanzeigen, ohne-makler.net, in newspapers and by asking around."),
        gain: best(e),
        highOnly: highOnly(e),
        step: PlanStep.house,
      ),
    );
  }

  if (plan.kfwLoan == 0 && plan.oldHouse.children > 0) {
    final e = effect((p) => p.kfwLoan = p.oldHouse.maxLoan), open = openConditions(plan.oldHouse, t);
    tips.add(
      Tip(
        t('„Jung kauft Alt“ prüfen', 'Check “Jung kauft Alt”'),
        t('Bis ${t.money(plan.oldHouse.maxLoan)} zu niedrigen Zinsen für Familien, die ein altes Haus sanieren.', 'Up to ${t.money(plan.oldHouse.maxLoan)} at low interest for families who renovate an old house.') +
            (open.isEmpty ? t(' Der Antrag muss vor dem Kaufvertrag gestellt sein.', ' You have to apply before signing the purchase contract.') : t(' Noch offen: ${open.join(', ')}.', ' Still open: ${open.join(', ')}.')),
        gain: best(e),
        highOnly: highOnly(e),
        step: PlanStep.support,
      ),
    );
  }

  final expense = plan.expenses.indexWhere((e) => !e.endsWithPurchase && e.amount >= 100);
  if (expense >= 0) {
    final e = effect((p) => p.expenses[expense].amount -= 100);
    tips.add(
      Tip(
        t('Feste Ausgaben senken', 'Cut fixed expenses'),
        t('So viel bringen schon 100 € weniger im Monat. Versicherungen, Verträge und Abos sind der schnellste Weg.', 'That is what €100 less a month already do. Insurance, contracts and subscriptions are the quickest way.'),
        gain: best(e),
        highOnly: highOnly(e),
        step: PlanStep.expenses,
      ),
    );
  }

  final late_ = r.scenarios.where((s) => s.possible && !s.doneBeforeRetirement).length;
  if (late_ > 0) {
    tips.add(
      Tip(
        t('Laufzeit bis zur Rente klären', 'Settle how long the loan runs'),
        t('Das Darlehen läuft über den Rentenbeginn von ${g.firstName} hinaus. Klärt, wovon ihr die Rate dann bezahlt.', 'The loan runs on after ${g.firstName} retires. Settle how you will pay the instalment then.'),
        step: PlanStep.retirement,
        urgent: true,
      ),
    );
  }

  if (medium.reserve > 0 && byCapital) {
    final e = effect((p) => p.reserveMonths[1] = p.reserveMonths[1] > 1 ? p.reserveMonths[1] - 1 : 0);
    tips.add(
      Tip(
        t('Notgroschen bewusst festlegen', 'Decide on the reserve'),
        t('Das bringt ein Monat weniger Rücklage. Kürzt hier zuletzt: Sie rettet euch bei Jobverlust oder kaputter Heizung.', 'That is what one month less of reserve does. Cut here last: it saves you if a job is lost or the heating breaks.'),
        gain: e.$1 > 0 ? e.$1 : 0,
        step: PlanStep.savings,
        last: true,
      ),
    );
  }

  // Urgent first, then what helps in the balanced calculation, then what helps only in the stretched one.
  int rank(Tip x) => x.urgent ? 0 : (x.last ? 3 : (x.highOnly ? 2 : 1));
  tips.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : b.gain.compareTo(a.gain));
  return tips;
}
