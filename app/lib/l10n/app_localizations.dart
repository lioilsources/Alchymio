import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_cs.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('cs'), Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In cs, this message translates to:
  /// **'ChemoMat'**
  String get appTitle;

  /// No description provided for @catalog.
  ///
  /// In cs, this message translates to:
  /// **'Pokusy'**
  String get catalog;

  /// No description provided for @freeTable.
  ///
  /// In cs, this message translates to:
  /// **'Volný stůl'**
  String get freeTable;

  /// No description provided for @kitchenShelf.
  ///
  /// In cs, this message translates to:
  /// **'Kuchyňská police'**
  String get kitchenShelf;

  /// No description provided for @schoolShelf.
  ///
  /// In cs, this message translates to:
  /// **'Školní skříňka'**
  String get schoolShelf;

  /// No description provided for @wearGoggles.
  ///
  /// In cs, this message translates to:
  /// **'Nasaď brýle'**
  String get wearGoggles;

  /// No description provided for @sink.
  ///
  /// In cs, this message translates to:
  /// **'Umyvadlo'**
  String get sink;

  /// No description provided for @hood.
  ///
  /// In cs, this message translates to:
  /// **'Digestoř'**
  String get hood;

  /// No description provided for @toolSpoon.
  ///
  /// In cs, this message translates to:
  /// **'Lžička'**
  String get toolSpoon;

  /// No description provided for @toolDropper.
  ///
  /// In cs, this message translates to:
  /// **'Kapátko'**
  String get toolDropper;

  /// No description provided for @toolRod.
  ///
  /// In cs, this message translates to:
  /// **'Tyčinka'**
  String get toolRod;

  /// No description provided for @toolSplint.
  ///
  /// In cs, this message translates to:
  /// **'Špejle'**
  String get toolSplint;

  /// No description provided for @burner.
  ///
  /// In cs, this message translates to:
  /// **'Kahan'**
  String get burner;

  /// No description provided for @lineWelcome.
  ///
  /// In cs, this message translates to:
  /// **'Ahoj, já jsem Bublík! Vyber si pokus, nebo si hraj u volného stolu.'**
  String get lineWelcome;

  /// No description provided for @lineGoggles.
  ///
  /// In cs, this message translates to:
  /// **'Nejdřív brýle! Bez nich lahve neotevřeme.'**
  String get lineGoggles;

  /// No description provided for @linePickBottle.
  ///
  /// In cs, this message translates to:
  /// **'Ťukni na láhev a pak na nádobu.'**
  String get linePickBottle;

  /// No description provided for @lineHood.
  ///
  /// In cs, this message translates to:
  /// **'Tohle patří do digestoře. Přesuň nádobu doprava.'**
  String get lineHood;

  /// No description provided for @lineNothing.
  ///
  /// In cs, this message translates to:
  /// **'Nic se nestalo. Zkus přidat něco kyselého, nebo zahřát.'**
  String get lineNothing;

  /// No description provided for @lineSplintUnlit.
  ///
  /// In cs, this message translates to:
  /// **'Špejli nejdřív zapal o kahan.'**
  String get lineSplintUnlit;

  /// No description provided for @lineSplintLit.
  ///
  /// In cs, this message translates to:
  /// **'Špejle hoří. Přibliž ji k nádobě.'**
  String get lineSplintLit;

  /// No description provided for @lineAlarm.
  ///
  /// In cs, this message translates to:
  /// **'Stop! Vzniká jedovatý plyn. Odsávání běží.'**
  String get lineAlarm;

  /// No description provided for @linePredictionRight.
  ///
  /// In cs, this message translates to:
  /// **'Přesně tak! Hvězda navíc.'**
  String get linePredictionRight;

  /// No description provided for @linePredictionWrong.
  ///
  /// In cs, this message translates to:
  /// **'Uvidíme… pokus to ukáže.'**
  String get linePredictionWrong;

  /// No description provided for @lineSuccess.
  ///
  /// In cs, this message translates to:
  /// **'Povedlo se!'**
  String get lineSuccess;

  /// No description provided for @lineFull.
  ///
  /// In cs, this message translates to:
  /// **'Nádoba je plná.'**
  String get lineFull;

  /// No description provided for @lineLocked.
  ///
  /// In cs, this message translates to:
  /// **'Počkej, nejdřív mi řekni, co se stane.'**
  String get lineLocked;

  /// No description provided for @lineEmptied.
  ///
  /// In cs, this message translates to:
  /// **'Vylito a umyto.'**
  String get lineEmptied;

  /// No description provided for @lineRelight.
  ///
  /// In cs, this message translates to:
  /// **'Špejle vzplála: je tam kyslík!'**
  String get lineRelight;

  /// No description provided for @lineExtinguish.
  ///
  /// In cs, this message translates to:
  /// **'Špejle zhasla: je tam oxid uhličitý.'**
  String get lineExtinguish;

  /// No description provided for @predictTitle.
  ///
  /// In cs, this message translates to:
  /// **'Co myslíš, že se stane?'**
  String get predictTitle;

  /// No description provided for @fx_nothing.
  ///
  /// In cs, this message translates to:
  /// **'Nic'**
  String get fx_nothing;

  /// No description provided for @fx_foam.
  ///
  /// In cs, this message translates to:
  /// **'Pěna'**
  String get fx_foam;

  /// No description provided for @fx_bubbles.
  ///
  /// In cs, this message translates to:
  /// **'Bublinky'**
  String get fx_bubbles;

  /// No description provided for @fx_color.
  ///
  /// In cs, this message translates to:
  /// **'Jedna barva'**
  String get fx_color;

  /// No description provided for @fx_colors.
  ///
  /// In cs, this message translates to:
  /// **'Duha barev'**
  String get fx_colors;

  /// No description provided for @fx_flame.
  ///
  /// In cs, this message translates to:
  /// **'Plamen'**
  String get fx_flame;

  /// No description provided for @fx_blue.
  ///
  /// In cs, this message translates to:
  /// **'Zmodrá'**
  String get fx_blue;

  /// No description provided for @fx_red.
  ///
  /// In cs, this message translates to:
  /// **'Zčervená'**
  String get fx_red;

  /// No description provided for @fx_pink.
  ///
  /// In cs, this message translates to:
  /// **'Zůstane růžová'**
  String get fx_pink;

  /// No description provided for @fx_clear.
  ///
  /// In cs, this message translates to:
  /// **'Barva zmizí'**
  String get fx_clear;

  /// No description provided for @fx_bang.
  ///
  /// In cs, this message translates to:
  /// **'Štěkne to'**
  String get fx_bang;

  /// No description provided for @fx_copper.
  ///
  /// In cs, this message translates to:
  /// **'Hřebík zčervená'**
  String get fx_copper;

  /// No description provided for @fx_boil.
  ///
  /// In cs, this message translates to:
  /// **'Začne vařit'**
  String get fx_boil;

  /// No description provided for @resultTitle.
  ///
  /// In cs, this message translates to:
  /// **'Hotovo!'**
  String get resultTitle;

  /// No description provided for @resultNewCard.
  ///
  /// In cs, this message translates to:
  /// **'Nová karta'**
  String get resultNewCard;

  /// No description provided for @again.
  ///
  /// In cs, this message translates to:
  /// **'Znovu'**
  String get again;

  /// No description provided for @nextExperiment.
  ///
  /// In cs, this message translates to:
  /// **'Další pokus'**
  String get nextExperiment;

  /// No description provided for @alarmTitle.
  ///
  /// In cs, this message translates to:
  /// **'Pozor!'**
  String get alarmTitle;

  /// No description provided for @alarmText.
  ///
  /// In cs, this message translates to:
  /// **'Proto se doma nikdy nemíchají čisticí prostředky.'**
  String get alarmText;

  /// No description provided for @close.
  ///
  /// In cs, this message translates to:
  /// **'Zavřít'**
  String get close;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['cs', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'cs':
      return AppLocalizationsCs();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
