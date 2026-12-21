import 'dart:async';

import 'package:cute_kid_fonts_flame/cute_kid_fonts_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ol1n_liveops/ol1n_liveops.dart';
import 'package:path_provider/path_provider.dart';

import 'app_state.dart';
import 'corrections_screen.dart';
import 'l10n/app_localizations.dart';
import 'factory/factory_controller.dart';
import 'factory/factory_screen.dart';
import 'journal/journal_screen.dart';
import 'lab/lab_controller.dart';
import 'lab/lab_screen.dart';
import 'lexikon/lexikon_screen.dart';
import 'lexikon/notation.dart';
import 'settings_screen.dart';
import 'store/free_tier.dart';
import 'store/shop_screen.dart';
import 'store/shop.dart';
import 'store/rating.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  unawaited(getApplicationSupportDirectory().then(initRating).catchError((Object _) {}));
  runApp(const ProviderScope(child: ChemoMatApp()));
}

/// The app theme with the kid fonts (also used by screenshot tests).
ThemeData chemoTheme() {
  final base = ThemeData(colorSchemeSeed: const Color(0xFF4FC3A1), brightness: Brightness.dark);
  return base.copyWith(textTheme: KidTextTheme.apply(base.textTheme));
}

class ChemoMatApp extends StatelessWidget {
  const ChemoMatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: chemoTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _Home(),
    );
  }
}

class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> with WidgetsBindingObserver {
  Timer? _autosave;
  bool _caughtUp = false;
  Shop? _shop;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Autosave every 30 s and when the app goes away (§9).
    _autosave = Timer.periodic(const Duration(seconds: 30), (_) => _save());
  }

  @override
  void dispose() {
    _autosave?.cancel();
    _shop?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) _save();
    if (state == AppLifecycleState.resumed) _catchUp();
  }

  void _save() {
    final lab = ref.read(labControllerProvider).value;
    final f = ref.read(factoryControllerProvider).value;
    if (lab == null) return;
    if (f != null) storeFactory(lab, f, DateTime.now());
    ref.read(saveFileProvider).value?.save(lab.progress);
  }

  void _catchUp() {
    final lab = ref.read(labControllerProvider).value;
    final f = ref.read(factoryControllerProvider).value;
    if (lab == null || f == null) return;
    final added = catchUpFactory(lab, f, DateTime.now());
    final shown = added.entries.where((e) => e.value >= 1).toList();
    if (shown.isEmpty || !mounted) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final list = shown.map((e) => '${e.value.floor()} × ${wordFor(lab.content, e.key, lang)}');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${l.awayTitle} ${list.join(', ')}')));
  }

  @override
  Widget build(BuildContext context) {
    final lab = ref.watch(labControllerProvider);
    final factory = ref.watch(factoryControllerProvider);
    if (!_caughtUp && factory.hasValue) {
      _caughtUp = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _catchUp());
    }
    return lab.when(
      data: (c) => _lab(context, c, factory.value),
      loading: () => const ColoredBox(
        color: Color(0xFF2E3B55),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ColoredBox(
        color: const Color(0xFF2E3B55),
        child: Center(child: Text('$e')),
      ),
    );
  }

  /// The pack and full-game purchases; it listens for purchases the store
  /// finishes late (no network on its own, U7).
  Shop _shopFor(LabController c) => _shop ??= Shop(
    StoreBackend(),
    owned: {
      if (c.progress.fullGame) FreeTier.full,
      for (final p in Pack.values)
        if (c.progress.packs.contains(p.name)) p.product,
    },
    onOwned: (product) {
      c.own(product);
      if (c.owns(Pack.factory)) ref.read(factoryControllerProvider).value?.chapterLimit = null;
      _save();
    },
  )..listen();

  Widget _lab(BuildContext context, LabController c, FactoryController? f) {
    void save() => _save();
    c.onJournal = save;
    c.onExperimentDone = () => Ol1nLiveOps.coreAction(kCoreAction);
    void push(Widget page) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    // Without a sale no store is asked at all and no shop entry shows.
    final shop = FreeTier.sale ? _shopFor(c) : null;
    final VoidCallback? fullGame = shop == null ? null : () => openShop(context, shop, c);
    Widget factoryScreen(FactoryController f) => FactoryScreen(
      controller: f,
      notation: () => c.progress.notation,
      style: () => c.artStyle,
      onLab: () => Navigator.popUntil(context, (r) => r.isFirst),
      onFullGame: fullGame,
    );
    c.onMakeBig = f == null
        ? null
        : (machine) {
            Navigator.popUntil(context, (r) => r.isFirst);
            f.focusMachine(machine);
            push(factoryScreen(f));
          };
    return LabScreen(
      controller: c,
      onProgress: save,
      onLexikon: () => push(
        LexikonScreen(
          controller: c,
          onTry: (id) {
            Navigator.popUntil(context, (r) => r.isFirst);
            c.tryCard(id);
          },
        ),
      ),
      onJournal: () => push(JournalScreen(controller: c, onSave: save)),
      onSettings: () => push(
        SettingsScreen(
          controller: c,
          onSave: save,
          onFullGame: fullGame,
          onRate: () => rateApp(context),
          onCorrections: () async {
            final entries = await ref.read(changelogProvider.future);
            if (mounted) push(CorrectionsScreen(entries: entries));
          },
        ),
      ),
      onFullGame: fullGame,
      onFactory: f == null ? null : () => push(factoryScreen(f)),
    );
  }
}
