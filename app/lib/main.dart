import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'budget_page.dart';
import 'house_page.dart';
import 'houses_page.dart';
import 'interest.dart';
import 'loan_page.dart';
import 'planner.dart';
import 'services.dart';
import 'settings_page.dart';
import 'share.dart';
import 'spots.dart';
import 'store.dart';
import 'texts.dart';
import 'tips_page.dart';
import 'ui.dart';

/// The language somebody has chosen, else that of the device.
Texts textsFor(Lang? chosen) => Texts(chosen ?? (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'de' ? Lang.de : Lang.en));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Palette.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final folder = kIsWeb ? null : await getApplicationSupportDirectory();
  final planner = Planner(store: Store(folder), textsFor: textsFor);
  runApp(HomeSweetHomeApp(services: Services(planner: planner, interest: InterestRates(), towns: await Towns.load(), locate: locatePhone)));
}

class HomeSweetHomeApp extends StatefulWidget {
  const HomeSweetHomeApp({super.key, required this.services});

  final Services services;

  @override
  State<HomeSweetHomeApp> createState() => _HomeSweetHomeAppState();
}

class _HomeSweetHomeAppState extends State<HomeSweetHomeApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {}); // the phone's language changed

  /// Leaving the app: do not wait for the timer.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) widget.services.planner.save();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.services.planner,
    builder: (context, _) {
      final texts = widget.services.planner.texts;
      return TextsScope(
        texts: texts,
        child: MaterialApp(
          title: 'HomeSweetHome',
          debugShowCheckedModeBanner: false,
          theme: appTheme(),
          locale: Locale(texts.lang.name),
          supportedLocales: const [Locale('de'), Locale('en')],
          localizationsDelegates: GermanLabels.delegates,
          // On the website, filters and pages can also be pushed with the mouse.
          scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          // Lines that run across a whole computer screen are hard to read.
          builder: (context, child) => ColoredBox(
            color: Palette.background,
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: child)),
          ),
          home: HomePage(services: widget.services),
        ),
      );
    },
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.services});

  final Services services;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _pages = PageController();
  int _tab = 0;

  static const _housesTab = 1;

  @override
  void initState() {
    super.initState();
    unawaited(listenForShared(_shared));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// An advert from another app: read it and show whether the house fits.
  void _shared(String text) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    Navigator.popUntil(context, (route) => route.isFirst);
    _pages.jumpToPage(_housesTab);
    unawaited(addHouse(context, widget.services, shared: text));
  });

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context), services = widget.services;
    final tabs = [
      (t('Budget', 'Budget'), 'HomeSweetHome', Icons.calculate_outlined, Icons.calculate),
      (t('Häuser', 'Houses'), t('Häuser finden und prüfen', 'Find and check houses'), Icons.home_work_outlined, Icons.home_work),
      (t('Kredit', 'Loan'), t('Kredit und Zinsen', 'Loan and interest'), Icons.account_balance_outlined, Icons.account_balance),
      (t('Tipps', 'Tips'), t('Nächste Schritte', 'Next steps'), Icons.lightbulb_outline, Icons.lightbulb),
    ];
    return PopScope(
      canPop: _tab == 0, // back leads to the first tab before it leaves the app
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _pages.jumpToPage(0);
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: Row(children: [const HouseMark(), const SizedBox(width: 10), Flexible(child: Text(tabs[_tab].$2, overflow: TextOverflow.ellipsis))]),
          actions: [
            IconButton(
              tooltip: t('Einstellungen', 'Settings'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SettingsPage(services: services))),
            ),
          ],
        ),
        body: PageView(
          controller: _pages,
          onPageChanged: (i) {
            FocusScope.of(context).unfocus();
            setState(() => _tab = i);
          },
          children: [BudgetPage(services: services), HousesPage(services: services), LoanPage(services: services), TipsPage(services: services)],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => (i - _tab).abs() == 1 ? _pages.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut) : _pages.jumpToPage(i),
          destinations: [
            for (final (name, _, icon, selected) in tabs) NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: name),
          ],
        ),
      ),
    );
  }
}
