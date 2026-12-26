/// Sheets for single lines of the plan: an income, an expense, an asset, a person.
library;

import 'package:material_ui/material_ui.dart';

import 'fields.dart';
import 'plan.dart';
import 'planner.dart';
import 'texts.dart';
import 'ui.dart';

/// Opens a sheet for one line. What is typed counts at once; [remove] takes the line out of the plan.
Future<void> _editLine(BuildContext context, Planner planner, {required String title, required VoidCallback? remove, required List<Widget> Function(BuildContext context) fields}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheet) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
    child: ListenableBuilder(
      listenable: planner,
      builder: (sheet, _) => SheetBody(
        done: Texts.of(context)('Fertig', 'Done'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Heading(title)),
                if (remove != null)
                  IconButton(
                    tooltip: Texts.of(context)('Zeile löschen', 'Delete line'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      Navigator.pop(sheet);
                      remove();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            for (final field in fields(sheet)) Padding(padding: const EdgeInsets.only(bottom: 14), child: field),
          ],
        ),
      ),
    ),
  ),
);

Future<void> editIncome(BuildContext context, Planner planner, Income line) {
  final t = Texts.of(context);
  return _editLine(
    context,
    planner,
    title: t('Einnahme', 'Income'),
    remove: () => planner.edit((p) => p.income.remove(line)),
    fields: (_) => [
      WordField(label: t('Bezeichnung', 'Name'), value: line.name, onChanged: (v) => planner.edit((_) => line.name = v)),
      NumberField(label: t('Betrag netto', 'Amount after tax'), unit: '€', value: line.amount, onChanged: (v) => planner.edit((_) => line.amount = v)),
      Choice<bool>(selected: line.yearly, options: {false: t('im Monat', 'per month'), true: t('im Jahr', 'per year')}, onChanged: (v) => planner.edit((_) => line.yearly = v)),
      RiskFields(names: true, high: 100, label: t('So viel Prozent davon zählt je nach Risiko', 'How much of it counts at each risk, in percent'), values: line.counted, onChanged: (k, v) => planner.edit((_) => line.counted[k] = v)),
    ],
  );
}

Future<void> editExpense(BuildContext context, Planner planner, Expense line) {
  final t = Texts.of(context);
  return _editLine(
    context,
    planner,
    title: t('Ausgabe', 'Expense'),
    remove: () => planner.edit((p) => p.expenses.remove(line)),
    fields: (_) => [
      WordField(label: t('Bezeichnung', 'Name'), value: line.name, onChanged: (v) => planner.edit((_) => line.name = v)),
      NumberField(label: t('Betrag im Monat', 'Amount per month'), unit: '€', value: line.amount, onChanged: (v) => planner.edit((_) => line.amount = v)),
      YesNo(text: t('Fällt nach dem Kauf weg', 'Ends with the purchase'), note: t('Zum Beispiel die Miete', 'For example the rent'), value: line.endsWithPurchase, onChanged: (v) => planner.edit((_) => line.endsWithPurchase = v)),
    ],
  );
}

Future<void> editAsset(BuildContext context, Planner planner, Asset line) {
  final t = Texts.of(context);
  return _editLine(
    context,
    planner,
    title: t('Vermögen', 'Savings'),
    remove: () => planner.edit((p) => p.assets.remove(line)),
    fields: (_) => [
      WordField(label: t('Bezeichnung', 'Name'), value: line.name, onChanged: (v) => planner.edit((_) => line.name = v)),
      NumberField(label: t('Betrag', 'Amount'), unit: '€', value: line.amount, helper: line.note.isEmpty ? null : line.note, onChanged: (v) => planner.edit((_) => line.amount = v)),
      RiskFields(names: true, high: 100, label: t('So viel Prozent davon zählt je nach Risiko', 'How much of it counts at each risk, in percent'), values: line.counted, onChanged: (k, v) => planner.edit((_) => line.counted[k] = v)),
    ],
  );
}

Future<void> editPerson(BuildContext context, Planner planner, Person line) {
  final t = Texts.of(context);
  return _editLine(
    context,
    planner,
    title: t('Person', 'Person'),
    remove: planner.plan.persons.length < 2 ? null : () => planner.edit((p) => p.persons.remove(line)),
    fields: (_) => [
      WordField(label: t('Name', 'Name'), value: line.name, onChanged: (v) => planner.edit((_) => line.name = v)),
      YearField(label: t('Geburtsjahr', 'Year of birth'), value: line.born, low: 1900, high: DateTime.now().year, onChanged: (v) => planner.edit((_) => line.born = v)),
    ],
  );
}

/// A year or an age that only counts once it makes sense, not while "19" stands for the beginning of "1988".
class YearField extends StatelessWidget {
  const YearField({super.key, required this.label, required this.value, required this.low, required this.high, required this.onChanged, this.unit});

  final String label;
  final String? unit;
  final int value, low, high;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => NumberField(
    label: label,
    unit: unit,
    plain: true,
    high: high.toDouble(),
    value: value.toDouble(),
    onChanged: (v) {
      if (v >= low) onChanged(v.round());
    },
  );
}
