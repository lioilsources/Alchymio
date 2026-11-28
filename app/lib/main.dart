import 'package:cute_kid_fonts_flame/cute_kid_fonts_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_state.dart';
import 'l10n/app_localizations.dart';
import 'journal/journal_screen.dart';
import 'lab/lab_controller.dart';
import 'lab/lab_screen.dart';
import 'lexikon/lexikon_screen.dart';
import 'settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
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

class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lab = ref.watch(labControllerProvider);
    return lab.when(
      data: (c) => _lab(context, ref, c),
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

  Widget _lab(BuildContext context, WidgetRef ref, LabController c) {
    void save() => ref.read(saveFileProvider).value?.save(c.progress);
    c.onJournal = save;
    void push(Widget page) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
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
      onSettings: () => push(SettingsScreen(controller: c, onSave: save)),
    );
  }
}
