/// The few answers that are enough for a first result.
library;

import 'package:material_ui/material_ui.dart';

import 'edit_sheets.dart';
import 'fields.dart';
import 'plan.dart';
import 'planner.dart';
import 'texts.dart';
import 'ui.dart';

/// Per child and month, since January 2026.
const childBenefit = 259.0;

class QuickStartPage extends StatefulWidget {
  const QuickStartPage({super.key, required this.planner});

  final Planner planner;

  @override
  State<QuickStartPage> createState() => _QuickStartPageState();
}

class _QuickStartPageState extends State<QuickStartPage> {
  double _first = 0, _second = 0, _living = 0, _rent = 0, _savings = 0;
  int _children = 0;
  int _born = 1988;
  late String _state = widget.planner.spot?.state ?? widget.planner.plan.state;

  bool get _enough => _first > 0 && _living > 0;

  void _done() {
    final t = Texts.of(context);
    widget.planner.edit((p) {
      p
        ..income = [
          Income(t('Gehalt Person 1', 'Salary person 1'), _first),
          Income(t('Gehalt Person 2', 'Salary person 2'), _second, counted: [0, 50, 100]),
          if (_children > 0) Income(t('Kindergeld', 'Child benefit'), childBenefit * _children),
        ]
        ..expenses = [Expense(t('Miete mit Nebenkosten', 'Rent with service charges'), _rent, endsWithPurchase: true), Expense(t('Lebenshaltung', 'Living'), _living)]
        ..assets = [Asset(t('Erspartes', 'Savings'), _savings)]
        ..persons = [Person(t('Person 1', 'Person 1'), _born)]
        ..state = _state
        ..tax = transferTax[_state]!;
      p.oldHouse
        ..children = _children
        ..child = _children > 0;
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    Widget money(String label, double value, ValueChanged<double> set, {String? helper}) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: NumberField(label: label, unit: '€', value: value, helper: helper, onChanged: (v) => setState(() => set(v))),
    );
    return Scaffold(
      appBar: AppBar(title: Text(t('Eure Zahlen', 'Your figures'))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Text(t('Grobe Werte genügen. Alles lässt sich danach genauer eintragen.', 'Rough values are enough. Everything can be refined afterwards.'), style: mutedText),
                  const SizedBox(height: 18),
                  money(t('Nettogehalt Person 1 im Monat', 'Salary person 1 after tax, per month'), _first, (v) => _first = v),
                  money(t('Nettogehalt Person 2 im Monat', 'Salary person 2 after tax, per month'), _second, (v) => _second = v, helper: t('Zählt bei vorsichtiger Rechnung nicht, bei mittlerer zur Hälfte', 'Does not count in the careful calculation, half in the medium one')),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Expanded(child: NumberField(label: t('Kinder', 'Children'), whole: true, high: 9, value: _children.toDouble(), onChanged: (v) => _children = v.round())),
                        const SizedBox(width: 12),
                        Expanded(child: YearField(label: t('Geburtsjahr', 'Year of birth'), value: _born, low: 1930, high: DateTime.now().year - 16, onChanged: (v) => _born = v)),
                      ],
                    ),
                  ),
                  money(t('Miete mit Nebenkosten im Monat', 'Rent with service charges, per month'), _rent, (v) => _rent = v),
                  money(t('Alle anderen Ausgaben im Monat', 'All other expenses per month'), _living, (v) => _living = v, helper: t('Essen, Auto, Versicherungen, Kita, Freizeit, Sparpläne …', 'Food, car, insurance, day care, leisure, savings plans …')),
                  money(t('Erspartes', 'Savings'), _savings, (v) => _savings = v),
                  PickField<String>(label: t('Bundesland', 'State'), value: _state, options: stateNames, onChanged: (v) => setState(() => _state = v)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _enough ? _done : null, child: Text(_enough ? t('Ergebnis zeigen', 'Show the result') : t('Gehalt und Ausgaben fehlen noch', 'Salary and expenses are missing'))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
