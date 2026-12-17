# Vydání: ruční kroky v účtech

Pipeline je z Distribution (`.github/workflows/release-ios.yml`, `release-android.yml`).
Spouští ji tag `v*`; postup vydání popisuje skill `release-flutter`. Tyhle kroky skript neudělá:

## Apple

1. Developer portal: App ID `com.ol1n.chemomat` (bez App Group, bez extension).
2. Distribution provisioning profile pro `com.ol1n.chemomat`; ulož ho do
   `Distribution/Apple/Alchymio/` (jediný `*.mobileprovision` ve složce).
3. App Store Connect: nová appka, bundle `com.ol1n.chemomat`, SKU `chemomat`.
   - Název: cs „ChemoMat“, en „Alchymio: Chemistry Factory & Lab“ (přírůstek 01 §2.5;
     jméno ověřit v App Store a v rejstříku ochranných známek).
   - Privacy Policy URL: `https://lioilsources.github.io/Alchymio/privacy.html`
   - Support URL: `https://lioilsources.github.io/Alchymio/support.html`
   - Marketing URL: `https://olin.now/chemomat`
   - Věk a dětská kategorie podle `docs/kids-category.md`: dotazník → 4+, doporučeno
     Made for Kids, pásmo 9–11 (**nevratné**, rozhoduje Ol1n).
   - Kategorie Education, vedlejší Games.
   - App Privacy: „Data Not Collected“ (appka nic neodesílá; nákup vyřizuje Apple).
4. Nákupy v appce (Non-Consumable, ostatní měny automaticky, seznam v `app/lib/store/free_tier.dart`):
   - sady za USD 0,99: `com.ol1n.chemomat.pack.metals` (Kovy a oheň), `.colors` (Barvy a sraženiny),
     `.lab` (Laboratoř), `.factory` (Fabrika a Mars); `.styles` (Styly obrázků) až s grafikou v appce;
   - celá hra `com.ol1n.chemomat.pack.full` USD 4,99 a slevové stupně `.full_s1`–`.full_s4`
     za 3,99 / 2,99 / 1,99 / 0,99 (bez promoted purchase);
   - screenshot stránky Sady a celá hra pro review. Přidat je k první verzi, která jde do review.
5. Sandbox tester (Users and Access → Sandbox) pro zkoušku nákupu v TestFlightu.

## Google Play

1. Firemní účet, nová appka `com.ol1n.chemomat`, rovnou produkce.
2. Upload keystore do `Distribution/Android/Alchymio/upload-keystore.jks`.
3. Zásady ochrany soukromí: odkaz výše. Data safety: nic se nesbírá ani nesdílí;
   zaškrtnout „Committed to follow the Play Families Policy“.
4. App content: Ads → bez reklam; Target audience 9–12 (podle `docs/kids-category.md`);
   IARC dotazník pravdivě (chemie bez násilí).
5. Monetize → In-app products: stejné produkty a ceny jako v bodě 4 výše, aktivní. Produkty jdou
   založit až po nahrání prvního buildu s billingem (build jde na produkční track jako koncept).
6. License testing: přidat testovací účet, ať nákup nic nestojí.

## Firebase App Distribution

Appka `com.ol1n.chemomat` pro iOS i Android v projektu Distribution.

## GitHub secrets

```
<Dev>/Distribution/scripts/setup-gh-secrets.sh --repo lioilsources/Alchymio --app Alchymio
```

## Lokalizované jméno appky

- Android: `res/values/strings.xml` (Alchymio) a `res/values-cs/strings.xml` (ChemoMat).
- iOS: `en.lproj/InfoPlist.strings` (Alchymio) a `cs.lproj/InfoPlist.strings` (ChemoMat),
  `CFBundleLocalizations` en + cs.

## Texty do obchodů a screenshoty

`docs/store-listing.md`; screenshoty dělá `app/test/store_shots_test.dart` (viz tamtéž).
