/// The steps of the calculation: what they are called, what they result in, and their pages.
library;

import 'package:material_ui/material_ui.dart';

import 'charts.dart';
import 'edit_sheets.dart';
import 'fields.dart';
import 'plan.dart';
import 'planner.dart';
import 'texts.dart';
import 'ui.dart';

enum PlanStep {
  income(Icons.payments_outlined),
  expenses(Icons.receipt_long_outlined),
  savings(Icons.savings_outlined),
  house(Icons.home_outlined),
  rate(Icons.calendar_month_outlined),
  loan(Icons.account_balance_outlined),
  price(Icons.sell_outlined),
  stress(Icons.trending_up),
  retirement(Icons.elderly),
  support(Icons.volunteer_activism_outlined);

  const PlanStep(this.icon);
  final IconData icon;

  /// What the family enters; the rest is calculated from it.
  static const own = [income, expenses, savings, house];
  static const calculated = [rate, loan, price, stress, retirement, support];

  String title(Texts t) => switch (this) {
    income => t('Einkommen', 'Income'),
    expenses => t('Ausgaben', 'Expenses'),
    savings => t('Eigenkapital', 'Savings'),
    house => t('Haus und Nebenkosten', 'House and extra costs'),
    rate => t('Tragbare Monatsrate', 'Affordable instalment'),
    loan => t('Kredit und Zinsen', 'Loan and interest'),
    price => t('Maximaler Kaufpreis', 'Highest price'),
    stress => t('Stresstest', 'Stress test'),
    retirement => t('Bis zur Rente abbezahlt?', 'Paid off by retirement?'),
    support => t('Förderkredit „Jung kauft Alt“', 'Subsidised loan “Jung kauft Alt”'),
  };

  /// The result in short, at medium risk where the levels differ.
  String result(Planner planner, Texts t) {
    final r = planner.result, m = r.scenarios[1];
    return switch (this) {
      income => t.money(r.basics.allIncome),
      expenses => t.money(r.basics.spending),
      savings => t.money(r.basics.allAssets),
      house => t.percent(r.basics.extra),
      rate => t.money(m.maxRate),
      loan => t.money(m.maxLoan),
      price => t.money(m.roundPrice),
      stress => m.laterRate > 0 ? t.money(m.laterRate) : '–',
      retirement => m.loan <= 0 ? '–' : (m.doneBeforeRetirement ? t('ja', 'yes') : t('nein', 'no')),
      support => planner.plan.kfwLoan > 0 ? t.money(planner.plan.kfwLoan) : t('aus', 'off'),
    };
  }

  String about(Texts t) => switch (this) {
    income => t('netto im Monat', 'after tax, per month'),
    expenses => t('heute im Monat', 'per month today'),
    savings => t('gesamtes Vermögen', 'all savings'),
    house => t('auf den Kaufpreis obendrauf', 'on top of the price'),
    rate => t('bei mittlerem Risiko', 'at medium risk'),
    loan => t('höchstens, bei mittlerem Risiko', 'at most, at medium risk'),
    price => t('bei mittlerem Risiko', 'at medium risk'),
    stress => t('Rate nach der Zinsbindung', 'Instalment after the fixed period'),
    retirement => t('bei mittlerem Risiko', 'at medium risk'),
    support => t('KfW-Programm 308', 'KfW programme 308'),
  };
}

Future<void> openStep(BuildContext context, Planner planner, PlanStep step) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StepPage(planner: planner, step: step)));

class StepPage extends StatelessWidget {
  const StepPage({super.key, required this.planner, required this.step});

  final Planner planner;
  final PlanStep step;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(step.title(t))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: planner,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: _content(context, t)),
        ),
      ),
    );
  }

  Plan get _plan => planner.plan;
  Result get _r => planner.result;
  void _edit(void Function(Plan p) change) => planner.edit(change);

  List<Widget> _content(BuildContext context, Texts t) => switch (step) {
    PlanStep.income => _income(context, t),
    PlanStep.expenses => _expenses(context, t),
    PlanStep.savings => _savings(context, t),
    PlanStep.house => _house(t),
    PlanStep.rate => _rate(t),
    PlanStep.loan => _loan(t),
    PlanStep.price => _price(t),
    PlanStep.stress => _stress(t),
    PlanStep.retirement => _retirement(context, t),
    PlanStep.support => _support(t),
  };

  Widget _intro(String text) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(text, style: const TextStyle(fontSize: 15, height: 1.5)));

  RiskRow _row(String label, double Function(Scenario s) value, Texts t, {bool strong = false, String Function(double)? show}) =>
      RiskRow(label, [for (final s in _r.scenarios) (show ?? t.money)(value(s))], strong: strong);

  RiskFields _fields(String label, List<double> values, {double high = 1e7}) => RiskFields(label: label, values: values, high: high, onChanged: (k, v) => _edit((_) => values[k] = v));

  /// Lines of the plan with a button to add another.
  Widget _lines(List<Widget> rows, String add, VoidCallback onAdd) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final row in rows) ...[row, const Divider(indent: 16)],
        ListTile(
          leading: const Icon(Icons.add, color: Palette.accent),
          title: Text(add, style: const TextStyle(color: Palette.accent, fontWeight: FontWeight.w600)),
          onTap: onAdd,
        ),
      ],
    ),
  );

  Widget _line(String name, String? note, String value, VoidCallback onTap) => ListTile(
    title: Text(name, style: const TextStyle(fontSize: 15.5, height: 1.3)),
    subtitle: note == null ? null : Text(note, style: const TextStyle(fontSize: 13, color: Palette.muted)),
    trailing: Text(value, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
    onTap: onTap,
  );

  static String _counted(List<double> counted, Texts t) => counted.every((c) => c == 100)
      ? t('zählt immer voll', 'always counts fully')
      : (counted.every((c) => c == 0) ? t('zählt nicht mit', 'does not count') : t('zählt zu ${counted.map(t.short).join(' / ')} %', 'counts ${counted.map(t.short).join(' / ')}%'));

  // ---------------------------------------------------------------- what the family enters

  List<Widget> _income(BuildContext context, Texts t) => [
    _intro(t('Tippt auf eine Zeile, um sie zu ändern. Alle Beträge sind netto.', 'Tap a line to change it. All amounts are after tax.')),
    _lines(
      [
        for (final line in _plan.income)
          _line(line.name, [if (line.yearly) t('im Jahr', 'per year'), _counted(line.counted, t)].join(' · '), t.money(line.amount), () => editIncome(context, planner, line)),
      ],
      t('Einnahme hinzufügen', 'Add income'),
      () {
        final line = Income(t('Neue Einnahme', 'New income'), 0);
        _edit((p) => p.income.add(line));
        editIncome(context, planner, line);
      },
    ),
    RiskTable([_row(t('Davon zählt im Monat', 'Counts per month'), (s) => s.income, t, strong: true)]),
    MoreText(
      t('Warum zählt nicht alles?', 'Why does not everything count?'),
      t(
        'Gehalt und Kindergeld kommen jeden Monat. Steuererstattung, 13. Gehalt und Urlaubsgeld kommen einmal im Jahr und schwanken; Banken rechnen sie oft nicht oder nur teilweise an. Je vorsichtiger die Rechnung, desto weniger davon wird verplant. Was nicht zählt, bleibt euch für Urlaub, Rücklagen oder Sondertilgungen.',
        'Salary and child benefit arrive every month. Tax refunds, a 13th salary and holiday pay come once a year and vary; banks often count them only in part or not at all. The more careful the calculation, the less of them is planned in. What does not count is left for holidays, savings or extra repayments.',
      ),
    ),
  ];

  List<Widget> _expenses(BuildContext context, Texts t) => [
    _intro(t('Die Miete fällt nach dem Kauf weg, alles andere läuft weiter.', 'The rent ends with the purchase, everything else goes on.')),
    _lines(
      [
        for (final line in _plan.expenses) _line(line.name, line.endsWithPurchase ? t('fällt nach dem Kauf weg', 'ends with the purchase') : null, t.money(line.amount), () => editExpense(context, planner, line)),
      ],
      t('Ausgabe hinzufügen', 'Add expense'),
      () {
        final line = Expense(t('Neue Ausgabe', 'New expense'), 0);
        _edit((p) => p.expenses.add(line));
        editExpense(context, planner, line);
      },
    ),
    Panel(
      child: Column(
        children: [
          Fact(t('Ausgaben heute', 'Expenses today'), t.money(_r.basics.spending)),
          Fact(t('fällt nach dem Kauf weg', 'end with the purchase'), t.money(-_r.basics.ending)),
          const Divider(),
          Fact(t('Lebenshaltung ohne Miete', 'Living without rent'), t.money(_r.basics.living), strong: true),
        ],
      ),
    ),
    MoreText(
      t('Was sich durch den Umzug ändern kann', 'What moving may change'),
      t('Ein zweites Auto, längere Wege, andere Kita-Kosten oder eine teurere Hausratversicherung: Tragt es hier gleich mit ein.', 'A second car, longer ways, different day care costs or a more expensive home insurance: enter them here right away.'),
    ),
  ];

  List<Widget> _savings(BuildContext context, Texts t) => [
    _intro(t('Nicht das ganze Vermögen kann in den Kauf fließen: Ein Notgroschen und Geld für den Umzug bleiben liegen.', 'Not all savings can go into the purchase: a reserve and money for moving stay untouched.')),
    _lines(
      [for (final line in _plan.assets) _line(line.name, _counted(line.counted, t), t.money(line.amount), () => editAsset(context, planner, line))],
      t('Vermögen hinzufügen', 'Add savings'),
      () {
        final line = Asset(t('Neues Vermögen', 'New savings'), 0);
        _edit((p) => p.assets.add(line));
        editAsset(context, planner, line);
      },
    ),
    RiskTable([
      _row(t('Angesetztes Vermögen', 'Savings that count'), (s) => s.assets, t),
      _fields(t('Notgroschen: so viele Monatsausgaben', 'Reserve: this many months of spending'), _plan.reserveMonths, high: 36),
      _row(t('− Notgroschen', '− Reserve'), (s) => s.reserve, t),
      _fields(t('− Umzug, Renovierung, Küche, Möbel in €', '− Moving, renovation, kitchen, furniture in €'), _plan.moving),
      _row(t('= Eigenkapital für den Kauf', '= Own money for the purchase'), (s) => s.capital, t, strong: true),
    ]),
    MoreText(
      t('Warum manches nicht zählt', 'Why some of it does not count'),
      t(
        'Betriebsrenten sind bis zur Rente gebunden. Genossenschaftsanteile und Kaution kommen erst nach dem Auszug zurück. Beim Depot schwanken die Kurse und auf Gewinne fällt Steuer an, deshalb setzt die vorsichtige Rechnung nur 80 % an. Geld aus der Familie zählt nur voll, wenn es fest zugesagt ist.',
        'Company pensions are tied up until retirement. Cooperative shares and the deposit come back after you have moved out. Share prices vary and gains are taxed, so the careful calculation counts only 80%. Money from the family counts fully only if it is a firm promise.',
      ),
    ),
  ];

  List<Widget> _house(Texts t) => [
    Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PickField<String>(
            label: t('Bundesland', 'State'),
            value: _plan.state,
            options: {for (final code in stateNames.keys) code: '${stateNames[code]} (${t.short(transferTax[code]!)} %)'},
            onChanged: (code) => _edit(
              (p) => p
                ..state = code
                ..tax = transferTax[code]!,
            ),
          ),
          const SizedBox(height: 14),
          NumberField(label: t('Wohnfläche', 'Living space'), unit: 'm²', high: 2000, value: _plan.area, onChanged: (v) => _edit((p) => p.area = v)),
        ],
      ),
    ),
    Heading(t('Kosten beim Kauf', 'Costs of the purchase')),
    const SizedBox(height: 10),
    Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NumberField(label: t('Grunderwerbsteuer', 'Property transfer tax'), unit: '%', high: 15, value: _plan.tax, onChanged: (v) => _edit((p) => p.tax = v)),
          const SizedBox(height: 14),
          NumberField(label: t('Notar und Grundbuch', 'Notary and land register'), unit: '%', high: 10, value: _plan.notary, onChanged: (v) => _edit((p) => p.notary = v)),
          const SizedBox(height: 14),
          NumberField(label: t('Makler, euer Anteil', "Estate agent's fee, your share"), unit: '%', high: 10, value: _plan.agent, onChanged: (v) => _edit((p) => p.agent = v)),
          const SizedBox(height: 10),
          Fact(t('Zusammen', 'Together'), t.percent(_r.basics.extra, 2), strong: true),
          Fact(t('Bei 250.000 € Kaufpreis', 'For a price of €250,000'), t.money(250000 * _r.basics.extra)),
        ],
      ),
    ),
    Heading(t('Laufende Kosten im Monat', 'Running costs per month')),
    const SizedBox(height: 10),
    RiskTable([
      _fields(t('Betriebskosten in € pro m²', 'Running costs in € per m²'), _plan.running, high: 30),
      _fields(t('Rücklage für Reparaturen in € pro m²', 'Savings for repairs in € per m²'), _plan.upkeep, high: 30),
      _row(t('Zusammen im Monat', 'Together per month'), (s) => s.houseCosts, t, strong: true),
    ]),
    MoreText(
      t('Womit ihr rechnen solltet', 'What to expect'),
      t(
        'Banken finanzieren die Nebenkosten in der Regel nicht mit; sie kommen aus dem Eigenkapital. Heizung, Wasser, Müll, Grundsteuer, Versicherung und Wartung kosten meist 2,50 bis 3,50 € pro Quadratmeter, ohne Strom und Internet. Als Rücklage gilt mindestens 1 €, bei älteren Häusern eher 1,50 bis 2 €. Fragt bei der Besichtigung nach den echten Verbrauchswerten.',
        'Banks usually do not finance the extra costs; they come out of your own money. Heating, water, waste, property tax, insurance and maintenance mostly cost €2.50 to €3.50 per square metre, without electricity and internet. Save at least €1 for repairs, with older houses rather €1.50 to €2. Ask for the real consumption when you view a house.',
      ),
    ),
  ];

  // ---------------------------------------------------------------- what follows from it

  List<Widget> _rate(Texts t) {
    final all = _r.basics.allIncome;
    return [
      _intro(t('Was nach Leben, Hauskosten und Puffer übrig bleibt, kann in die Rate fließen. Zusätzlich gilt eine Obergrenze.', 'What is left after living, house costs and a buffer can go into the instalment. There is also an upper limit.')),
      RiskTable([
        _row(t('Anrechenbares Einkommen', 'Income that counts'), (s) => s.income, t),
        _row(t('− Lebenshaltung ohne Miete', '− Living without rent'), (_) => _r.basics.living, t),
        _row(t('− Laufende Hauskosten', '− Running costs of the house'), (s) => s.houseCosts, t),
        _fields(t('− Puffer für Unvorhergesehenes in €', '− Buffer for surprises in €'), _plan.buffer),
        _row(t('= Rate, die das Budget hergibt', '= Instalment the budget allows'), (s) => s.rateFromBudget, t),
        _fields(t('Obergrenze: Anteil am Einkommen in %', 'Upper limit: share of the income in %'), _plan.share, high: 100),
        _row(t('Das sind', 'That is'), (s) => s.rateFromShare, t),
        _row(t('Tragbare Monatsrate', 'Affordable instalment'), (s) => s.maxRate, t, strong: true),
      ]),
      Heading(t('Wohin das Einkommen fließt', 'Where the income goes')),
      const SizedBox(height: 8),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Legend([(t('Leben', 'Living'), _parts[0]), (t('Haus', 'House'), _parts[1]), (t('Rate', 'Instalment'), _parts[2]), (t('frei', 'free'), _parts[3])]),
            Bars(most: all, [
              for (final (k, s) in _r.scenarios.indexed)
                BarRow(riskName(k, t), t('${t.money(all - _r.basics.living - s.houseCosts - s.monthly)} frei', '${t.money(all - _r.basics.living - s.houseCosts - s.monthly)} free'), [
                  (_r.basics.living, _parts[0]),
                  (s.houseCosts, _parts[1]),
                  (s.monthly, _parts[2]),
                  (all - _r.basics.living - s.houseCosts - s.monthly, _parts[3]),
                ]),
            ]),
          ],
        ),
      ),
      Text(t('Heute zahlt ihr ${t.money(_r.basics.ending)} im Monat fürs Wohnen.', 'Today you pay ${t.money(_r.basics.ending)} a month for housing.'), style: mutedText),
    ];
  }

  /// Parts of the income: living, house, instalment, free. Not the colours of the risks.
  static const _parts = [Color(0xFF6F7C92), Color(0xFF9085E9), Color(0xFF199E70), Color(0xFF343A47)];

  List<Widget> _loan(Texts t) {
    final years = [for (var y = 0; y <= _lastYear; y++) y];
    return [
      _intro(t('Darlehen = Jahresrate ÷ (Zins + Tilgung). Tragt die Zinsen aus echten Angeboten ein, sobald ihr welche habt.', 'Loan = yearly instalment ÷ (interest + repayment). Enter the interest of real offers as soon as you have some.')),
      RiskTable([
        _row(t('Tragbare Rate im Monat', 'Affordable instalment per month'), (s) => s.rate, t),
        _fields(t('Sollzins in % pro Jahr', 'Interest in % per year'), _plan.interest, high: 20),
        _fields(t('Anfängliche Tilgung in % pro Jahr', 'First repayment in % per year'), _plan.repayment, high: 20),
        _row(t('Zins + Tilgung', 'Interest + repayment'), (s) => s.annuity, t, show: t.percent),
        _row(t('Maximales Darlehen', 'Largest loan'), (s) => s.maxLoan, t, strong: true),
        if (_r.basics.kfw) _row(t('davon Förderkredit', 'of that subsidised'), (s) => s.maxKfw, t),
        _fields(t('Zinsbindung in Jahren', 'Interest fixed for years'), _plan.fixedYears, high: 40),
      ]),
      if (_r.scenarios.any((s) => s.raisedRepayment))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t('Die Tilgung ist höher angesetzt, damit das Darlehen zum Rentenbeginn abbezahlt ist.', 'The repayment is raised so that the loan is paid off by retirement.'), style: mutedText),
        ),
      if (_r.scenarios.any((s) => s.loan > 0)) ...[
        Heading(t('So baut sich die Schuld ab', 'How the debt goes down')),
        const SizedBox(height: 8),
        Panel(
          child: TrendChart(
            periods: [for (final y in years) '$y'],
            yearOf: (p) => int.parse(p) % 5 == 0 ? p : '',
            periodName: (p) => p == '0' ? t('Beim Kauf', 'At the purchase') : t('Nach $p Jahren', 'After $p years'),
            restAt: 0,
            series: [
              for (final (k, s) in _r.scenarios.indexed)
                ChartSeries(riskName(k, t), Palette.risk[k], [for (final y in years) s.loan > 0 ? remainingDebt(s.loan, s.mixedInterest, s.monthly, y.toDouble()) : null]),
            ],
            format: t.money,
            axisFormat: (v) => t('${t.number(v / 1000)} T', '${t.number(v / 1000)}k'),
            fromZero: true,
            label: t('Restschuld über die Jahre', 'Debt over the years'),
          ),
        ),
        Text(t('In Tausend Euro, Jahre seit dem Kauf. Nach der Zinsbindung gilt ein neuer Zins.', 'In thousands of euros, years since the purchase. After the fixed period, new interest applies.'), style: mutedText),
      ],
      MoreText(
        t('Mehr oder weniger tilgen?', 'Repay more or less?'),
        t(
          'Mehr Tilgung bedeutet weniger Kredit, dafür seid ihr schneller schuldenfrei und habt am Ende der Zinsbindung weniger Restschuld. Eine längere Zinsbindung kostet etwas mehr, schützt aber länger vor steigenden Zinsen. Wer fast den ganzen Preis finanziert, zahlt einen Aufschlag.',
          'A higher repayment means a smaller loan, but you are free of debt sooner and owe less at the end of the fixed period. Fixing the interest for longer costs a little more but protects you longer against rising rates. Whoever finances nearly the whole price pays a surcharge.',
        ),
      ),
    ];
  }

  int get _lastYear {
    final longest = _r.scenarios.where((s) => s.loan > 0).fold(10.0, (m, s) => s.years.isFinite ? (s.years > m ? s.years : m) : 45.0);
    return ((longest.clamp(10, 45) / 5).ceil() * 5);
  }

  List<Widget> _price(Texts t) => [
    _intro(t('Zwei Grenzen gelten gleichzeitig: euer Monatsbudget und euer Eigenkapital. Die niedrigere entscheidet.', 'Two limits apply at once: your monthly budget and your own money. The lower one decides.')),
    RiskTable([
      _row(t('Maximales Darlehen', 'Largest loan'), (s) => s.maxLoan, t),
      _row(t('+ Eigenkapital', '+ Own money'), (s) => s.capital, t),
      _row(t('Das Monatsbudget trägt', 'The monthly budget allows'), (s) => s.priceFromRate, t),
      _fields(t('Mindestens so viel Eigenkapital im Preis in %', 'Own money in the price, at least in %'), _plan.minCapital, high: 100),
      _row(t('Das Eigenkapital reicht für', 'Your own money is enough for'), (s) => s.priceFromCapital, t, show: (v) => v.isFinite ? t.money(v) : t('jeden Preis', 'any price')),
      _row(t('Maximaler Kaufpreis', 'Highest price'), (s) => s.price, t, strong: true),
    ]),
    for (final (k, s) in _r.scenarios.indexed) RiskNote(k, _verdict(s, t)),
    const SizedBox(height: 8),
    Heading(t('Finanzierung bei diesem Preis', 'Financing at this price')),
    const SizedBox(height: 8),
    RiskTable([
      _row(t('Kaufpreis', 'Price'), (s) => s.price, t),
      _row(t('+ Kaufnebenkosten', '+ Extra costs'), (s) => s.extras, t),
      _row(t('− Eigenkapital', '− Own money'), (s) => s.capitalUsed, t),
      _row(t('= Darlehen', '= Loan'), (s) => s.loan, t, strong: true),
      _row(t('Monatsrate', 'Instalment'), (s) => s.monthly, t),
      _row(t('Rate plus Hauskosten', 'Instalment plus house costs'), (s) => s.housing, t),
      _row(t('Darlehen im Verhältnis zum Preis', 'Loan in relation to the price'), (s) => s.loanToPrice, t, show: t.percent),
    ]),
  ];

  static String _verdict(Scenario s, Texts t) {
    if (!s.possible) {
      return s.rate <= 0
          ? t('Kein Kauf möglich, weil keine Monatsrate übrig bleibt.', 'No purchase possible, as nothing is left for an instalment.')
          : t('Kein Kauf möglich, weil kein Eigenkapital übrig bleibt.', 'No purchase possible, as no own money is left.');
    }
    if (s.limit == Limit.capital) {
      return t(
        'Das Eigenkapital begrenzt. Mit ${t.money(s.capitalMissing)} mehr wären ${t.money(s.priceWithCapital)} möglich.',
        'Your own money is the limit. With ${t.money(s.capitalMissing)} more, ${t.money(s.priceWithCapital)} would be possible.',
      );
    }
    return t('Die Monatsrate begrenzt.', 'The instalment is the limit.');
  }

  List<Widget> _stress(Texts t) {
    final rates = [for (var z = 2.0; z <= 7.001; z += 0.25) z];
    final runs = [for (final z in rates) calculate(_plan, allInterest: z)];
    return [
      _intro(t('Was passiert, wenn die Zinsen steigen oder weniger Geld kommt?', 'What happens if interest rises or less money comes in?')),
      Panel(
        child: NumberField(label: t('Zins nach der Zinsbindung', 'Interest after the fixed period'), unit: '%', high: 20, value: _plan.laterInterest, onChanged: (v) => _edit((p) => p.laterInterest = v)),
      ),
      RiskTable([
        _row(t('Monatsrate heute', 'Instalment today'), (s) => s.monthly, t),
        _row(t('Restschuld nach der Zinsbindung', 'Debt after the fixed period'), (s) => s.debtAfterFixed, t),
        _row(t('Rate danach', 'Instalment afterwards'), (s) => s.laterRate, t),
        _row(t('Mehr im Monat', 'More per month'), (s) => s.laterExtra, t, strong: true),
        _row(t('Es fehlen im Monat, wenn nur das sichere Einkommen kommt', 'Missing per month if only the safe income arrives'), (s) => s.shortfall, t),
        _row(t('So lange reicht der Notgroschen dafür', 'The reserve covers that for'), (s) => s.monthsCovered, t, show: (v) => v.isFinite ? t('${v.floor()} Monate', '${v.floor()} months') : t('dauerhaft', 'always')),
      ]),
      Heading(t('Kaufpreis je nach Zins', 'Price depending on interest')),
      const SizedBox(height: 8),
      Panel(
        child: TrendChart(
          periods: [for (final z in rates) z.toStringAsFixed(2)],
          yearOf: (p) => p.endsWith('.00') ? '${p[0]} %' : '',
          periodName: (p) => t('Bei ${t.short(double.parse(p))} % Zins', 'At ${t.short(double.parse(p))}% interest'),
          restAt: rates.indexWhere((z) => z >= _plan.interest[1] - 0.125).clamp(0, rates.length - 1),
          series: [
            for (var k = 0; k < risks; k++) ChartSeries(riskName(k, t), Palette.risk[k], [for (final r in runs) r.scenarios[k].price]),
          ],
          format: (v) => t.money((v / 1000).round() * 1000),
          axisFormat: (v) => t('${t.number(v / 1000)} T', '${t.number(v / 1000)}k'),
          fromZero: true,
          label: t('Höchster Kaufpreis je nach Zins', 'Highest price depending on interest'),
        ),
      ),
      Text(t('In Tausend Euro.', 'In thousands of euros.'), style: mutedText),
    ];
  }

  List<Widget> _retirement(BuildContext context, Texts t) {
    final g = _r.basics;
    final all = [..._r.scenarios, _r.own];
    return [
      _intro(t('Mit der Rente sinkt das Einkommen. Banken wollen das Darlehen bis dahin möglichst getilgt sehen.', 'Income drops with retirement. Banks like to see the loan paid off by then.')),
      _lines(
        [
          for (final p in _plan.persons)
            _line(p.name, t('${_plan.yearOfPurchase - p.born} Jahre beim Kauf', '${_plan.yearOfPurchase - p.born} years at the purchase'), t('Rente ${p.born + _plan.retirementAge}', 'retires ${p.born + _plan.retirementAge}'), () => editPerson(context, planner, p)),
        ],
        t('Person hinzufügen', 'Add person'),
        () {
          if (_plan.persons.length > 3) return;
          final line = Person(t('Weitere Person', 'Another person'), 1990);
          _edit((p) => p.persons.add(line));
          editPerson(context, planner, line);
        },
      ),
      Panel(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: YearField(label: t('Jahr des Kaufs', 'Year of purchase'), value: _plan.yearOfPurchase, low: 2000, high: 2100, onChanged: (v) => _edit((p) => p.yearOfPurchase = v))),
                const SizedBox(width: 12),
                Expanded(child: YearField(label: t('Rente mit', 'Retirement at'), value: _plan.retirementAge, low: 40, high: 90, onChanged: (v) => _edit((p) => p.retirementAge = v))),
              ],
            ),
            const SizedBox(height: 6),
            YesNo(
              text: t('Darlehen bis zur Rente abbezahlen', 'Pay off the loan by retirement'),
              note: t('Hebt die Tilgung und senkt den Kaufpreis', 'Raises the repayment and lowers the price'),
              value: _plan.untilRetirement,
              onChanged: (v) => _edit((p) => p.untilRetirement = v),
            ),
          ],
        ),
      ),
      if (all.any((s) => s.loan > 0)) ...[
        Heading(t('Wie lange das Darlehen läuft', 'How long the loan runs')),
        const SizedBox(height: 8),
        Panel(
          child: Bars(line: g.yearsToRetirement > 0 ? g.yearsToRetirement : null, [
            for (final (k, s) in all.indexed)
              if (s.loan > 0)
                BarRow(
                  riskName(k, t),
                  t.years(s.years),
                  [(s.years.isFinite ? s.years : 60, Palette.risk[k])],
                  note: s.doneBeforeRetirement
                      ? t('schuldenfrei mit ${s.ageDone.round()}', 'free of debt at ${s.ageDone.round()}')
                      : t('bei Rentenbeginn noch ${t.money(s.debtAtRetirement)} offen, dafür fehlen ${t.money(s.rateMissing)} im Monat', '${t.money(s.debtAtRetirement)} left at retirement, ${t.money(s.rateMissing)} a month too little'),
                ),
          ]),
        ),
        if (g.yearsToRetirement > 0)
          Text(t('Die senkrechte Linie ist der Rentenbeginn von ${g.firstName} im Jahr ${g.retirementYear}.', 'The vertical line is the year ${g.firstName} retires, ${g.retirementYear}.'), style: mutedText),
      ],
    ];
  }

  List<Widget> _support(Texts t) {
    final o = _plan.oldHouse, open = openConditions(o, t);
    final without = calculate(_plan.copy()..kfwLoan = 0), with_ = calculate(_plan.copy()..kfwLoan = o.maxLoan);
    final m = without.scenarios[1];
    final years = without.basics.fullRepayment ? without.basics.yearsToRetirement : (m.years.isFinite ? m.years : 0.0);
    final saved = (o.maxLoan < m.loan ? o.maxLoan : m.loan) * (m.annuity - m.kfwAnnuity) * years;
    Widget check(String text, bool value, void Function(bool v) set) => YesNo(text: text, value: value, onChanged: (v) => _edit((_) => set(v)));
    return [
      _intro(t('Zinsgünstiger Kredit für Familien, die ein altes Haus kaufen und sanieren. Der Antrag muss vor dem Kaufvertrag gestellt sein.', 'A cheap loan for families who buy an old house and renovate it. You have to apply before signing the purchase contract.')),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            YesNo(
              text: t('Mit Förderkredit rechnen', 'Calculate with this loan'),
              note: t('bis ${t.money(o.maxLoan)} bei ${o.children} ${o.children == 1 ? 'Kind' : 'Kindern'}', 'up to ${t.money(o.maxLoan)} with ${o.children} ${o.children == 1 ? 'child' : 'children'}'),
              value: _plan.kfwLoan > 0,
              onChanged: (v) => _edit((p) => p.kfwLoan = v ? o.maxLoan : 0),
            ),
            if (_plan.kfwLoan > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: NumberField(label: t('Betrag', 'Amount'), unit: '€', value: _plan.kfwLoan, onChanged: (v) => _edit((p) => p.kfwLoan = v))),
                  const SizedBox(width: 12),
                  Expanded(child: NumberField(label: t('Zins', 'Interest'), unit: '%', high: 15, value: _plan.kfwInterest, onChanged: (v) => _edit((p) => p.kfwInterest = v))),
                ],
              ),
            ],
          ],
        ),
      ),
      Panel(
        border: open.isEmpty ? Palette.accent : null,
        child: Text(
          open.isEmpty
              ? (saved > o.cost
                    ? t('Alle Bedingungen erfüllt. Der Kredit spart rund ${t.money(saved)} Zinsen, die Sanierung kostet ${t.money(o.cost)}.', 'All conditions met. The loan saves about ${t.money(saved)} of interest, the renovation costs ${t.money(o.cost)}.')
                    : t(
                        'Alle Bedingungen erfüllt. Die Ersparnis von rund ${t.money(saved)} liegt unter den Kosten der Sanierung von ${t.money(o.cost)}. Das lohnt sich, wenn ihr ohnehin sanieren wollt.',
                        'All conditions met. The saving of about ${t.money(saved)} is below the ${t.money(o.cost)} for the renovation. It pays if you want to renovate anyway.',
                      ))
              : t('Noch offen: ${open.join(', ')}.', 'Still open: ${open.join(', ')}.'),
          style: const TextStyle(fontSize: 15, height: 1.45),
        ),
      ),
      Heading(t('Erfüllt ihr die Bedingungen?', 'Do you meet the conditions?')),
      const SizedBox(height: 8),
      Panel(
        child: Column(
          children: [
            check(t('Mindestens ein Kind unter 18 im Haushalt', 'At least one child under 18 in the household'), o.child, (v) => o.child = v),
            check(t('Zu versteuerndes Einkommen bis ${t.money(o.incomeLimit)}', 'Taxable income up to ${t.money(o.incomeLimit)}'), o.income, (v) => o.income = v),
            check(t('Ihr besitzt noch keine Wohnimmobilie', 'You do not own a home yet'), o.firstHome, (v) => o.firstHome = v),
            check(t('Haus in Energieklasse F, G oder H', 'House in energy class F, G or H'), o.energyClass, (v) => o.energyClass = v),
            check(t('Sanierung in viereinhalb Jahren machbar', 'Renovation possible within four and a half years'), o.renovation, (v) => o.renovation = v),
            check(t('Ihr wohnt selbst darin', 'You live there yourselves'), o.ownUse, (v) => o.ownUse = v),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: NumberField(
                    label: t('Kinder', 'Children'),
                    whole: true,
                    high: 9,
                    value: o.children.toDouble(),
                    onChanged: (v) => _edit((p) {
                      final full = p.kfwLoan == o.maxLoan;
                      o.children = v.round();
                      if (full) p.kfwLoan = o.maxLoan;
                    }),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: NumberField(label: t('Kosten der Sanierung', 'Cost of the renovation'), unit: '€', value: o.cost, onChanged: (v) => _edit((_) => o.cost = v))),
              ],
            ),
          ],
        ),
      ),
      Heading(t('Kaufpreis mit und ohne', 'Price with and without')),
      const SizedBox(height: 8),
      RiskTable([
        RiskRow(t('ohne Förderkredit', 'without the loan'), [for (final s in without.scenarios) t.money(s.price)]),
        RiskRow(t('mit Förderkredit', 'with the loan'), [for (final s in with_.scenarios) t.money(s.price)], strong: true),
      ]),
      LinkButton(t('Bedingungen und Zinsen bei der KfW', 'Conditions and interest at KfW'), 'https://www.kfw.de/308'),
      Text(t('Beträge seit 3. August 2026. Prüft vor dem Kauf, ob das Programm noch läuft.', 'Amounts since 3 August 2026. Check before buying that the programme is still running.'), style: mutedText),
    ];
  }
}

/// The conditions of "Jung kauft Alt" that are not ticked yet.
List<String> openConditions(OldHouseLoan o, Texts t) => [
  if (!o.child || o.children < 1) t('ein Kind unter 18', 'a child under 18'),
  if (!o.income) t('die Einkommensgrenze', 'the income limit'),
  if (!o.firstHome) t('kein bisheriges Wohneigentum', 'no home of your own so far'),
  if (!o.energyClass) t('Energieklasse F, G oder H', 'energy class F, G or H'),
  if (!o.renovation) t('die Sanierung', 'the renovation'),
  if (!o.ownUse) t('selbst darin wohnen', 'living there yourselves'),
];

// ---------------------------------------------------------------- tables

/// Three values under a label, one for each level of risk.
class RiskRow extends StatelessWidget {
  const RiskRow(this.label, this.values, {super.key, this.strong = false});

  final String label;
  final List<String> values;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Semantics(
      label: '$label: ${[for (final (k, v) in values.indexed) '${riskName(k, t)} $v'].join(', ')}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 14, height: 1.35, color: strong ? Palette.text : Palette.muted, fontWeight: strong ? FontWeight.w700 : FontWeight.w400)),
              const SizedBox(height: 3),
              Row(
                children: [
                  for (final (k, v) in values.indexed)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: k == 0 ? 0 : 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(v, style: TextStyle(fontSize: strong ? 16.5 : 15, fontWeight: strong ? FontWeight.w700 : FontWeight.w500, color: strong ? Palette.riskText[k] : Palette.text, fontFeatures: const [FontFeature.tabularFigures()])),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RiskTable extends StatelessWidget {
  const RiskTable(this.rows, {super.key});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var k = 0; k < risks; k++)
                  Expanded(
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [RiskDot(k), const SizedBox(width: 6), Text(riskName(k, t), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))]),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final row in rows) ...[const Divider(), row],
        ],
      ),
    );
  }
}

/// A sentence about one level of risk.
class RiskNote extends StatelessWidget {
  const RiskNote(this.risk, this.text, {super.key});

  final int risk;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 5), child: RiskDot(risk)),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${riskName(risk, Texts.of(context))}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: text),
              ],
            ),
            style: const TextStyle(fontSize: 14.5, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class Legend extends StatelessWidget {
  const Legend(this.entries, {super.key});

  final List<(String, Color)> entries;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          for (final (name, color) in entries)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 11, height: 11, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3), border: Border.all(color: const Color(0x33FFFFFF)))),
                const SizedBox(width: 6),
                Text(name, style: const TextStyle(fontSize: 13, color: Palette.muted)),
              ],
            ),
        ],
      ),
    ),
  );
}
