# HANDOFF

## Stav: M2 — Lexikon Kouzel, Deník, ohřev (2026-11-28)

Větev `m2-lexikon`, PR do `main`. M1 je na `main` (PR #1, GitHub Pages běží).
Plánový STOP „odborná kontrola“ po M2 přírůstek 01 ruší; po M2 je LAB + Lexikon vydatelný.

Hotové:
- **Lexikon** (`app/lib/lexikon/`): mřížka po typech (Kouzla, Látky, Pomůcky, Postupy +
  Varování, Prvky) s procenty sbírky, siluety s nápovědou, karta Kouzla podle §7.2 (rovnice,
  Co uvidíš, Proč ve třech hloubkách, zjednodušení, Kde to potkáš, bezpečnost, Budeš potřebovat,
  Souvisí, Vyzkoušej), karty látek a pomůcek, periodická tabulka (napůl = ve sloučenině,
  naplno = čistý) a karta prvku.
- **Úrovně zápisu 0–3** (`lexikon/notation.dart`, `equation_view.dart`): obrázky, slova, vzorce
  s poměry jako počty teček, rovnice s molárními hmotnostmi. Nastavení → úroveň; mění rovnice
  ve výsledku pokusu, v Lexikonu i Deníku.
- **Deník** (`app/lib/journal/`): stránka po každém pokusu a po každém objevu u volného stolu
  (datum, lahve, co bylo vidět, rovnice, tip a jestli vyšel, hvězdy) a kresba prstem.
- **Pomůcky M2**: trojnožka se síťkou (staví se nad kahan, nese misku), odpařovací miska,
  kelímek, kleště (drží kousek pevné látky přímo v plameni), balónek (jen baňka a zkumavka,
  nafukuje se plynem), přesýpací hodiny (čas ×10). Šuplík se posouvá.
- **Pokusy 9–12**: Balónek z droždí, Krystaly soli, Modrá–bílá–modrá (vyhraje zpětná reakce),
  Oslnivý hořčík. Nové kroky `pour`, `heat`, `dry`, `flame`, `balloon`, `hourglass`; úspěchy
  `dried`, `balloon`, `reaction` s `reverse`.
- **Obsah** (`content_version` 5): texty cs + en pro 93 karet dosažitelných v LABu (25 Kouzel,
  Varování, Krystalizace, 50 látek, 16 pomůcek), 7 domácích návodů v `home.json`
  (Krystaly soli bez ohřevu), `elements.json` se jmény 118 prvků.
- **Přírůstek 01**: „Našel jsi chybu?“ na kartě za rodičovskou bránou (násobení) otevře
  poštu s id, `content_version`, verzí appky, jazykem a úrovní; `feedbackEmail` =
  `business@olin.now` v `app/lib/config.dart`. Zkus doma jen s `home_reviewed: true` (zatím
  nikde, takže tlačítko se neukazuje).
- **Validátor**: bod 7 (texty cs + en u všeho, co jde v LABu odemknout; `LabReach`), bod 8
  podle přírůstku (home_ok potřebuje domácí návod, `home_reviewed` jen informačně, počty
  vypíše), nové kroky a úspěchy, 118 prvků.
- **Testy**: všech 12 pokusů dohraných ťukáním, Vyzkoušej z každé karty Kouzla, odemčení +
  zápis do Deníku, úrovně zápisu, hodiny, balónek, kleště, uložení Deníku s kresbou, body 7–8
  validátoru. Screenshoty nových obrazovek: `flutter test test/screens_test.dart
  --update-goldens --dart-define=SHOTS=true`.

Akceptace M2:
- Vyzkoušej z každé karty Kouzla připraví stůl: pokus, nebo volný stůl se zvýrazněnými lahvemi
  (u řetězců i lahve na meziprodukt) — `test/lexikon_test.dart`.
- Dokončený pokus odemkne kartu a zapíše se do Deníku — tamtéž.
- Přepnutí úrovně zápisu mění rovnice v LABu (výsledek), Lexikonu i Deníku.
- Validátor body 7–8 zelené (bod 8 ve znění přírůstku 01).
- **Neověřeno na zařízení** (stejně jako M1): YOTTA je na Xcode pomalá.

## Co je na Ol1novi

1. Merge PR M2.
2. Dogfooding M1 + M2 s dětmi (60 fps, ovládání trojnožky, kleští a balónku dotykem).
3. Kontrola obsahu (neblokuje): nejdřív 7 domácích návodů (`home.json`); po přečtení
   učitelem nastavit `home_reviewed: true` u pokusu a tlačítko Zkus doma se ukáže.
4. `feedbackEmail`: ponechat `business@olin.now`, nebo dát jinou adresu.
5. Vydání LAB + Lexikon (rozhodnutí §17 č. 8) přes skill `release-flutter`, až po dogfoodingu.

## Kde pokračovat: M3 — Fabrika: první mapa (K1–K2), plán §14

## Otevřené body (pro Ol1na)

- Odborná kontrola (neblokuje): `reviewed` všude `false`. Pochybnosti, na které narazili
  autoři textů: `ca_oh_2` má `soluble: yes` (ve skutečnosti jen málo), `caso4_2h2o` `no`
  (velmi málo), `c` má dětské jméno „uhlí“ a GHS07, `h2co3` má GHS07, mýdlo `ph_step` 11
  (spíš 9–10), `cuso4_5h2o` GHS05 (CLP harmonizace jen GHS07 + GHS09), fenolftalein v silné
  zásadě časem odbarví, jodová tinktura v lahvi bez KI. Data se bez kontroly neměnila.
- Licence přebíraných dat z PubChem/ECHA ověřit před vydáním (plán §8.2).
- iOS české jméno appky: chybí `cs.lproj/InfoPlist.strings` v Xcode projektu.
- Hlas maskota (§12) zatím není; hlášky jsou text. Předgenerovat přes TTS na SPARKu.
- Kuchyňské lahve (`home_ok`) neukazují GHS symboly čisté látky; ověřit při kontrole.
- Karty Osobností a Pojmů (§7.1) zatím nejsou; plán je váže na kapitoly (M3+).
- Obrazovka Opravy (changelog v appce) až v M7 podle přírůstku 01.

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
26. **Kvašení při pokojové teplotě** (`rx.kvaseni` `temp: room`, dřív `warm`): těsto kyne i bez
    ohřevu a pokus 9 má podle §8.4 jen baňku, balónek a hodiny. Pomalost řeší hodiny.
27. **Hodiny** zrychlí celý stůl ×10 (deset kroků enginu za snímek), ne jen pomalé reakce.
28. **Trojnožka** se vždy postaví nad kahan (případně ho přinese); miska se zahřeje jen na ní,
    kádinka a baňka dál i přímo nad kahanem jako v M1. Malý porcelán chladne rychleji
    (`Tuning.smallCoolingTauS = 8`), aby šlo „nech vychladnout a kápni vodu“ v pokusu 11.
29. **Kleště** jsou nádoba bez objemu, jen na 1 dávku pevné látky; nad hořícím kahanem je
    obsah „v plameni“ (`inFlame`).
30. **Pokus 11** má krok `dry` (vyvařit do sucha) místo `heat`: jinak by se skalice zpátky
    hydratovala vlastní vodou bez kapátka. Maskot po přidání vody do horké misky řekne
    „nech vychladnout“.
31. **Balónek** jde nasadit už před předpovědí (krok před ní); po předpovědi zbývají hodiny.
32. **Odemykání karet:** Kouzlo objevem reakce (i u volného stolu) nebo pokusem; Látka, když
    byla v nádobě; Pomůcky M1–M2 hned (jsou v šuplíku); Postup krystalizace vyvařením roztoku
    do sucha (`lab_event: dried`); Varování alarmem (karta z reakce, ne natvrdo).
33. **Lexikon ukazuje jen karty dosažitelné v LABu** (`LabReach`); karty Fabriky přibudou
    s M3, aby nebyly siluety bez nápovědy.
34. **Kyslík ze vzduchu** se do „potkaných látek“ nepočítá (není v nádobě), kyslík se tedy
    rozsvítí napůl přes oxid.
35. **Rodičovská brána** = násobení dvojciferného čísla jednociferným s číselnou odpovědí.
36. **Zjednodušení** přiznané navíc u hoření železa (směs oxidů) a hořčíku (i nitrid).
