/// Where a loan could come from, what it currently costs, and offers side by side.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'banks.dart';
import 'charts.dart';
import 'fields.dart';
import 'interest.dart';
import 'lenders.dart';
import 'map_page.dart';
import 'offers.dart';
import 'plan.dart';
import 'planner.dart';
import 'services.dart';
import 'texts.dart';
import 'ui.dart';

class LoanPage extends StatefulWidget {
  const LoanPage({super.key, required this.services});

  final Services services;

  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> with AutomaticKeepAliveClientMixin {
  Planner get _planner => widget.services.planner;
  InterestRates get _interest => widget.services.interest;
  bool _allBanks = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _interest.load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = Texts.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_planner, _interest]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ..._wish(t),
          if (_interest.ready) ..._rates(t),
          ..._offers(t),
          ..._where(t),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- what the family needs

  List<Widget> _wish(Texts t) {
    final s = _planner.chosen;
    if (!s.possible || s.loan <= 0) {
      return [
        Panel(child: Text(s.possible ? t('Ihr braucht nach diesen Zahlen keinen Kredit.', 'According to these figures you need no loan.') : t('Mit diesen Zahlen ist gerade kein Kauf möglich. Schaut unter Tipps, was am meisten hilft.', 'No purchase is possible with these figures. See Tips for what helps most.'), style: const TextStyle(height: 1.45))),
      ];
    }
    return [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('Diesen Kredit braucht ihr höchstens', 'The largest loan you need'), style: const TextStyle(fontSize: 15, color: Palette.muted)),
            const SizedBox(height: 4),
            Text(t.money((s.loan / 1000).round() * 1000), style: const TextStyle(fontSize: 34, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
            const SizedBox(height: 12),
            Choice<int>(selected: _planner.basis, options: {for (var k = 0; k <= ownInstalment; k++) k: riskName(k, t)}, onChanged: (k) => _planner.set(() => _planner.basis = k)),
            const SizedBox(height: 10),
            Fact(t('Kaufpreis', 'Price'), t.money(s.roundPrice)),
            Fact(t('Anteil des Kredits am Preis', 'Loan in relation to the price'), t.percent(s.loanToPrice, 0), note: s.loanToPrice > 0.8 ? t('bis 80 % sind die Zinsen am niedrigsten', 'interest is lowest up to 80%') : null),
            Fact(t('Zinsbindung', 'Interest fixed for'), t('${t.short(s.fixedYears)} Jahre', '${t.short(s.fixedYears)} years')),
            Fact(t('Monatsrate', 'Instalment'), t.money(s.monthly)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                icon: const Icon(Icons.copy, size: 18),
                label: Text(t('Anfrage als Text kopieren', 'Copy as text for an enquiry')),
                onPressed: () => _copy(s, t),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Future<void> _copy(Scenario s, Texts t) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: enquiry(s, _planner.plan, t)));
    messenger.showSnackBar(SnackBar(content: Text(t('Kopiert. Stellt überall dieselbe Anfrage, dann sind die Angebote vergleichbar.', 'Copied. Ask everywhere for the same, then the offers can be compared.'))));
  }

  // ---------------------------------------------------------------- what loans cost

  List<Widget> _rates(Texts t) {
    // Five years are enough to see where the rates are going.
    final months = _interest.months.length > 61 ? _interest.months.sublist(_interest.months.length - 61) : _interest.months;
    final proposed = _interest.forPlan(_planner.plan), used = _planner.plan.interest;
    final same = [for (var k = 0; k < risks; k++) (proposed[k] - used[k]).abs() < 0.005].every((x) => x);
    return [
      Heading(t('Zinsen für neue Hauskredite', 'Interest on new house loans')),
      const SizedBox(height: 10),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TrendChart(
              periods: months,
              periodName: t.month,
              series: [
                ChartSeries(t('5 bis 10 Jahre fest', '5 to 10 years fixed'), Palette.risk[0], [for (final m in months) _interest.at(Fixed.upToTen, m)]),
                ChartSeries(t('über 10 Jahre fest', 'over 10 years fixed'), Palette.risk[1], [for (final m in months) _interest.at(Fixed.overTen, m)]),
              ],
              format: (v) => '${t.decimal(v, 2)}${t.german ? '\u00a0%' : '%'}',
              axisFormat: (v) => '${t.short(v)} %',
              fromZero: true,
              height: 200,
              label: t('Effektivzins neuer Wohnungsbaukredite', 'Effective interest on new housing loans'),
            ),
            const SizedBox(height: 10),
            Text(t('Durchschnitt aller Banken in Deutschland laut Bundesbank. Euer Angebot kann darüber oder darunter liegen.', 'Average of all banks in Germany according to the Bundesbank. Your offer may be higher or lower.'), style: mutedText.copyWith(fontSize: 13)),
            const Divider(height: 26),
            if (same)
              Row(
                children: [
                  const Icon(Icons.check_circle, size: 20, color: Palette.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t('Eure Rechnung nutzt diese Zinsen.', 'Your calculation uses these rates.'), style: const TextStyle(fontSize: 14.5))),
                ],
              )
            else ...[
              Text(
                t('Eure Rechnung nutzt ${used.map(t.short).join(' / ')} %. Aktuell passend wären ${proposed.map(t.short).join(' / ')} % (niedrig / mittel / hoch).', 'Your calculation uses ${used.map(t.short).join(' / ')}%. Currently ${proposed.map(t.short).join(' / ')}% would fit (low / medium / high).'),
                style: const TextStyle(fontSize: 14.5, height: 1.45),
              ),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => _planner.edit((p) => p.interest = proposed), child: Text(t('Mit aktuellen Zinsen rechnen', 'Calculate with current rates')))),
            ],
          ],
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------- offers

  List<Widget> _offers(Texts t) {
    final offers = [..._planner.offers]..sort((a, b) => a.complete != b.complete ? (a.complete ? -1 : 1) : a.effective.compareTo(b.effective));
    final whole = offers.where((o) => o.complete).toList();
    final fair = whole.length > 1 && whole.every((o) => o.comparableTo(whole.first));
    return [
      Heading(t('Eure Angebote', 'Your offers')),
      const SizedBox(height: 10),
      if (offers.isEmpty)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t('Tragt Angebote von Banken ein, dann seht ihr, welches am wenigsten kostet.', 'Enter offers of banks and see which one costs least.'), style: mutedText))
      else if (whole.length > 1 && !fair)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t('Vorsicht beim Vergleich: Darlehen, Zinsbindung oder Tilgung sind verschieden.', 'Careful when comparing: loan, fixed period or repayment differ.'), style: const TextStyle(fontSize: 14, height: 1.4, color: Palette.warn)),
        ),
      for (final o in offers) _offer(o, fair && o == whole.first, t),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          icon: const Icon(Icons.add, size: 20),
          label: Text(t('Angebot eintragen', 'Enter an offer')),
          onPressed: () {
            final s = _planner.chosen, last = _planner.offers.lastOrNull;
            // The same conditions as before, so that the next offer can be compared.
            final offer = Offer(
              id: _planner.newId(),
              loan: last?.loan ?? (s.loan / 1000).round() * 1000,
              fixedYears: last?.fixedYears ?? s.fixedYears,
              repayment: last?.repayment ?? (((s.annuity - s.interest) * 1000).round() / 10),
            );
            _planner.set(() => _planner.offers.add(offer));
            _editOffer(offer, t);
          },
        ),
      ),
      const SizedBox(height: 24),
    ];
  }

  Widget _offer(Offer o, bool best, Texts t) => Panel(
    onTap: () => _editOffer(o, t),
    border: best ? Palette.accent.withValues(alpha: 0.6) : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(o.lender.isEmpty ? t('Angebot', 'Offer') : o.lender, style: titleText)),
            if (best) Tag(t('am günstigsten', 'cheapest'), color: Palette.accent, icon: Icons.check),
          ],
        ),
        const SizedBox(height: 4),
        if (!o.complete)
          Text(t('Es fehlen noch Angaben.', 'Some details are missing.'), style: mutedText)
        else ...[
          Text(t('${t.short(o.interest)} % Zins, ${t.short(o.repayment)} % Tilgung, ${t.short(o.fixedYears)} Jahre fest', '${t.short(o.interest)}% interest, ${t.short(o.repayment)}% repayment, fixed for ${t.short(o.fixedYears)} years'), style: mutedText),
          const SizedBox(height: 6),
          Fact(t('Monatsrate', 'Instalment'), t.money(o.monthly)),
          Fact(t('Zinsen und Gebühren bis dahin', 'Interest and fees until then'), t.money(o.cost), strong: true),
          Fact(t('Restschuld danach', 'Debt afterwards'), t.money(o.debtAfter)),
          Fact(t('Effektivzins mit Gebühren', 'Effective interest with fees'), t.percent(o.effective, 2)),
        ],
      ],
    ),
  );

  void _editOffer(Offer o, Texts t) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: SheetBody(
        done: t('Fertig', 'Done'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Heading(t('Angebot', 'Offer'))),
                IconButton(
                  tooltip: t('Angebot löschen', 'Delete offer'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    Navigator.pop(sheet);
                    _planner.set(() => _planner.offers.remove(o));
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final field in <Widget>[
              WordField(label: t('Bank oder Vermittler', 'Bank or intermediary'), value: o.lender, most: 80, onChanged: (v) => _planner.set(() => o.lender = v)),
              NumberField(label: t('Darlehen', 'Loan'), unit: '€', value: o.loan, onChanged: (v) => _planner.set(() => o.loan = v)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: NumberField(label: t('Sollzins', 'Interest'), unit: '%', high: 20, value: o.interest, onChanged: (v) => _planner.set(() => o.interest = v))),
                  const SizedBox(width: 12),
                  Expanded(child: NumberField(label: t('Tilgung', 'Repayment'), unit: '%', high: 100, value: o.repayment, onChanged: (v) => _planner.set(() => o.repayment = v))),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: NumberField(label: t('Zinsbindung', 'Fixed for'), unit: t('Jahre', 'years'), high: 40, value: o.fixedYears, onChanged: (v) => _planner.set(() => o.fixedYears = v))),
                  const SizedBox(width: 12),
                  Expanded(child: NumberField(label: t('Gebühren', 'Fees'), unit: '€', high: 1e6, value: o.fees, onChanged: (v) => _planner.set(() => o.fees = v))),
                ],
              ),
            ])
              Padding(padding: const EdgeInsets.only(bottom: 14), child: field),
          ],
        ),
      ),
    ),
  );

  // ---------------------------------------------------------------- where to ask

  List<Widget> _where(Texts t) {
    final state = _planner.spot?.state ?? _planner.plan.state, stateBank = stateBanks[state];
    Widget group(String title, String about, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: titleText),
        const SizedBox(height: 2),
        Text(about, style: mutedText),
        const SizedBox(height: 10),
        RowPanel(children: rows),
        const SizedBox(height: 10),
      ],
    );
    LinkRow row(Lender l, IconData icon) => LinkRow(icon: icon, title: l.name, text: l.about?.call(t), external: true, onTap: () => openLink(context, l.url));
    return [
      Heading(t('Wo ihr fragen könnt', 'Where to ask')),
      const SizedBox(height: 4),
      Text(t('Holt mindestens drei Angebote ein: von einer Bank vor Ort, einer überregionalen und einem Vermittler. Die Listen sind keine Empfehlung, niemand zahlt dafür.', 'Get at least three offers: from a bank nearby, a nationwide one and an intermediary. The lists are no recommendation, and nobody pays for them.'), style: mutedText),
      const SizedBox(height: 16),
      ..._nearby(t),
      group(t('Überregional', 'Nationwide'), t('Banken und Bausparkassen, alphabetisch', 'Banks and building societies, in alphabetical order'), [for (final l in nationwide) row(l, Icons.account_balance_outlined)]),
      group(t('Vermittler', 'Intermediaries'), t('Fragen viele Banken an und bekommen Provision von der Bank', 'Ask many banks and get a commission from the bank'), [for (final l in brokers) row(l, Icons.handshake_outlined)]),
      group(t('Förderung', 'Subsidies'), t('Den Antrag stellt ihr über eure Bank, vor dem Kaufvertrag', 'You apply through your bank, before the purchase contract'), [
        for (final l in kfwLoans) row(l, Icons.volunteer_activism_outlined),
        if (stateBank != null)
          LinkRow(icon: Icons.volunteer_activism_outlined, title: stateBank.name, text: t('Förderbank für ${stateNames[state]}', 'Development bank of ${stateNames[state]}'), external: true, onTap: () => openLink(context, stateBank.url)),
      ]),
      group(t('Unabhängiger Rat', 'Independent advice'), t('Verkaufen selbst keine Kredite', 'Do not sell loans themselves'), [for (final l in advice) row(l, Icons.verified_user_outlined)]),
      MoreText(
        t('Was die Bank sehen will', 'What the bank wants to see'),
        t(
          'Von euch: Ausweise, die letzten drei Gehaltsabrechnungen, den letzten Steuerbescheid, Nachweise über Erspartes und laufende Kredite. Vom Haus: Exposé, Grundbuchauszug, Flurkarte, Grundrisse, Berechnung der Wohnfläche, Energieausweis, Fotos und den Entwurf des Kaufvertrags.',
          'From you: identity cards, the last three payslips, the last tax assessment, proof of savings and of other loans. Of the house: the prospectus, an extract from the land register, a map of the plot, floor plans, the calculation of the living space, the energy certificate, photos and the draft of the purchase contract.',
        ),
      ),
    ];
  }

  List<Widget> _nearby(Texts t) {
    final spot = _planner.spot;
    return [
      Text(t('In eurer Nähe', 'Near you'), style: titleText),
      const SizedBox(height: 2),
      if (spot == null) ...[
        Text(t('Wählt euren Ort, dann stehen hier die Banken der Umgebung.', 'Choose your town and the banks around it appear here.'), style: mutedText),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            icon: const Icon(Icons.place_outlined, size: 20),
            label: Text(t('Ort wählen', 'Choose a town')),
            onPressed: () => widget.services.changeSpot(context),
          ),
        ),
        const SizedBox(height: 20),
      ] else
        FutureBuilder<Banks>(
          future: widget.services.banks,
          builder: (context, loaded) {
            if (!loaded.hasData) return const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()));
            final near = loaded.data!.near(spot, _planner.radius), shown = _allBanks ? near : near.take(6).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(t('Umkreis von ${_planner.radius} km um ${spot.name}', 'Within ${_planner.radius} km of ${spot.name}'), style: mutedText)),
                    TextButton(onPressed: () => widget.services.changeSpot(context), child: Text(t('Ändern', 'Change'))),
                    if (near.isNotEmpty)
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => MapPage(
                              title: t('Banken in der Nähe', 'Banks nearby'),
                              spot: spot,
                              radius: _planner.radius,
                              pins: [for (final b in near) (item: b, icon: Icons.account_balance, color: Palette.accent, open: (context) => openLink(context, b.link))],
                            ),
                          ),
                        ),
                        child: Text(t('Karte', 'Map')),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (near.isEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(t('Hier ist keine Filiale verzeichnet.', 'No branch is listed here.'), style: mutedText))
                else
                  RowPanel(
                    children: [
                      for (final b in shown) LinkRow(icon: Icons.account_balance_outlined, title: b.name, text: b.address.isEmpty ? null : b.address, trailing: t.distance(b.km), external: true, onTap: () => openLink(context, b.link)),
                      if (near.length > shown.length)
                        ListTile(
                          title: Text(t('Alle ${near.length} anzeigen', 'Show all ${near.length}'), textAlign: TextAlign.center, style: const TextStyle(color: Palette.accent, fontWeight: FontWeight.w600)),
                          onTap: () => setState(() => _allBanks = true),
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
              ],
            );
          },
        ),
    ];
  }
}

/// The wish in words for a bank. No name, income or savings: the bank asks for those itself.
String enquiry(Scenario s, Plan plan, Texts t) {
  final repayment = ((s.annuity - s.interest) * 1000).round() / 10;
  return t(
    'Guten Tag,\n\nwir möchten ein Haus zum Selbstbewohnen kaufen und bitten um ein Angebot für eine Baufinanzierung:\n\n'
        '- Kaufpreis: bis ${t.money(s.roundPrice)}\n- Bundesland: ${stateNames[plan.state]}\n- Darlehen: ${t.money((s.loan / 1000).round() * 1000)}\n- Zinsbindung: ${t.short(s.fixedYears)} Jahre\n- Anfängliche Tilgung: ${t.short(repayment)} %\n\n'
        'Bitte nennt uns Sollzins, Effektivzins, Restschuld am Ende der Zinsbindung, mögliche Sondertilgungen, Bereitstellungszinsen und alle Gebühren.\n\nViele Grüße\n',
    'Hello,\n\nwe would like to buy a house to live in and ask for an offer for a mortgage:\n\n'
        '- Price: up to ${t.money(s.roundPrice)}\n- State: ${stateNames[plan.state]}\n- Loan: ${t.money((s.loan / 1000).round() * 1000)}\n- Interest fixed for: ${t.short(s.fixedYears)} years\n- First repayment: ${t.short(repayment)}% per year\n\n'
        'Please tell us the nominal and effective interest, the debt left at the end of the fixed period, possible extra repayments, commitment interest and all fees.\n\nKind regards\n',
  );
}
