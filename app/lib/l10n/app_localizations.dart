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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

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

  /// No description provided for @fx_balloon.
  ///
  /// In cs, this message translates to:
  /// **'Balónek se nafoukne'**
  String get fx_balloon;

  /// No description provided for @fx_crystals.
  ///
  /// In cs, this message translates to:
  /// **'Krystalky'**
  String get fx_crystals;

  /// No description provided for @fx_light.
  ///
  /// In cs, this message translates to:
  /// **'Oslnivé světlo'**
  String get fx_light;

  /// No description provided for @fx_precipitate.
  ///
  /// In cs, this message translates to:
  /// **'Sraženina'**
  String get fx_precipitate;

  /// No description provided for @lineSolidsOnly.
  ///
  /// In cs, this message translates to:
  /// **'Kleště udrží jen kousek pevné látky.'**
  String get lineSolidsOnly;

  /// No description provided for @lineBalloonNo.
  ///
  /// In cs, this message translates to:
  /// **'Balónek jde navléknout jen na úzké hrdlo: na baňku nebo zkumavku.'**
  String get lineBalloonNo;

  /// No description provided for @lineCoolFirst.
  ///
  /// In cs, this message translates to:
  /// **'Nejdřív zhasni kahan a nech misku vychladnout.'**
  String get lineCoolFirst;

  /// No description provided for @lineHourglassOn.
  ///
  /// In cs, this message translates to:
  /// **'Přesýpací hodiny: čas běží desetkrát rychleji.'**
  String get lineHourglassOn;

  /// No description provided for @lineHourglassOff.
  ///
  /// In cs, this message translates to:
  /// **'Čas zase běží normálně.'**
  String get lineHourglassOff;

  /// No description provided for @lexikon.
  ///
  /// In cs, this message translates to:
  /// **'Lexikon kouzel'**
  String get lexikon;

  /// No description provided for @journal.
  ///
  /// In cs, this message translates to:
  /// **'Deník'**
  String get journal;

  /// No description provided for @settings.
  ///
  /// In cs, this message translates to:
  /// **'Nastavení'**
  String get settings;

  /// No description provided for @typeSpell.
  ///
  /// In cs, this message translates to:
  /// **'Kouzla'**
  String get typeSpell;

  /// No description provided for @typeSubstance.
  ///
  /// In cs, this message translates to:
  /// **'Látky'**
  String get typeSubstance;

  /// No description provided for @typeEquipment.
  ///
  /// In cs, this message translates to:
  /// **'Pomůcky'**
  String get typeEquipment;

  /// No description provided for @typeProcess.
  ///
  /// In cs, this message translates to:
  /// **'Postupy'**
  String get typeProcess;

  /// No description provided for @typeElement.
  ///
  /// In cs, this message translates to:
  /// **'Prvky'**
  String get typeElement;

  /// No description provided for @locked.
  ///
  /// In cs, this message translates to:
  /// **'Tahle karta je zatím zamčená.'**
  String get locked;

  /// No description provided for @tryIt.
  ///
  /// In cs, this message translates to:
  /// **'Vyzkoušej'**
  String get tryIt;

  /// No description provided for @tryHome.
  ///
  /// In cs, this message translates to:
  /// **'Zkus doma s dospělým'**
  String get tryHome;

  /// No description provided for @reportMistake.
  ///
  /// In cs, this message translates to:
  /// **'Našel jsi chybu?'**
  String get reportMistake;

  /// No description provided for @sectionEquation.
  ///
  /// In cs, this message translates to:
  /// **'Rovnice'**
  String get sectionEquation;

  /// No description provided for @sectionSee.
  ///
  /// In cs, this message translates to:
  /// **'Co uvidíš'**
  String get sectionSee;

  /// No description provided for @sectionWhy.
  ///
  /// In cs, this message translates to:
  /// **'Proč se to děje'**
  String get sectionWhy;

  /// No description provided for @sectionAbout.
  ///
  /// In cs, this message translates to:
  /// **'Co to je'**
  String get sectionAbout;

  /// No description provided for @sectionSimplification.
  ///
  /// In cs, this message translates to:
  /// **'Co hra zjednodušuje'**
  String get sectionSimplification;

  /// No description provided for @sectionWhere.
  ///
  /// In cs, this message translates to:
  /// **'Kde to potkáš'**
  String get sectionWhere;

  /// No description provided for @sectionSafety.
  ///
  /// In cs, this message translates to:
  /// **'Bezpečnost'**
  String get sectionSafety;

  /// No description provided for @sectionNeeds.
  ///
  /// In cs, this message translates to:
  /// **'Budeš potřebovat'**
  String get sectionNeeds;

  /// No description provided for @sectionRelated.
  ///
  /// In cs, this message translates to:
  /// **'Souvisí'**
  String get sectionRelated;

  /// No description provided for @sectionFormula.
  ///
  /// In cs, this message translates to:
  /// **'Vzorec'**
  String get sectionFormula;

  /// No description provided for @depthWizard.
  ///
  /// In cs, this message translates to:
  /// **'Kouzelník'**
  String get depthWizard;

  /// No description provided for @depthApprentice.
  ///
  /// In cs, this message translates to:
  /// **'Učeň'**
  String get depthApprentice;

  /// No description provided for @depthMaster.
  ///
  /// In cs, this message translates to:
  /// **'Mistr'**
  String get depthMaster;

  /// No description provided for @safetyHome.
  ///
  /// In cs, this message translates to:
  /// **'Jde i doma s dospělým'**
  String get safetyHome;

  /// No description provided for @safetySchool.
  ///
  /// In cs, this message translates to:
  /// **'Jen ve škole s učitelem'**
  String get safetySchool;

  /// No description provided for @safetyGame.
  ///
  /// In cs, this message translates to:
  /// **'Jen ve hře'**
  String get safetyGame;

  /// No description provided for @homeItems.
  ///
  /// In cs, this message translates to:
  /// **'Co budeš potřebovat'**
  String get homeItems;

  /// No description provided for @homeSteps.
  ///
  /// In cs, this message translates to:
  /// **'Postup'**
  String get homeSteps;

  /// No description provided for @homeSafety.
  ///
  /// In cs, this message translates to:
  /// **'Než začneš'**
  String get homeSafety;

  /// No description provided for @elementPure.
  ///
  /// In cs, this message translates to:
  /// **'Máš ho čistý.'**
  String get elementPure;

  /// No description provided for @elementCompound.
  ///
  /// In cs, this message translates to:
  /// **'Potkal jsi ho ve sloučenině.'**
  String get elementCompound;

  /// No description provided for @elementNone.
  ///
  /// In cs, this message translates to:
  /// **'Ještě jsi ho nepotkal.'**
  String get elementNone;

  /// No description provided for @elementMet.
  ///
  /// In cs, this message translates to:
  /// **'Kde jsi ho potkal'**
  String get elementMet;

  /// No description provided for @journalEmpty.
  ///
  /// In cs, this message translates to:
  /// **'Deník je zatím prázdný. Udělej pokus!'**
  String get journalEmpty;

  /// No description provided for @journalMixed.
  ///
  /// In cs, this message translates to:
  /// **'Smíchal jsi'**
  String get journalMixed;

  /// No description provided for @journalSeen.
  ///
  /// In cs, this message translates to:
  /// **'Co bylo vidět'**
  String get journalSeen;

  /// No description provided for @journalPredicted.
  ///
  /// In cs, this message translates to:
  /// **'Tvůj tip'**
  String get journalPredicted;

  /// No description provided for @journalDraw.
  ///
  /// In cs, this message translates to:
  /// **'Nakresli'**
  String get journalDraw;

  /// No description provided for @journalClear.
  ///
  /// In cs, this message translates to:
  /// **'Smazat'**
  String get journalClear;

  /// No description provided for @journalDone.
  ///
  /// In cs, this message translates to:
  /// **'Hotovo'**
  String get journalDone;

  /// No description provided for @journalDiscovery.
  ///
  /// In cs, this message translates to:
  /// **'Objev u volného stolu'**
  String get journalDiscovery;

  /// No description provided for @notationTitle.
  ///
  /// In cs, this message translates to:
  /// **'Úroveň zápisu rovnic'**
  String get notationTitle;

  /// No description provided for @notation0.
  ///
  /// In cs, this message translates to:
  /// **'Obrázky'**
  String get notation0;

  /// No description provided for @notation1.
  ///
  /// In cs, this message translates to:
  /// **'Slova'**
  String get notation1;

  /// No description provided for @notation2.
  ///
  /// In cs, this message translates to:
  /// **'Vzorce'**
  String get notation2;

  /// No description provided for @notation3.
  ///
  /// In cs, this message translates to:
  /// **'Rovnice'**
  String get notation3;

  /// No description provided for @gateTitle.
  ///
  /// In cs, this message translates to:
  /// **'Pro dospělé'**
  String get gateTitle;

  /// No description provided for @gateOk.
  ///
  /// In cs, this message translates to:
  /// **'Pokračovat'**
  String get gateOk;

  /// No description provided for @gateWrong.
  ///
  /// In cs, this message translates to:
  /// **'To není ono.'**
  String get gateWrong;

  /// No description provided for @feedbackSubject.
  ///
  /// In cs, this message translates to:
  /// **'ChemoMat: chyba v obsahu'**
  String get feedbackSubject;

  /// No description provided for @gateQuestion.
  ///
  /// In cs, this message translates to:
  /// **'Kolik je {a} × {b}?'**
  String gateQuestion(int a, int b);

  /// No description provided for @factory.
  ///
  /// In cs, this message translates to:
  /// **'Fabrika'**
  String get factory;

  /// No description provided for @lab.
  ///
  /// In cs, this message translates to:
  /// **'LAB'**
  String get lab;

  /// No description provided for @coins.
  ///
  /// In cs, this message translates to:
  /// **'Mince'**
  String get coins;

  /// No description provided for @energy.
  ///
  /// In cs, this message translates to:
  /// **'Energie: vyrobeno / potřeba'**
  String get energy;

  /// No description provided for @eco.
  ///
  /// In cs, this message translates to:
  /// **'Eko-skóre'**
  String get eco;

  /// No description provided for @flows.
  ///
  /// In cs, this message translates to:
  /// **'Co kam teče'**
  String get flows;

  /// No description provided for @rotate.
  ///
  /// In cs, this message translates to:
  /// **'Otočit'**
  String get rotate;

  /// No description provided for @demolish.
  ///
  /// In cs, this message translates to:
  /// **'Zbourat'**
  String get demolish;

  /// No description provided for @deliver.
  ///
  /// In cs, this message translates to:
  /// **'Odevzdat'**
  String get deliver;

  /// No description provided for @recipe.
  ///
  /// In cs, this message translates to:
  /// **'Recept'**
  String get recipe;

  /// No description provided for @storageTitle.
  ///
  /// In cs, this message translates to:
  /// **'Sklad'**
  String get storageTitle;

  /// No description provided for @dispense.
  ///
  /// In cs, this message translates to:
  /// **'Ťukni na látku, kterou má Sklad vydávat dolním hrdlem.'**
  String get dispense;

  /// No description provided for @filter.
  ///
  /// In cs, this message translates to:
  /// **'Propustí jen'**
  String get filter;

  /// No description provided for @bridgeLength.
  ///
  /// In cs, this message translates to:
  /// **'Délka mostu'**
  String get bridgeLength;

  /// No description provided for @statusRunning.
  ///
  /// In cs, this message translates to:
  /// **'Běží'**
  String get statusRunning;

  /// No description provided for @statusWaiting.
  ///
  /// In cs, this message translates to:
  /// **'Čeká na suroviny'**
  String get statusWaiting;

  /// No description provided for @statusFull.
  ///
  /// In cs, this message translates to:
  /// **'Plný výstup: odveď produkty'**
  String get statusFull;

  /// No description provided for @statusNoPower.
  ///
  /// In cs, this message translates to:
  /// **'Málo energie'**
  String get statusNoPower;

  /// No description provided for @statusIdle.
  ///
  /// In cs, this message translates to:
  /// **'Vyber recept'**
  String get statusIdle;

  /// No description provided for @buildLocked.
  ///
  /// In cs, this message translates to:
  /// **'Ještě zamčeno: splň zakázku.'**
  String get buildLocked;

  /// No description provided for @buildNoCoins.
  ///
  /// In cs, this message translates to:
  /// **'Málo mincí.'**
  String get buildNoCoins;

  /// No description provided for @buildOutOfPlot.
  ///
  /// In cs, this message translates to:
  /// **'Tenhle pozemek ještě nemáš.'**
  String get buildOutOfPlot;

  /// No description provided for @buildBlocked.
  ///
  /// In cs, this message translates to:
  /// **'Sem se stavět nedá.'**
  String get buildBlocked;

  /// No description provided for @buildNeedsWater.
  ///
  /// In cs, this message translates to:
  /// **'Pumpa patří na vodu.'**
  String get buildNeedsWater;

  /// No description provided for @buildNeedsDeposit.
  ///
  /// In cs, this message translates to:
  /// **'Vrták patří na odemčené ložisko.'**
  String get buildNeedsDeposit;

  /// No description provided for @buildUnique.
  ///
  /// In cs, this message translates to:
  /// **'Sklad je jen jeden.'**
  String get buildUnique;

  /// No description provided for @awayTitle.
  ///
  /// In cs, this message translates to:
  /// **'Zatímco jsi byl pryč, fabrika vyrobila:'**
  String get awayTitle;

  /// No description provided for @fx_warm.
  ///
  /// In cs, this message translates to:
  /// **'Zahřeje se'**
  String get fx_warm;

  /// No description provided for @linePaperDry.
  ///
  /// In cs, this message translates to:
  /// **'Papírek potřebuje kapalinu. Namoč ho do roztoku.'**
  String get linePaperDry;

  /// No description provided for @lineBlueprint.
  ///
  /// In cs, this message translates to:
  /// **'Objev! Fabrika dostala nový plánek.'**
  String get lineBlueprint;

  /// No description provided for @bigShow.
  ///
  /// In cs, this message translates to:
  /// **'Velká show'**
  String get bigShow;

  /// No description provided for @bigShowLocked.
  ///
  /// In cs, this message translates to:
  /// **'Velkou show odemkneš správnou předpovědí.'**
  String get bigShowLocked;

  /// No description provided for @portfolio.
  ///
  /// In cs, this message translates to:
  /// **'Portfolio'**
  String get portfolio;

  /// No description provided for @portfolioEmpty.
  ///
  /// In cs, this message translates to:
  /// **'Zatím nic. Odvez první balíčky do Skladu.'**
  String get portfolioEmpty;

  /// No description provided for @portfolioMade.
  ///
  /// In cs, this message translates to:
  /// **'vyrobeno {n}'**
  String portfolioMade(int n);

  /// No description provided for @medalBronze.
  ///
  /// In cs, this message translates to:
  /// **'bronz'**
  String get medalBronze;

  /// No description provided for @medalSilver.
  ///
  /// In cs, this message translates to:
  /// **'stříbro'**
  String get medalSilver;

  /// No description provided for @medalGold.
  ///
  /// In cs, this message translates to:
  /// **'zlato'**
  String get medalGold;

  /// No description provided for @medalClean.
  ///
  /// In cs, this message translates to:
  /// **'čistá linka'**
  String get medalClean;

  /// No description provided for @medalNoWaste.
  ///
  /// In cs, this message translates to:
  /// **'bez plýtvání'**
  String get medalNoWaste;

  /// No description provided for @catalyst.
  ///
  /// In cs, this message translates to:
  /// **'Katalyzátor'**
  String get catalyst;

  /// No description provided for @catalystMissing.
  ///
  /// In cs, this message translates to:
  /// **'Tenhle katalyzátor ještě nemáš. Získáš ho za zakázku.'**
  String get catalystMissing;

  /// No description provided for @recipeLocked.
  ///
  /// In cs, this message translates to:
  /// **'Nejdřív tuhle reakci objev v LABu.'**
  String get recipeLocked;

  /// No description provided for @ecoBonus.
  ///
  /// In cs, this message translates to:
  /// **'+{n} mincí za čistou výrobu'**
  String ecoBonus(int n);

  /// No description provided for @newBlueprint.
  ///
  /// In cs, this message translates to:
  /// **'Nový plánek z LABu'**
  String get newBlueprint;

  /// No description provided for @newBottle.
  ///
  /// In cs, this message translates to:
  /// **'Nová láhev v LABu: {name}'**
  String newBottle(String name);

  /// No description provided for @makeBig.
  ///
  /// In cs, this message translates to:
  /// **'Vyrob ve velkém'**
  String get makeBig;

  /// No description provided for @typeMachine.
  ///
  /// In cs, this message translates to:
  /// **'Stroje'**
  String get typeMachine;

  /// No description provided for @thermometerC.
  ///
  /// In cs, this message translates to:
  /// **'{t} °C'**
  String thermometerC(int t);

  /// No description provided for @catalogNeedsFactory.
  ///
  /// In cs, this message translates to:
  /// **'Láhev pro tenhle pokus vyrobí Fabrika.'**
  String get catalogNeedsFactory;

  /// No description provided for @fx_smoke.
  ///
  /// In cs, this message translates to:
  /// **'Dým'**
  String get fx_smoke;

  /// No description provided for @lineBuretteEmpty.
  ///
  /// In cs, this message translates to:
  /// **'Byretu nejdřív naplň: ťukni na láhev.'**
  String get lineBuretteEmpty;

  /// No description provided for @unknownTitle.
  ///
  /// In cs, this message translates to:
  /// **'Neznámý vzorek'**
  String get unknownTitle;

  /// No description provided for @unknownHint.
  ///
  /// In cs, this message translates to:
  /// **'Co je v neoznačené láhvi? Udělej zkoušky a vyber.'**
  String get unknownHint;

  /// No description provided for @unknownRight.
  ///
  /// In cs, this message translates to:
  /// **'Správně, vzorek je vyřešený!'**
  String get unknownRight;

  /// No description provided for @unknownWrong.
  ///
  /// In cs, this message translates to:
  /// **'To není ono. Zkus ještě jinou zkoušku.'**
  String get unknownWrong;

  /// No description provided for @unknownSolvedToday.
  ///
  /// In cs, this message translates to:
  /// **'Dnešní vzorek máš vyřešený. Zítra přijde nový.'**
  String get unknownSolvedToday;

  /// No description provided for @testPaper.
  ///
  /// In cs, this message translates to:
  /// **'Papírek'**
  String get testPaper;

  /// No description provided for @testFlame.
  ///
  /// In cs, this message translates to:
  /// **'Plamen'**
  String get testFlame;

  /// No description provided for @testDrop.
  ///
  /// In cs, this message translates to:
  /// **'Kápni: {name}'**
  String testDrop(String name);

  /// No description provided for @buildNeedsSoil.
  ///
  /// In cs, this message translates to:
  /// **'Farma patří na pole.'**
  String get buildNeedsSoil;

  /// No description provided for @endlessMissed.
  ///
  /// In cs, this message translates to:
  /// **'Zakázka vypršela. Tady je nová.'**
  String get endlessMissed;

  /// No description provided for @mapOpened.
  ///
  /// In cs, this message translates to:
  /// **'Otevřela se nová mapa: {name}'**
  String mapOpened(String name);

  /// No description provided for @mapsTitle.
  ///
  /// In cs, this message translates to:
  /// **'Mapy'**
  String get mapsTitle;

  /// No description provided for @newFactory.
  ///
  /// In cs, this message translates to:
  /// **'Nová fabrika'**
  String get newFactory;

  /// No description provided for @newFactoryInfo.
  ///
  /// In cs, this message translates to:
  /// **'Začneš tuhle mapu znovu od první zakázky. Lexikon, LAB, police i Portfolio zůstanou. Každá zakázka pak vynese o {n} % víc mincí.'**
  String newFactoryInfo(int n);

  /// No description provided for @newFactoryGo.
  ///
  /// In cs, this message translates to:
  /// **'Začít znovu'**
  String get newFactoryGo;

  /// No description provided for @cancel.
  ///
  /// In cs, this message translates to:
  /// **'Zrušit'**
  String get cancel;

  /// No description provided for @contractGreen.
  ///
  /// In cs, this message translates to:
  /// **'Do komína smíš pustit jen {n} škodlivých balíčků'**
  String contractGreen(int n);

  /// No description provided for @contractSpeed.
  ///
  /// In cs, this message translates to:
  /// **'Zbývá {n} s'**
  String contractSpeed(int n);

  /// No description provided for @sectionMolecule.
  ///
  /// In cs, this message translates to:
  /// **'Molekula'**
  String get sectionMolecule;

  /// No description provided for @moleculeTap.
  ///
  /// In cs, this message translates to:
  /// **'Ťukni na kuličku a uvidíš, který je to prvek.'**
  String get moleculeTap;

  /// No description provided for @fullGame.
  ///
  /// In cs, this message translates to:
  /// **'Celá hra'**
  String get fullGame;

  /// No description provided for @fullGameStory.
  ///
  /// In cs, this message translates to:
  /// **'Další kapitoly Fabriky jsou v sadě Fabrika a Mars.'**
  String get fullGameStory;

  /// No description provided for @fullGameParents.
  ///
  /// In cs, this message translates to:
  /// **'Pro rodiče'**
  String get fullGameParents;

  /// No description provided for @fullGameChapters.
  ///
  /// In cs, this message translates to:
  /// **'Fabrika: kapitoly 4–{last}, dalších {n} zakázek'**
  String fullGameChapters(int last, int n);

  /// No description provided for @fullGameMars.
  ///
  /// In cs, this message translates to:
  /// **'Druhý svět Mars, nekonečné zakázky a Nová fabrika'**
  String get fullGameMars;

  /// No description provided for @fullGameBuy.
  ///
  /// In cs, this message translates to:
  /// **'Koupit za {price}'**
  String fullGameBuy(String price);

  /// No description provided for @fullGameRestore.
  ///
  /// In cs, this message translates to:
  /// **'Obnovit nákup'**
  String get fullGameRestore;

  /// No description provided for @fullGameOwned.
  ///
  /// In cs, this message translates to:
  /// **'Celá hra je odemčená. Děkujeme!'**
  String get fullGameOwned;

  /// No description provided for @fullGameUnavailable.
  ///
  /// In cs, this message translates to:
  /// **'Obchod teď není dostupný. Zkuste to později s připojením k internetu.'**
  String get fullGameUnavailable;

  /// No description provided for @fullGameFailed.
  ///
  /// In cs, this message translates to:
  /// **'Nákup se nedokončil.'**
  String get fullGameFailed;

  /// No description provided for @fullGameWaiting.
  ///
  /// In cs, this message translates to:
  /// **'Čeká se na obchod…'**
  String get fullGameWaiting;

  /// No description provided for @shop.
  ///
  /// In cs, this message translates to:
  /// **'Sady a celá hra'**
  String get shop;

  /// No description provided for @shopIntro.
  ///
  /// In cs, this message translates to:
  /// **'Zdarma je Kuchyně (pokusy, které zvládneš i doma), kapitoly 1–3 Fabriky a jejich karty v Lexikonu. Další sady se kupují jednotlivě, nebo všechno najednou jako celá hra. Za každou koupenou sadu je celá hra levnější. Bez předplatného, bez reklam, appka nic neodesílá.'**
  String get shopIntro;

  /// No description provided for @packOnly.
  ///
  /// In cs, this message translates to:
  /// **'V sadě {pack}'**
  String packOnly(String pack);

  /// No description provided for @packMetals.
  ///
  /// In cs, this message translates to:
  /// **'Kovy a oheň'**
  String get packMetals;

  /// No description provided for @packColors.
  ///
  /// In cs, this message translates to:
  /// **'Barvy a sraženiny'**
  String get packColors;

  /// No description provided for @packLab.
  ///
  /// In cs, this message translates to:
  /// **'Laboratoř'**
  String get packLab;

  /// No description provided for @packFactory.
  ///
  /// In cs, this message translates to:
  /// **'Fabrika a Mars'**
  String get packFactory;

  /// No description provided for @packStyles.
  ///
  /// In cs, this message translates to:
  /// **'Styly obrázků'**
  String get packStyles;

  /// No description provided for @packExperiments.
  ///
  /// In cs, this message translates to:
  /// **'{n, plural, =1{1 pokus} few{{n} pokusy} other{{n} pokusů}}'**
  String packExperiments(int n);

  /// No description provided for @packOwned.
  ///
  /// In cs, this message translates to:
  /// **'Máš'**
  String get packOwned;

  /// No description provided for @fullGameAll.
  ///
  /// In cs, this message translates to:
  /// **'Všechny sady, i ty, které přibudou'**
  String get fullGameAll;

  /// No description provided for @corrections.
  ///
  /// In cs, this message translates to:
  /// **'Opravy'**
  String get corrections;

  /// No description provided for @correctionsIntro.
  ///
  /// In cs, this message translates to:
  /// **'Co se v obsahu hry opravilo nebo přibylo. Chybu nahlásíte tlačítkem „Našel jsi chybu?“ na kartě.'**
  String get correctionsIntro;

  /// No description provided for @contentVersion.
  ///
  /// In cs, this message translates to:
  /// **'Verze obsahu {n}'**
  String contentVersion(int n);

  /// No description provided for @rateApp.
  ///
  /// In cs, this message translates to:
  /// **'Ohodnotit appku'**
  String get rateApp;

  /// No description provided for @styleTitle.
  ///
  /// In cs, this message translates to:
  /// **'Styl obrázků'**
  String get styleTitle;

  /// No description provided for @styleFlat.
  ///
  /// In cs, this message translates to:
  /// **'Plochý'**
  String get styleFlat;

  /// No description provided for @styleClay.
  ///
  /// In cs, this message translates to:
  /// **'Modelína'**
  String get styleClay;

  /// No description provided for @styleStorybook.
  ///
  /// In cs, this message translates to:
  /// **'Pohádka'**
  String get styleStorybook;

  /// No description provided for @styleCartoon.
  ///
  /// In cs, this message translates to:
  /// **'Kreslený'**
  String get styleCartoon;

  /// No description provided for @stylesLocked.
  ///
  /// In cs, this message translates to:
  /// **'Další tři styly jsou v sadě Styly obrázků (pro rodiče).'**
  String get stylesLocked;

  /// No description provided for @packStylesWhat.
  ///
  /// In cs, this message translates to:
  /// **'Modelína, pohádková kniha a kreslený seriál: Bublík, zadavatelé i stroje.'**
  String get packStylesWhat;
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
