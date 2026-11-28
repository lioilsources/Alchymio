# HANDOFF

## Stav: M1 — LAB: první stůl (2026-11-28) → STOP na kurátorství vzhledu

Větev `m1-lab`, PR do `main`. M0 je na `main` (`d2a9b65`).

Hotové:
- **Appka** `app/` (Flutter + Flame, Riverpod), člen pub workspace. Bundle `com.ol1n.chemomat`,
  jen na šířku, jméno Alchymio / ChemoMat (Android `values-cs`). Distribution pipeline
  (`ci.yml` + job „Chemistry core & content“ jako odchylka, `release-ios.yml`,
  `release-android.yml`), podpis Androidu z `key.properties`. Ruční kroky: `docs/release.md`.
- **Ikona** z FLUX na SPARKu (`tools/bin/gen_icon.dart`, pilot + 4 varianty, vybraná 4301).
- **Stránky** `docs/index.html`, `privacy.html`, `support.html` (cs + en), `docs/icon.png`.
- **LAB logika** (`app/lib/lab/`, čistý Dart): `LabController` (stůl, nádoby, kahan, špejle,
  kapátko, tyčinka, brýle, umyvadlo, přelévání, digestoř, alarm, „nic se nestalo“ + vysvětlení),
  `ExperimentTracker` (samočinné odškrtávání, předpověď, hvězdy), `LabSupply` + `UnlimitedSupply`,
  `ProgressStore` (JSON `schema: 1`, zápis přes dočasný soubor, záloha).
- **Scéna** (`app/lib/lab/scene/`): procedurální sklo (kádinka, baňka, zkumavka), kapalina s hladinou
  a přechodem barvy, usazeniny, pěna s přetečením, bubliny, obláčky plynu v jeho barvě, pára, chvění,
  námraza, plameny, jiskry, štěknutí (záblesk + otřes), dým, vůně, černý had, alarm. Jeden systém
  částic se stropem 1500.
- **UI**: police (kuchyňská / školní, lahve ze šablony + GHS symboly), šuplík (přetahování na stůl),
  maskot Bublík s hláškami, panel kroků z ikon, předpověď se třemi obrázky, katalog, výsledek.
- **Zvuky** generované procedurálně (`tools/bin/gen_sounds.dart`, 9 WAV).
- **Obsah**: `equipment.json`, `experiments.json` (pokusy 1–8), validace pokusů v §11 bod 3.
  Modrá skalice se ve vodě rozpouští (`hydrate_of`), zpětná hydratace jen při nedostatku vody.
- **Testy**: 19 + 88 jádro a obsah, 18 appka. Všech 8 pokusů dohraných jen ťukáním přes
  `LabController`, všechny dvojice lahví z police bez pádu, vykreslení obrazovky.

Akceptace M1:
- 8 pokusů jde dokončit jen dotykem (`app/test/lab_controller_test.dart`), úroveň zápisu 0 =
  bez čtení: kroky, předpověď i katalog jsou obrázky.
- Žádná kombinace lahví appku neshodí a každá dá reakci, barvu nebo hlášku (tamtéž).
- **Neověřeno: 60 fps** a běh na zařízení. Xcode leží na YOTTA a disk byl tak pomalý, že
  `xcodebuild -showBuildSettings` vypršel; simulátor se nespustil. Ověřit při dogfoodingu.
- Síť: appka nemá síťovou knihovnu; release manifest Androidu nemá `INTERNET`.

## STOP — co je na Ol1novi

1. **Kurátorství vzhledu** stolu, skla a maskota: screenshoty dělá
   `flutter test test/lab_screen_test.dart --update-goldens --dart-define=SHOTS=true` (v `app/`).
2. **Ikona**: varianty v `run/icon/` (lokálně, gitignore); použita 4301, změna = jiný soubor
   do `app/assets/icon/icon.png` + `dart run flutter_launcher_icons` (pak vrátit v pbxproj
   `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES`).
3. Merge PR; pak zapnout GitHub Pages ze `main /docs` (`gh api -X POST repos/lioilsources/Alchymio/pages -f 'source[branch]=main' -f 'source[path]=/docs'`).
4. Stránka na olin.now: viz PR v repu ol1n.now (pokud vznikl), merge a deploy jen na pokyn.
5. Dogfooding s dětmi.

## Kde pokračovat: M2 — Lexikon Kouzel, Deník, ohřev (plán §14 + přírůstek 01 §3)

1. Model karet, obrazovka Lexikonu, karty Kouzlo / Látka / Pomůcka, interní odkazy.
2. Úrovně zápisu 0–3, periodická tabulka, Deník.
3. Trojnožka, miska, kleště, balónek, hodiny; pokusy 9–12; texty karet cs + en.
4. Přírůstek 01: „Našel jsi chybu?“ za rodičovskou bránou, `home_reviewed` řídí Zkus doma,
   domácí návody jako samostatné texty (pokus 10 bez kahanu).

## Otevřené body (pro Ol1na)

- Odborná kontrola (neblokuje): GHS NaCl je nastavené ručně (`hazards_note`), štítky reakcí
  jsou výchozí z plánu, stav `reviewed` všude `false`.
- Licence přebíraných dat z PubChem/ECHA ověřit před vydáním (plán §8.2).
- `feedbackEmail` doplní Ol1n (přírůstek 01 §2.4, M2).
- iOS české jméno appky: chybí `cs.lproj/InfoPlist.strings` v Xcode projektu.
- Hlas maskota (§12) zatím není; hlášky jsou text. Předgenerovat přes TTS na SPARKu.
- Kuchyňské lahve (`home_ok`) neukazují GHS symboly čisté látky (ocet ≠ ledová kyselina octová);
  školní ano. Ověřit při odborné kontrole.

## Rozhodnuto bez plánu

1. **Lahve:** dávka = 1 díl účinné látky + 1 díl vody (příklad v §10 má 1 : 4). Díl kapaliny
   = 5 ml, takže dávka má 10 ml (§6.3). Silná kyselina z lahve má pH 1, po zředění 3 a 5.
2. **Rychlost:** jedna jednotka rozsahu trvá 2 / 6 / 20 s (`fast` / `medium` / `slow`); víc látky
   reaguje déle. `instant` proběhne v jednom kroku.
3. **Teplota `furnace`** pro „žár“ z §8.3 (pálení vápna, vysoká pec, sklo…). Kahan v LABu ji
   nedosáhne; suchá nádoba na kahanu má strop 400 °C.
4. **Medium `dry`** se kontroluje jen při startu reakce (černý had tvoří vodu, ale běží dál).
   Koncentrovaná H2SO4 je u černého hada katalyzátor (v rovnici není).
5. **Kyslík ze vzduchu:** otevřená nádoba + plamen nebo zapálení → O2 bez omezení; bilance
   v `Vessel.exchange` (záporně = přišlo dovnitř).
6. **Únik plynu:** z otevřené nádoby odchází každý plyn kromě rozpustného (`yes`) ve vodě.
   CO2, SO2 a Cl2 mají `reacts`, NH3 a HCl `yes`.
7. **Vratné reakce:** blok `reverse` (podmínky, rychlost, teplo); zpětný směr běží, jen když
   dopředný nemá splněné podmínky. Esterifikace je `reversible` bez bloku (engine jen dopředu).
8. **CO2 + voda:** dopředu jen s tlakem (Absorbér), zpět samovolně a pomalu → sodovka
   (`h2co3` + voda) v LABu pomalu šumí. Karta přiznává, že CO2 je hlavně jen rozpuštěný.
9. **`alt_conditions`:** H2 + O2 běží i na platině (palivový článek, K10).
10. **Podmínka `fine`:** hoří jen ocelová vata, ne hřebík → dvě lahve železa.
11. **Látky navíc proti §8.2** (potřebují je reakce, procesy nebo police): kyselina citronová,
    ethen, jod, fenolftalein, platina, nikl, a tři látky aspirinu. Materiály: vzduch, mořská voda,
    výluh zelí, lakmus, univerzální indikátor, octové bakterie, frakce ropy, polyethylen, sada skla.
12. **Podmínky navíc** podle skutečnosti: kvašení `aq`, Ostwald `hot`.
13. **GHS:** přednost má harmonizovaná klasifikace EU (CLP), jinak skupina ECHA C&L s větou
    H ve ≥ 50 % hlášení; látka, kterou většina hlášení neklasifikuje, nemá symbol. NaCl ručně.
14. **Krakování** běží v Katalytickém reaktoru (plán stroj neuvádí).
15. **Ruční fx navíc:** `skitter` (sodík po hladině), `grow` (černý had), `thicken` (mýdlo).
16. **Tuk** = tristearan glycerolu C57H110O6, při 20 °C pevný; karta zjednodušení přiznává.
17. **Karty v M0** mají jména a přiznaná zjednodušení; texty hloubek až v M2. **Stroje** zatím bez
    portů, ceny a energie (M3); `caps` a recepty stačí pro bod 5 validátoru.
18. **Validátor navíc:** id ze vzorce, ionty (náboj a složení), katalyzátor nesmí být reaktant,
    alarm potřebuje kartu Varování, zakázané názvy se hledají celými slovy.
19. **Teplo reakce** je herní °C na jednotku rozsahu; znaménko odpovídá skutečné entalpii.
20. **Lžička je implicitní:** ťuk na lahev s pevnou látkou a pak na nádobu přidá dávku; kapátko
    (nástroj) dává 0,1 dávky. Nalévání z nádoby do nádoby = přetažení jedné na druhou.
21. **Špejle:** zapálí se ťuknutím na hořící kahan; u nádoby, ze které nedávno unikl kyslík,
    vzplane, u oxidu uhličitého zhasne, vodík štěkne reakcí `rx.h2_o2` z dat.
22. **Pokusy s „colors“** (duha) dostanou na stůl tolik zkumavek, kolik chce `success.count`.
23. **Výsledek** se ukáže 2,5 s po úspěchu, ať efekt dohraje.
24. **Rozpouštění hydrátů:** jedno kritérium (všechna voda ≥ (krystalová voda + 2) × sůl) řídí
    rozpuštění i zpětnou hydrataci (`hydrate_of`, `scarce_water`).
25. **flutter/material** místo `material_ui`: `cute_kid_fonts` ještě nemigroval, deprecace je
    v `app/analysis_options.yaml` vypnutá s komentářem.
