/// Everything that depends on the language: texts, numbers and amounts of money.
///
/// Texts stand where they are used, as pairs: `t('Suche', 'Search')`. So a missing
/// translation cannot happen, and both versions are always changed together.
library;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';

enum Lang { de, en }

class Texts {
  const Texts(this.lang);

  final Lang lang;

  bool get german => lang == Lang.de;

  String call(String de, String en) => german ? de : en;

  /// 1234 -> "1.234" or "1,234"
  String number(num value) => '${value.round()}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => german ? '.' : ',');

  /// 7.85 -> "7,9" or "7.9"; with [digits] 2 "7,85"
  String decimal(double value, [int digits = 1]) => value.toStringAsFixed(digits).replaceAll('.', german ? ',' : '.');

  /// Without needless zeros: 3.0 -> "3", 3.57 -> "3,57"
  String short(double value) {
    final text = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    final parts = text.split('.');
    return [number(int.parse(parts.first)), ...parts.skip(1)].join(german ? ',' : '.');
  }

  /// 298000 -> "298.000 €" or "€298,000"; "–" for what cannot be said
  String money(double value) {
    if (!value.isFinite) return '–';
    final amount = number(value.abs()), minus = value.round() < 0 ? '−' : '';
    return german ? '$minus$amount\u00a0€' : '$minus€$amount';
  }

  /// 0.0812 -> "8,1 %" or "8.1%"
  String percent(double fraction, [int digits = 1]) => '${decimal(fraction * 100, digits)}${german ? '\u00a0%' : '%'}';

  /// 12.4 -> "12,4 Jahre"
  String years(double value) => value.isFinite ? '${decimal(value)}\u00a0${call('Jahre', 'years')}' : call('nie', 'never');

  /// 0.4 -> "400 m", 3.26 -> "3,3 km", 42.1 -> "42 km"
  String distance(double km) {
    if (km < 0.95) return '${(km * 10).ceil() * 100}\u00a0m';
    return '${km < 10 ? decimal(km) : km.round()}\u00a0km';
  }

  /// "1.234,5", "1,234.5", "298.000 €" -> number; null if it is none. Dots and commas are read as in [lang].
  double? parse(String text) {
    var s = text.replaceAll(RegExp(r'[€%\s\u00a0]'), '');
    if (s.isEmpty) return null;
    final comma = german ? ',' : '.', dot = german ? '.' : ',';
    // A single "4.5" typed on a German keyboard means four and a half, "4.500" four and a half thousand.
    if (s.contains(comma) || RegExp('^-?\\d{1,3}(${RegExp.escape(dot)}\\d{3})+\$').hasMatch(s)) s = s.replaceAll(dot, '');
    final value = double.tryParse(s.replaceAll(',', '.'));
    return value != null && value.isFinite ? value : null;
  }

  // ---------------------------------------------------------------- dates

  static const _monthsDe = ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
  static const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  /// "2026-10" -> "Oktober 2026"
  String month(String iso) => '${(german ? _monthsDe : _monthsEn)[int.parse(iso.substring(5, 7)) - 1]} ${iso.substring(0, 4)}';

  // ---------------------------------------------------------------- access

  static Texts of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TextsScope>()!.texts;
}

class TextsScope extends InheritedWidget {
  const TextsScope({super.key, required this.texts, required super.child});

  final Texts texts;

  @override
  bool updateShouldNotify(TextsScope old) => old.texts.lang != texts.lang;
}

/// German labels for the few texts that come from Flutter itself, mostly for screen readers.
class GermanLabels extends DefaultMaterialLocalizations {
  const GermanLabels();

  static const delegates = <LocalizationsDelegate<Object>>[_LabelsDelegate(), _CupertinoDelegate()];

  @override
  String get backButtonTooltip => 'Zurück';
  @override
  String get closeButtonTooltip => 'Schließen';
  @override
  String get closeButtonLabel => 'Schließen';
  @override
  String get cancelButtonLabel => 'Abbrechen';
  @override
  String get okButtonLabel => 'OK';
  @override
  String get copyButtonLabel => 'Kopieren';
  @override
  String get cutButtonLabel => 'Ausschneiden';
  @override
  String get pasteButtonLabel => 'Einfügen';
  @override
  String get selectAllButtonLabel => 'Alles auswählen';
  @override
  String get modalBarrierDismissLabel => 'Schließen';
  @override
  String get licensesPageTitle => 'Lizenzen';
  @override
  String get viewLicensesButtonLabel => 'Lizenzen ansehen';
  @override
  String get expandedIconTapHint => 'Zuklappen';
  @override
  String get collapsedIconTapHint => 'Aufklappen';
  @override
  String get refreshIndicatorSemanticLabel => 'Aktualisieren';
  @override
  String licensesPackageDetailText(int licenseCount) => licenseCount == 1 ? '1 Lizenz' : '$licenseCount Lizenzen';
  @override
  String tabLabel({required int tabIndex, required int tabCount}) => 'Tab $tabIndex von $tabCount';
}

class _LabelsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _LabelsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'de';
  @override
  Future<MaterialLocalizations> load(Locale locale) async => const GermanLabels();
  @override
  bool shouldReload(_LabelsDelegate old) => false;
}

/// Flutter insists on these for every language; the app uses no such widgets itself.
class _CupertinoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'de';
  @override
  Future<CupertinoLocalizations> load(Locale locale) => DefaultCupertinoLocalizations.load(locale);
  @override
  bool shouldReload(_CupertinoDelegate old) => false;
}
