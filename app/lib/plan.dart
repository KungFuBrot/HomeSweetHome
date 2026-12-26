/// The household plan and its calculation. The arithmetic is the one of the first version of the
/// planner (classic/index.html); `test/plan_test.dart` compares both number by number.
///
/// Plans are stored under the same German keys as there, so that backups work in both.
library;

import 'dart:math';

import 'texts.dart';

typedef Json = Map<String, dynamic>;

/// Low, medium and high risk. All lists with three values are in this order.
const risks = 3;

/// Property transfer tax in percent, checked on 26 December 2026 (drklein.de, finanz-tools.de).
const transferTax = <String, double>{
  'BW': 5, 'BY': 3.5, 'BE': 6, 'BB': 6.5, 'HB': 5.5, 'HH': 5.5, 'HE': 6, 'MV': 6, 'NI': 5, 'NW': 6.5, 'RP': 5, 'SL': 6.5, 'SN': 5.5, 'ST': 5, 'SH': 6.5, 'TH': 5, //
};

const stateNames = <String, String>{
  'BW': 'Baden-Württemberg', 'BY': 'Bayern', 'BE': 'Berlin', 'BB': 'Brandenburg', 'HB': 'Bremen', 'HH': 'Hamburg', 'HE': 'Hessen', 'MV': 'Mecklenburg-Vorpommern', //
  'NI': 'Niedersachsen', 'NW': 'Nordrhein-Westfalen', 'RP': 'Rheinland-Pfalz', 'SL': 'Saarland', 'SN': 'Sachsen', 'ST': 'Sachsen-Anhalt', 'SH': 'Schleswig-Holstein', 'TH': 'Thüringen', //
};

/// The usual share of the buyer when an estate agent is involved, in percent.
const usualAgentFee = 3.57;

class Income {
  Income(this.name, this.amount, {this.yearly = false, List<double>? counted}) : counted = counted ?? [100, 100, 100];

  String name;
  double amount;
  bool yearly;

  /// How much of it counts at each level of risk, in percent.
  List<double> counted;

  double get monthly => amount / (yearly ? 12 : 1);
}

class Expense {
  Expense(this.name, this.amount, {this.endsWithPurchase = false});

  String name;
  double amount;
  bool endsWithPurchase;
}

class Asset {
  Asset(this.name, this.amount, {List<double>? counted, this.note = ''}) : counted = counted ?? [100, 100, 100];

  String name, note;
  double amount;
  List<double> counted;
}

class Person {
  Person(this.name, this.born);

  String name;
  int born;
}

/// The conditions of the KfW programme 308 "Jung kauft Alt".
class OldHouseLoan {
  bool child = true, income = false, firstHome = true, energyClass = false, renovation = false, ownUse = true;
  int children = 2;
  double cost = 60000;

  /// For one, two, three and more children; since 3 August 2026.
  static const _amounts = [140000.0, 160000.0, 180000.0], _limits = [90000.0, 100000.0, 110000.0];

  int get _step => min(2, max(1, children) - 1);
  double get maxLoan => _amounts[_step];

  /// Taxable household income. Every further child adds 10,000 euros.
  double get incomeLimit => _limits[_step] + 10000 * max(0, children - 3);
}

class Plan {
  Plan();

  /// An invented family with round amounts.
  factory Plan.example(Texts t, {int? year}) {
    final plan = Plan()
      ..yearOfPurchase = year ?? DateTime.now().year
      ..persons = [Person(t('Person 1', 'Person 1'), 1988), Person(t('Person 2', 'Person 2'), 1990)]
      ..income = [
        Income(t('Gehalt Person 1', 'Salary person 1'), 4500),
        Income(t('Gehalt Person 2', 'Salary person 2'), 0, counted: [0, 50, 100]),
        Income(t('Kindergeld', 'Child benefit'), 518),
        Income(t('Steuererstattung', 'Tax refund'), 800, yearly: true, counted: [0, 50, 100]),
        Income(t('13. Gehalt', '13th salary'), 3000, yearly: true, counted: [0, 50, 100]),
        Income(t('Urlaubsgeld', 'Holiday pay'), 500, yearly: true, counted: [0, 50, 100]),
      ]
      ..expenses = [
        Expense(t('Wohnungsmiete inkl. Nebenkosten', 'Rent including service charges'), 1200, endsWithPurchase: true),
        Expense(t('Nebenkosten-Nachzahlung Wohnung', 'Extra service charges of the flat'), 20, endsWithPurchase: true),
        Expense(t('Lebensmittel und Haushalt', 'Food and household'), 900),
        Expense(t('Strom', 'Electricity'), 80),
        Expense(t('Internet und Mobilfunk', 'Internet and mobile'), 60),
        Expense(t('Rundfunkbeitrag', 'Broadcasting fee'), 18),
        Expense(t('Versicherungen', 'Insurance'), 120),
        Expense(t('Auto', 'Car'), 200),
        Expense(t('Kita', 'Day care'), 200),
        Expense(t('Kleidung und Freizeit', 'Clothes and leisure'), 250),
        Expense(t('Abos und Mitgliedschaften', 'Subscriptions and memberships'), 40),
        Expense(t('Sparplan', 'Savings plan'), 100),
        Expense(t('Sonstiges', 'Other'), 100),
      ]
      ..assets = [
        Asset(t('Tagesgeld', 'Savings account'), 70000, note: t('sofort verfügbar', 'available at once')),
        Asset(t('ETF-Depot', 'ETF portfolio'), 30000, counted: [80, 90, 100], note: t('Kurse schwanken, auf Gewinne fällt Steuer an', 'prices vary, gains are taxed')),
        Asset(t('Geld aus der Familie', 'Money from the family'), 20000, counted: [0, 50, 100], note: t('nur voll ansetzen, wenn es fest zugesagt ist', 'count it fully only if it is a firm promise')),
        Asset(t('Betriebsrente', 'Company pension'), 10000, counted: [0, 0, 0], note: t('bis zur Rente gebunden', 'tied up until retirement')),
        Asset(t('Genossenschaftsanteile', 'Shares in a housing cooperative'), 1000, counted: [0, 0, 0], note: t('Auszahlung erst nach Kündigung', 'paid out only after notice')),
        Asset(t('Mietkaution der Wohnung', 'Deposit of the flat'), 2000, counted: [0, 0, 0], note: t('kommt nach dem Auszug zurück', 'comes back after moving out')),
      ];
    return plan;
  }

  String state = 'SH';

  /// Percent of the price: property transfer tax, notary and land register, estate agent.
  double tax = 6.5, notary = 2, agent = usualAgentFee;

  /// Living space in square metres.
  double area = 120;

  /// Price of a house in mind; 0 for none.
  double wish = 0;

  /// Interest assumed after the fixed period, in percent.
  double laterInterest = 6.5;

  /// The instalment the family would like to pay, and the risk level it takes everything else from.
  double ownRate = 1000;
  int ownBasis = 1;

  int yearOfPurchase = DateTime.now().year, retirementAge = 67;
  bool untilRetirement = true;

  /// Subsidised loan: amount in euros and interest in percent.
  double kfwLoan = 0, kfwInterest = 1;
  OldHouseLoan oldHouse = OldHouseLoan();

  List<Person> persons = [];
  List<Income> income = [];
  List<Expense> expenses = [];
  List<Asset> assets = [];

  // One value for each level of risk.
  List<double> running = [3.5, 3.0, 2.5]; // euros per square metre and month
  List<double> upkeep = [2.0, 1.5, 1.0];
  List<double> buffer = [300, 150, 50];
  List<double> share = [30, 35, 40]; // the instalment may be this much of the income, in percent
  List<double> interest = [4.7, 4.5, 4.9];
  List<double> repayment = [3.0, 2.5, 2.0];
  List<double> fixedYears = [15, 10, 10];
  List<double> reserveMonths = [6, 4, 2];
  List<double> moving = [20000, 15000, 10000];
  List<double> minCapital = [20, 10, 0]; // percent of the price

  /// All extra costs in percent of the price.
  double get extraPercent => tax + notary + agent;

  Plan copy() => Plan.fromJson(toJson());

  // ---------------------------------------------------------------- storage

  Json toJson() => {
    'v': 2,
    'land': state,
    'grest': tax,
    'notar': notary,
    'makler': agent,
    'flaeche': area,
    'wunsch': wish,
    'anschluss': laterInterest,
    'custom': {'rate': ownRate, 'basis': ownBasis},
    'jahrKauf': yearOfPurchase,
    'rentenalter': retirementAge,
    'bisRente': untilRetirement,
    'jka': {
      'kind': oldHouse.child, 'eink': oldHouse.income, 'kein': oldHouse.firstHome, 'klasse': oldHouse.energyClass, 'san': oldHouse.renovation, 'selbst': oldHouse.ownUse, //
      'kinder': oldHouse.children, 'kosten': oldHouse.cost,
    },
    'personen': [for (final p in persons) {'name': p.name, 'geb': p.born}],
    'kfw': {'betrag': kfwLoan, 'zins': kfwInterest},
    'income': [for (final i in income) {'name': i.name, 'betrag': i.amount, 'turnus': i.yearly ? 'j' : 'm', 'w': [...i.counted]}],
    'expenses': [for (final e in expenses) {'name': e.name, 'betrag': e.amount, 'entfaellt': e.endsWithPurchase}],
    'assets': [for (final a in assets) {'name': a.name, 'betrag': a.amount, 'w': [...a.counted], 'note': a.note}],
    'sz': {
      'betrieb': [...running], 'instand': [...upkeep], 'puffer': [...buffer], 'quote': [...share], 'zins': [...interest], 'tilgung': [...repayment], //
      'bindung': [...fixedYears], 'notMonate': [...reserveMonths], 'umzug': [...moving], 'minEK': [...minCapital],
    },
  };

  /// Reads a stored plan or a backup. Unknown or impossible values are replaced by defaults, never taken over.
  factory Plan.fromJson(Json j) {
    final p = Plan();
    p.state = transferTax.containsKey(j['land']) ? j['land'] as String : p.state;
    p.tax = _num(j['grest'], p.tax, high: 15);
    p.notary = _num(j['notar'], p.notary, high: 10);
    p.agent = _num(j['makler'], p.agent, high: 10);
    p.area = _num(j['flaeche'], p.area, high: 2000);
    p.wish = _num(j['wunsch'], p.wish);
    p.laterInterest = _num(j['anschluss'], p.laterInterest, high: 20);
    if (j['custom'] case final Map<String, dynamic> own) {
      p.ownRate = _num(own['rate'], p.ownRate, high: 50000);
      p.ownBasis = _int(own['basis'], p.ownBasis, 0, 2);
    }
    p.yearOfPurchase = _int(j['jahrKauf'], p.yearOfPurchase, 2000, 2100);
    p.retirementAge = _int(j['rentenalter'], p.retirementAge, 40, 90);
    p.untilRetirement = _flag(j['bisRente'], p.untilRetirement);
    if (j['jka'] case final Map<String, dynamic> k) {
      final o = p.oldHouse;
      o.child = _flag(k['kind'], o.child);
      o.income = _flag(k['eink'], o.income);
      o.firstHome = _flag(k['kein'], o.firstHome);
      o.energyClass = _flag(k['klasse'], o.energyClass);
      o.renovation = _flag(k['san'], o.renovation);
      o.ownUse = _flag(k['selbst'], o.ownUse);
      o.children = _int(k['kinder'], o.children, 0, 9);
      o.cost = _num(k['kosten'], o.cost);
    }
    if (j['kfw'] case final Map<String, dynamic> k) {
      p.kfwLoan = _num(k['betrag'], p.kfwLoan);
      p.kfwInterest = _num(k['zins'], p.kfwInterest, high: 15);
    }
    p.persons = [for (final r in _rows(j['personen'], 4)) Person(_text(r['name']), _int(r['geb'], 1980, 1900, 2100))];
    p.income = [for (final r in _rows(j['income'], 60)) Income(_text(r['name']), _num(r['betrag'], 0, low: -_most), yearly: r['turnus'] == 'j', counted: _three(r['w'], const [100, 100, 100], 100))];
    p.expenses = [for (final r in _rows(j['expenses'], 120)) Expense(_text(r['name']), _num(r['betrag'], 0), endsWithPurchase: r['entfaellt'] == true)];
    p.assets = [for (final r in _rows(j['assets'], 60)) Asset(_text(r['name']), _num(r['betrag'], 0), counted: _three(r['w'], const [100, 100, 100], 100), note: _text(r['note']))];
    if (j['sz'] case final Map<String, dynamic> s) {
      p.running = _three(s['betrieb'], p.running, 30);
      p.upkeep = _three(s['instand'], p.upkeep, 30);
      p.buffer = _three(s['puffer'], p.buffer, _most);
      p.share = _three(s['quote'], p.share, 100);
      p.interest = _three(s['zins'], p.interest, 20);
      p.repayment = _three(s['tilgung'], p.repayment, 20);
      p.fixedYears = _three(s['bindung'], p.fixedYears, 40);
      p.reserveMonths = _three(s['notMonate'], p.reserveMonths, 36);
      p.moving = _three(s['umzug'], p.moving, _most);
      p.minCapital = _three(s['minEK'], p.minCapital, 100);
    }
    return p;
  }

  static const _most = 1e9;
  static double _num(Object? v, double otherwise, {double low = 0, double high = _most}) => v is num && v.isFinite ? v.toDouble().clamp(low, high) : otherwise;
  static int _int(Object? v, int otherwise, int low, int high) => v is num && v.isFinite ? v.round().clamp(low, high) : otherwise;
  static bool _flag(Object? v, bool otherwise) => v is bool ? v : otherwise;
  static String _text(Object? v) => v is String ? (v.length > 120 ? v.substring(0, 120) : v) : '';
  static Iterable<Json> _rows(Object? v, int most) => v is List ? v.whereType<Json>().take(most) : const [];
  static List<double> _three(Object? v, List<double> otherwise, double high) =>
      v is List && v.length == risks ? [for (var i = 0; i < risks; i++) _num(v[i], otherwise[i], high: high)] : [...otherwise];
}

// ---------------------------------------------------------------- loans

/// What is left of a loan after [years]. [rate] is the yearly interest as a fraction.
double remainingDebt(double debt, double rate, double monthly, double years) {
  if (debt <= 0) return 0;
  final r = rate / 12, months = (years * 12).round();
  if (r == 0) return max(0, debt - monthly * months);
  final growth = pow(1 + r, months).toDouble();
  return max(0, debt * growth - monthly * (growth - 1) / r);
}

/// Months until a loan is paid off; infinity if the instalment does not even cover the interest.
double monthsToRepay(double debt, double rate, double monthly) {
  if (debt <= 0) return 0;
  final r = rate / 12;
  if (r == 0) return monthly > 0 ? debt / monthly : double.infinity;
  if (monthly <= debt * r) return double.infinity;
  return log(monthly / (monthly - debt * r)) / log(1 + r);
}

/// The instalment that pays off a loan in [months].
double instalment(double debt, double rate, double months) {
  if (debt <= 0 || months <= 0) return 0;
  final r = rate / 12;
  if (r == 0) return debt / months;
  return debt * r / (1 - pow(1 + r, -months));
}

// ---------------------------------------------------------------- result

/// What does not depend on the level of risk.
class Basics {
  Basics(Plan plan)
    : extra = plan.extraPercent / 100,
      living = plan.expenses.where((e) => !e.endsWithPurchase).fold(0, (s, e) => s + e.amount),
      ending = plan.expenses.where((e) => e.endsWithPurchase).fold(0, (s, e) => s + e.amount),
      allIncome = plan.income.fold(0, (s, i) => s + i.monthly),
      allAssets = plan.assets.fold(0, (s, a) => s + a.amount),
      kfw = plan.kfwLoan > 0 {
    Person? first;
    for (final p in plan.persons) {
      if (first == null || p.born < first.born) first = p;
    }
    firstName = first?.name ?? '';
    firstAge = first == null ? 0 : plan.yearOfPurchase - first.born;
    retirementYear = first == null ? 0 : first.born + plan.retirementAge;
    yearsToRetirement = first == null ? 0 : max(0, retirementYear - plan.yearOfPurchase).toDouble();
    fullRepayment = plan.untilRetirement && yearsToRetirement > 0;
  }

  /// Extra costs as a fraction of the price.
  final double extra;

  /// Monthly: living without rent, and what ends with the purchase.
  final double living, ending;
  final double allIncome, allAssets;
  final bool kfw;

  double get spending => living + ending;

  /// The person who retires first.
  late final String firstName;
  late final int firstAge, retirementYear;
  late final double yearsToRetirement;

  /// The loan has to be paid off when the first person retires.
  late final bool fullRepayment;

  /// Yearly instalment per euro of loan that pays it off until then.
  double annuityUntilRetirement(double rate) => yearsToRetirement > 0 ? 12 * instalment(1, rate, yearsToRetirement * 12) : 0;
}

enum Limit { rate, capital }

/// The calculation for one level of risk.
class Scenario {
  late double income, running, upkeep, buffer, rateFromBudget, rateFromShare, maxRate, rate;
  double get houseCosts => running + upkeep;

  /// Interest and repayment as fractions; [annuity] is their sum, raised if the loan has to end before retirement.
  late double interest, repayment, annuity, kfwAnnuity;
  late double maxLoan, maxKfw, maxBank;
  late double assets, spendingAfter, reserve, moving, capital;
  late double priceFromRate, priceFromCapital, price;
  late Limit limit;
  late double capitalMissing, priceWithCapital;
  late double tax, notary, agent, total, capitalUsed, loan, kfw, bank, monthly, mixedInterest;
  late double fixedYears, debtAfterFixed, years, laterRate;
  late double shortfall, monthsCovered, yearDone, ageDone, debtAtRetirement, rateNeeded;
  late bool doneBeforeRetirement;

  bool get possible => price > 0;
  bool get raisedRepayment => annuity > interest + repayment + 0.00005;
  double get extras => tax + notary + agent;
  double get housing => monthly + houseCosts;

  /// The loan as a fraction of the price.
  double get loanToPrice => price > 0 ? loan / price : 0;
  double get laterExtra => debtAfterFixed > 0 ? laterRate - monthly : 0;
  double get rateMissing => max(0, rateNeeded - monthly);
  double get yearlyRepaymentNeeded => loan > 0 ? max(0, rateNeeded * 12 / loan - mixedInterest) : 0;

  /// In whole thousands, as nobody negotiates about less.
  double get roundPrice => (price / 1000).floorToDouble() * 1000;
}

class Result {
  Result(this.basics, this.scenarios, this.own);

  final Basics basics;
  final List<Scenario> scenarios;

  /// The calculation backwards from the instalment the family would like to pay.
  final Scenario own;

  /// Left over per month with [own].
  double get ownLeft => own.income - basics.living - own.houseCosts - own.monthly;
  double get ownAboveLimit => own.rate - own.maxRate;

  /// The first level of risk at which [price] is within the limit; null if there is none.
  int? riskOf(double price) {
    for (var k = 0; k < risks; k++) {
      if (scenarios[k].price >= price) return k;
    }
    return null;
  }
}

/// Calculates everything. With [allInterest], all three levels use this interest in percent.
Result calculate(Plan plan, {double? allInterest}) {
  final basics = Basics(plan);
  final scenarios = [for (var k = 0; k < risks; k++) scenario(plan, basics, k, allInterest: allInterest)];
  final own = scenario(plan, basics, plan.ownBasis, fixedRate: plan.ownRate, allInterest: allInterest);
  for (final s in [...scenarios, own]) {
    _outlook(s, plan, basics, scenarios.first.income);
  }
  return Result(basics, scenarios, own);
}

/// One level of risk. With [fixedRate] the instalment is given, with [fixedPrice] the price of the house.
Scenario scenario(Plan plan, Basics g, int k, {double? fixedRate, double? fixedPrice, double? allInterest}) {
  final s = Scenario();
  final i = s.interest = (allInterest ?? plan.interest[k]) / 100;
  final t = s.repayment = plan.repayment[k] / 100;
  final ik = plan.kfwInterest / 100;

  s.income = plan.income.fold(0, (sum, x) => sum + x.monthly * x.counted[k] / 100);
  s.running = plan.area * plan.running[k];
  s.upkeep = plan.area * plan.upkeep[k];
  s.buffer = plan.buffer[k];
  s.rateFromBudget = s.income - g.living - s.houseCosts - s.buffer;
  s.rateFromShare = s.income * plan.share[k] / 100;
  s.maxRate = max(0, min(s.rateFromBudget, s.rateFromShare));
  s.rate = fixedRate == null ? s.maxRate : max(0, fixedRate);

  final perYear = s.rate * 12;
  s.annuity = g.fullRepayment ? max(i + t, g.annuityUntilRetirement(i)) : i + t;
  s.kfwAnnuity = g.fullRepayment ? max(ik + t, g.annuityUntilRetirement(ik)) : ik + t;
  s.maxKfw = s.maxBank = 0;
  if (s.annuity > 0) {
    if (plan.kfwLoan > 0 && s.kfwAnnuity > 0) {
      final cost = plan.kfwLoan * s.kfwAnnuity;
      if (perYear <= cost) {
        s.maxKfw = perYear / s.kfwAnnuity;
      } else {
        s.maxKfw = plan.kfwLoan;
        s.maxBank = (perYear - cost) / s.annuity;
      }
    } else {
      s.maxBank = perYear / s.annuity;
    }
  }
  s.maxLoan = s.maxKfw + s.maxBank;

  s.assets = plan.assets.fold(0, (sum, a) => sum + a.amount * a.counted[k] / 100);
  s.moving = plan.moving[k];
  final q = plan.minCapital[k] / 100;

  // The reserve depends on the instalment, that on the price, and the price on the capital
  // that is left after the reserve. A few rounds are enough until nothing changes any more.
  var assumed = s.rate;
  for (var round = 0; round < 40; round++) {
    s.spendingAfter = g.living + s.houseCosts + assumed;
    s.reserve = plan.reserveMonths[k] * s.spendingAfter;
    s.capital = max(0, s.assets - s.reserve - s.moving);
    s.priceFromRate = (s.maxLoan + s.capital) / (1 + g.extra);
    s.priceFromCapital = g.extra + q > 0 ? s.capital / (g.extra + q) : double.infinity;
    s.limit = s.priceFromRate <= s.priceFromCapital ? Limit.rate : Limit.capital;
    s.price = fixedPrice ?? max(0, min(s.priceFromRate, s.priceFromCapital));
    if (s.limit == Limit.capital && q < 1) {
      final needed = (g.extra + q) * s.maxLoan / (1 - q);
      s.capitalMissing = max(0, needed - s.capital);
      s.priceWithCapital = (s.maxLoan + needed) / (1 + g.extra);
    } else {
      s.capitalMissing = 0;
      s.priceWithCapital = s.price;
    }
    s.tax = s.price * plan.tax / 100;
    s.notary = s.price * plan.notary / 100;
    s.agent = s.price * plan.agent / 100;
    s.total = s.price + s.extras;
    s.capitalUsed = min(s.capital, s.total);
    s.loan = max(0, s.total - s.capital);
    s.kfw = min(fixedPrice == null ? s.maxKfw : plan.kfwLoan, s.loan);
    s.bank = s.loan - s.kfw;
    s.monthly = (s.kfw * s.kfwAnnuity + s.bank * s.annuity) / 12;
    s.mixedInterest = s.loan > 0 ? (s.kfw * ik + s.bank * i) / s.loan : i;
    if ((s.monthly - assumed).abs() < 0.01) break;
    assumed = (assumed + s.monthly) / 2;
  }

  s.fixedYears = plan.fixedYears[k];
  s.debtAfterFixed = remainingDebt(s.loan, s.mixedInterest, s.monthly, s.fixedYears);
  final months = monthsToRepay(s.loan, s.mixedInterest, s.monthly);
  s.years = months / 12;
  final later = months - s.fixedYears * 12;
  s.laterRate = s.debtAfterFixed > 0 && later.isFinite && later > 0 ? instalment(s.debtAfterFixed, plan.laterInterest / 100, later) : 0;
  return s;
}

/// What happens if things turn out differently, and whether the loan ends before retirement.
void _outlook(Scenario s, Plan plan, Basics g, double safeIncome) {
  s.shortfall = s.price > 0 ? max(0, g.living + s.houseCosts + s.monthly - safeIncome) : 0;
  s.monthsCovered = s.shortfall > 0.5 ? s.reserve / s.shortfall : double.infinity;
  s.ageDone = g.firstAge + s.years;
  s.yearDone = plan.yearOfPurchase + s.years;
  s.debtAtRetirement = s.loan > 0 ? remainingDebt(s.loan, s.mixedInterest, s.monthly, g.yearsToRetirement) : 0;
  s.doneBeforeRetirement = s.loan <= 0 || s.years <= g.yearsToRetirement + 0.04;
  s.rateNeeded = s.loan > 0 && g.yearsToRetirement > 0 ? instalment(s.loan, s.mixedInterest, g.yearsToRetirement * 12) : 0;
}

/// The financing of a house with a given price.
Scenario financing(Plan plan, int k, double price) {
  final basics = Basics(plan);
  final s = scenario(plan, basics, k, fixedPrice: price);
  _outlook(s, plan, basics, plan.income.fold(0, (sum, x) => sum + x.monthly * x.counted[0] / 100));
  return s;
}
