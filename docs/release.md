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
   - Věková kategorie a dětská kategorie: rozhodnout před M7 podle aktuálních pravidel (plán §13).
   - App Privacy: „Data Not Collected“ (appka nic neodesílá).

## Google Play

1. Firemní účet, nová appka `com.ol1n.chemomat`, rovnou produkce.
2. Upload keystore do `Distribution/Android/Alchymio/upload-keystore.jks`.
3. Zásady ochrany soukromí: odkaz výše. Data safety: nic se nesbírá ani nesdílí.
4. Cílová skupina zahrnuje děti → program Families; ověřit požadavky před M7.

## Firebase App Distribution

Appka `com.ol1n.chemomat` pro iOS i Android v projektu Distribution.

## GitHub secrets

```
<Dev>/Distribution/scripts/setup-gh-secrets.sh --repo lioilsources/Alchymio --app Alchymio
```

## Lokalizované jméno appky

- Android: `res/values/strings.xml` (Alchymio) a `res/values-cs/strings.xml` (ChemoMat).
- iOS: `CFBundleDisplayName` je zatím jen Alchymio. České jméno potřebuje
  `cs.lproj/InfoPlist.strings` přidaný do Xcode projektu (otevřený bod).
