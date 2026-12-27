/// Buying a house without its land: when a ground lease (Erbbaurecht) makes sense, and how real its risks are.
///
/// Sources of the figures and of the law: "Ground lease" in docs/technical.md.
library;

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'planner.dart';
import 'steps.dart';
import 'texts.dart';
import 'ui.dart';

/// Percent a year, as of December 2026: ground rent in new contracts for homes, interest of new house loans.
const usualGroundRent = 3.4, usualLoanInterest = 4.3;

/// The same plot once leased and once bought on credit, with a ground rent that rises every year.
class LeaseExample {
  const LeaseExample({this.plot = 100000, this.groundRent = usualGroundRent, this.interest = usualLoanInterest, this.repayment = 2, this.rise = 2});

  final double plot, groundRent, interest, repayment, rise;

  /// A month, at the start.
  double get rent => plot * groundRent / 1200;
  double get instalment => plot * (interest + repayment) / 1200;

  /// Until the loan is paid off.
  double get loanYears => log(1 + interest / repayment) / log(1 + interest / 1200) / 12;

  /// Everything paid as ground rent after so many years.
  double rentPaid(double years) => rent * 12 * (pow(1 + rise / 100, years) - 1) / (rise / 100);
  double get loanPaid => instalment * 12 * loanYears;

  /// From here on, buying has cost less.
  double get evenAfter => log(1 + loanPaid * rise / 100 / (rent * 12)) / log(1 + rise / 100);
}

/// How real a risk is. [level] picks the colour: 0 rare, 1 depends, 2 to be expected.
typedef LeaseRisk = ({String title, String chance, int level, String text});

/// What matters most comes first.
List<LeaseRisk> leaseRisks(Texts t) => [
  (
    title: t('Nach Vertragsende wird es viel teurer', 'Much more expensive after the contract ends'),
    chance: t('Wahrscheinlich, wenn er in eurer Zeit endet', 'Likely if it ends in your time'),
    level: 2,
    text: t(
      'Dann wird neu verhandelt, oft nach dem heutigen Grundstückswert. In Wasserburg am Inn gibt es Verträge für 103\u00a0€ im Jahr; nach einer Rechnung aus dem Stadtrat könnten daraus rund 7.000\u00a0€ werden. Es geht auch anders: Lüneburg hat 2026 nach Protesten 1,5\u00a0% statt bis zu 4\u00a0% beschlossen.',
      'Then the terms are negotiated anew, often based on what the land is worth today. In Wasserburg am Inn there are contracts for €103 a year; by a calculation from the town council they could become about €7,000. It can go differently: after protests, Lüneburg decided on 1.5% instead of up to 4% in 2026.',
    ),
  ),
  (
    title: t('Der Erbbauzins steigt', 'The ground rent rises'),
    chance: t('Fast sicher, aber begrenzt', 'Almost certain, but limited'),
    level: 2,
    text: t(
      'Die meisten Verträge sehen das vor. Bei Wohnhäusern ist es höchstens alle drei Jahre erlaubt und in der Regel nicht stärker, als Preise und Einkommen steigen. Dass das Grundstück wertvoller wird, zählt während der Laufzeit normalerweise nicht. Bei 2\u00a0% im Jahr verdoppelt sich der Erbbauzins in 35 Jahren.',
      'Most contracts provide for it. For homes it is allowed every three years at most, and as a rule by no more than prices and incomes rise. That the land gains value normally does not count while the contract runs. At 2% a year, the ground rent doubles in 35 years.',
    ),
  ),
  (
    title: t('Kredit und Verkauf sind schwieriger', 'Loan and resale are harder'),
    chance: t('Häufig', 'Common'),
    level: 2,
    text: t(
      'Viele Banken verlangen mehr Eigenkapital, manche lehnen ab. Der Kredit muss oft zehn Jahre vor Vertragsende abbezahlt sein. Auch beim Verkauf gibt es weniger Interessenten und meist weniger Geld, vor allem bei kurzer Restlaufzeit.',
      'Many banks want more of your own money, some refuse. The loan often has to be paid off ten years before the contract ends. When you sell, there are fewer buyers and usually less money too, above all if little time is left.',
    ),
  ),
  (
    title: t('Das Haus geht am Ende an den Grundstückseigentümer', 'In the end the house goes to the land owner'),
    chance: t('Möglich, aber nur am Vertragsende', 'Possible, but only when the contract ends'),
    level: 1,
    text: t(
      'Einen Anspruch auf Verlängerung habt ihr nur, wenn er im Vertrag steht. Für das Haus gibt es dann eine Entschädigung, falls der Vertrag sie nicht ausschließt: bei 74\u00a0% der befragten Eigentümer zwei Drittel des Gebäudewerts, bei 11\u00a0% den vollen Wert, bei 2\u00a0% nichts. Bietet der Eigentümer rechtzeitig eine Verlängerung an und ihr lehnt ab, entfällt sie.',
      'You are entitled to an extension only if the contract says so. You then get compensation for the house, unless the contract rules it out: two thirds of the value of the building from 74% of the owners surveyed, the full value from 11%, nothing from 2%. If the owner offers an extension in time and you decline, it lapses.',
    ),
  ),
  (
    title: t('Der Eigentümer redet mit', 'The land owner has a say'),
    chance: t('Fast immer, aber mit Grenzen', 'Almost always, but within limits'),
    level: 1,
    text: t(
      'Über 90\u00a0% der befragten Eigentümer müssen zustimmen, wenn ihr verkaufen oder einen Kredit aufnehmen wollt, viele auch bei einer anderen Nutzung. Verkauf und Kredit dürfen sie nicht ohne guten Grund ablehnen, sonst kann das Amtsgericht die Zustimmung ersetzen.',
      'Over 90% of the owners surveyed have to agree if you want to sell or take out a loan, many also to a different use. They may not refuse a sale or loan without good reason, or the local court can give the consent instead.',
    ),
  ),
  (
    title: t('Ihr verliert das Haus vorzeitig (Heimfall)', 'You lose the house early (Heimfall)'),
    chance: t('Sehr selten', 'Very rare'),
    level: 0,
    text: t(
      'Das geht nur aus Gründen, die im Vertrag stehen, zum Beispiel wenn zwei volle Jahre Erbbauzins fehlen oder das Haus verfällt. 58\u00a0% der 2022 befragten Eigentümer hatten in 20 Jahren keinen einzigen Fall, die übrigen weniger als zehn. Auch hier gibt es eine Entschädigung, falls der Vertrag sie nicht ausschließt.',
      'This is only possible for reasons named in the contract, for example if two full years of ground rent are unpaid or the house falls into disrepair. 58% of the owners surveyed in 2022 had not had a single case in 20 years, the others fewer than ten. Here too you get compensation, unless the contract rules it out.',
    ),
  ),
];

Future<void> openLease(BuildContext context, Planner planner) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => LeasePage(planner: planner)));

class LeasePage extends StatelessWidget {
  const LeasePage({super.key, required this.planner});

  final Planner planner;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    const example = LeaseExample();
    String percent(double value) => t.percent(value / 100);
    return Scaffold(
      appBar: AppBar(title: Text(t('Erbbaurecht (Erbpacht)', 'Ground lease (Erbbaurecht)'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Ihr kauft das Haus, aber nicht das Grundstück.', 'You buy the house, but not the land.'), style: titleText),
                  const SizedBox(height: 6),
                  Text(
                    t(
                      'Dafür zahlt ihr dem Eigentümer jedes Jahr einen Erbbauzins, bis der Vertrag endet. Euer Recht steht im Grundbuch, ihr könnt es verkaufen und vererben.',
                      'In return you pay the land owner a ground rent every year until the contract ends. Your right is in the land register, and you can sell it and pass it on.',
                    ),
                    style: mutedText,
                  ),
                  const SizedBox(height: 10),
                  Fact(t('Erbbauzins', 'Ground rent'), 'Ø ${percent(usualGroundRent)}', note: t('des Grundstückswerts im Jahr bei neuen Verträgen, meist 2 bis 5\u00a0%', 'of the value of the land a year in new contracts, mostly 2 to 5%')),
                  Fact(t('Laufzeit', 'Term'), t('50 bis 99 Jahre', '50 to 99 years'), note: t('Bei einem gebrauchten Haus übernehmt ihr nur den Rest.', 'With a used house you only take over what is left.')),
                  Fact(t('Verbreitung', 'How common'), t('etwa 5\u00a0%', 'about 5%'), note: t('der Grundstücke, meist von Gemeinden, Kirchen und Stiftungen', 'of all plots, mostly from municipalities, churches and foundations')),
                  Fact(t('Grunderwerbsteuer', 'Property transfer tax'), t('fällt an', 'is due'), note: t('auf den Kaufpreis und den Wert des restlichen Erbbauzinses', 'on the price and on the value of the ground rent still to come')),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Heading(t('Wann es sinnvoll ist', 'When it makes sense')),
            const SizedBox(height: 10),
            _lines(Icons.check_circle_outline, Palette.accent, [
              t('Der Vertrag läuft noch 60 Jahre oder länger.', 'The contract runs for another 60 years or more.'),
              t('Der Erbbauzins liegt klar unter dem Bauzins, derzeit rund ${percent(usualLoanInterest)}.', 'The ground rent is clearly below the interest of a house loan, about ${percent(usualLoanInterest)} at present.'),
              t('Das Haus kostet deutlich weniger als ein ähnliches mit Grundstück.', 'The house costs clearly less than a similar one with land.'),
              t('Mit Grundstück wäre es zu teuer, oder euer Eigenkapital reicht dafür nicht.', 'With the land it would be too expensive, or your own money would not be enough.'),
            ]),
            Heading(t('Wann eher nicht', 'When it does not')),
            const SizedBox(height: 10),
            _lines(Icons.cancel_outlined, Palette.riskText[2], [
              t('Es bleiben weniger als 40 Jahre, und eine Verlängerung ist nicht zugesagt.', 'Fewer than 40 years are left, and no extension is promised.'),
              t('Ihr wollt im Alter fast ohne Wohnkosten leben. Der Erbbauzins läuft weiter, auch wenn der Kredit abbezahlt ist.', 'You want to live almost free of housing costs in old age. The ground rent goes on even when the loan is paid off.'),
              t('Ihr rechnet damit, dass das Grundstück im Wert steigt. Der Gewinn gehört dem Eigentümer.', 'You count on the land gaining value. That gain belongs to its owner.'),
            ]),
            Heading(t('Beispiel: Grundstück für ${t.money(example.plot)}', 'Example: land worth ${t.money(example.plot)}')),
            const SizedBox(height: 10),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Fact(t('Erbbauzins ${percent(example.groundRent)}', 'Ground rent ${percent(example.groundRent)}'), t('${t.money(example.rent)} im Monat', '${t.money(example.rent)} a month'), strong: true, note: t('steigt mit der Zeit und läuft bis zum Vertragsende', 'rises over time and runs until the contract ends')),
                  Fact(
                    t('Kredit ${percent(example.interest)}', 'Loan ${percent(example.interest)}'),
                    t('${t.money(example.instalment)} im Monat', '${t.money(example.instalment)} a month'),
                    strong: true,
                    note: t('mit ${t.short(example.repayment)}\u00a0% Tilgung nach ${example.loanYears.round()} Jahren abbezahlt, dann gehört euch das Grundstück', 'with ${t.short(example.repayment)}% repayment paid off after ${example.loanYears.round()} years, then the land is yours'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      'Steigt der Erbbauzins um ${t.short(example.rise)}\u00a0% im Jahr, habt ihr nach etwa ${example.evenAfter.round()} Jahren gleich viel bezahlt. Danach wäre der Kauf günstiger gewesen. Was ihr mit dem gesparten Geld verdienen könntet, ist nicht eingerechnet.',
                      'If the ground rent rises by ${t.short(example.rise)}% a year, you have paid the same after about ${example.evenAfter.round()} years. After that, buying would have been cheaper. What you could earn with the money saved is not included.',
                    ),
                    style: mutedText,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Heading(t('Welche Risiken, und wie realistisch?', 'Which risks, and how real are they?')),
            const SizedBox(height: 6),
            Text(t('Das Wichtigste zuerst. Wie wahrscheinlich etwas ist, ist unsere Einschätzung nach Gesetz und Umfragen.', 'The most important first. How likely something is, is our own judgement, based on the law and on surveys.'), style: mutedText),
            const SizedBox(height: 14),
            for (final risk in leaseRisks(t))
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(risk.title, style: titleText),
                    const SizedBox(height: 7),
                    Tag(risk.chance, color: Palette.riskText[risk.level]),
                    const SizedBox(height: 7),
                    Text(risk.text, style: mutedText),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Heading(t('Vor dem Kauf klären', 'Settle before you buy')),
            const SizedBox(height: 10),
            _lines(Icons.check_circle_outline, Palette.accent, [
              t('Den ganzen Erbbaurechtsvertrag geben lassen und mit Notar oder Fachanwalt durchgehen.', 'Get the whole contract and go through it with a notary or specialist lawyer.'),
              t('Wie lange läuft er noch? Ist eine Verlängerung oder ein Kauf des Grundstücks vereinbart?', 'How long does it still run? Does it provide for an extension or for buying the land?'),
              t('Wie hoch ist der Erbbauzins, wann stieg er zuletzt, und wonach richtet er sich?', 'How high is the ground rent, when did it last rise, and what is it tied to?'),
              t('Wie hoch ist die Entschädigung am Ende und beim Heimfall? Zwei Drittel sind üblich.', 'How much is the compensation at the end and in case of Heimfall? Two thirds is usual.'),
              t('Früh mit der Bank sprechen und die Zustimmung des Eigentümers zu Kauf und Kredit schriftlich holen.', "Talk to the bank early, and get the land owner's consent to purchase and loan in writing."),
              t('Den Erbbauzins als monatliche Ausgabe eintragen, sonst ist euer Budget zu hoch.', 'Enter the ground rent as a monthly expense, or your budget will be too high.'),
            ]),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: () => openStep(context, planner, PlanStep.expenses), icon: Icon(PlanStep.expenses.icon, size: 18), label: Text(t('Zu euren Ausgaben', 'To your expenses'))),
            ),
            const SizedBox(height: 8),
            Text(
              t(
                'Stand Dezember 2026, keine Rechtsberatung. Die Umfragen stammen vom Verband der Grundstückseigentümer, die Erbbaurechte vergeben.',
                'As of December 2026, not legal advice. The surveys are by the association of the land owners who grant ground leases.',
              ),
              style: mutedText,
            ),
            const SizedBox(height: 4),
            LinkButton(t('Gesetz: Erbbaurechtsgesetz', 'The law: Erbbaurechtsgesetz'), 'https://www.gesetze-im-internet.de/erbbauv/'),
            LinkButton(t('Umfrage 2026: Erbbauzins und Entschädigung', 'Survey 2026: ground rent and compensation'), 'https://www.erbbaurechtsverband.de/2026/06/16/erbbaurechtsmonitor-2026/'),
            LinkButton(t('Umfrage 2022: Heimfall', 'Survey 2022: Heimfall'), 'https://www.presseportal.de/en/download/document/6270d3fc270000fd2ce417c5-pm-heimfall-umfrage.pdf'),
          ],
        ),
      ),
    );
  }

  static Widget _lines(IconData icon, Color color, List<String> texts) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Panel(child: Column(children: [for (final text in texts) IconLine(text, icon: icon, color: color)])),
  );
}
