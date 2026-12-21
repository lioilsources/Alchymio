# HANDOFF

## Stav: M7 — Vydání (2026-12-02)

**Sady a celá hra** (Ol1n 2026-12-17, rozhodnutí 91): Kuchyně, K1–K3 a plochý styl zdarma,
sady po USD 0,99, celá hra USD 4,99 se slevou za koupené sady. Made for Kids na iOS ne.
v0.1.3 je v TestFlightu a ve Firebase; do review zatím ne.

Větev `m7-vydani`, PR do `main`. M6 je na `main` (PR #6); tag v0.1.0 existuje, release běhy
čekají na secrets (viz `docs/release.md`).

Hotové:
- **Sady a celá hra (nákupy):** Non-Consumable produkty přes `in_app_purchase` (`app/lib/store/`,
  seznam v `FreeTier` a `Pack`, kroky v účtech `docs/release.md`). Zdarma jsou kapitoly 1–3
  Fabriky a Kuchyně (10 pokusů ★), Lexikon jde s nimi. Fabrika po K3 ukáže jednu tichou
  kartu „Další kapitoly jsou v celé hře“; pokusy ★★★ mají v katalogu zámek; Vyzkoušej
  z karty placený pokus nespustí (volný stůl). Koupeno = `progress.fullGame`, Obnovit nákup.
- **Rodičovská brána** před stránkou Celá hra (nákup i obnovení) a před e-mailem; nově
  dvouciferné × jednociferné a po chybě nová otázka (`docs/kids-category.md`).
- **Síť (U7):** obchod se ptá až po otevření stránky Celá hra; při startu se jen poslouchá
  fronta nákupů. Offline: „Obchod teď není dostupný“, hra jde dál.
- **Nastavení → Opravy:** tabulka z `CONTENT_CHANGELOG.md` (asset `chem_content`), verze obsahu.
- **Obchody:** rešerše pravidel dětských kategorií `docs/kids-category.md`, texty
  `docs/store-listing.md`, kroky v účtech (IAP, Families, Data safety) v `docs/release.md`,
  screenshoty `app/test/store_shots_test.dart` (4 velikosti × cs/en × 5 scén).
- **iOS:** `PrivacyInfo.xcprivacy` (bez trackingu), české jméno (`cs.lproj/InfoPlist.strings`).
  **Android:** AD_ID výslovně odebrané. **Privacy:** nákup a nahlášení chyby.

Akceptace M7:
- Vydávací build projde validátorem (CI; `reviewed` je jen informační, přírůstek 01 §2.3).
- Čistá instalace odehraje K1–K3 bez nákupu a bez sítě: `campaign_test.dart` hraje K1–K3
  s `chapterLimit = 3` a končí kartou celé hry; `app/test/store_test.dart` ověří, že obchod
  se do otevření stránky na nic neptá a offline nic neodemkne. Na zařízení v letadlovém
  režimu zatím neověřeno.

## Co je na Ol1novi

1. **Ol1n Pass** (§13): Ol1n ho dotáhne později; zatím sady a celá hra (rozhodnutí 91).
2. **Obchody:** listing, věkové hodnocení, App Privacy / Data safety a Play cílovka podle
   `docs/release.md`; do review až na pokyn.
3. Ověřit na zařízení v letadlovém režimu.
4. **Vzhled:** dlaždice, stroje, zadavatelé a ikony pořád zástupné; finální screenshoty až po
   kurátorství. Video do obchodů zatím není.
5. Čísla zakázek K3–K8, Marsu a generovaných zakázek ladit dogfoodingem.

## Kde pokračovat

Všechny milníky M0–M7 jsou v kódu. Dál: dogfooding, kurátorství vzhledu, vydání
(rozhoduje Ol1n), zásobník nápadů §18 jen přes přírůstkový plán.

## Otevřené body (pro Ol1na)

- Odborná kontrola (neblokuje): `reviewed` všude `false`; pochybnosti z M2 viz níže
  (`ca_oh_2` rozpustnost, GHS u skalice, …); nově GHS dusičnanu vápenatého (PubChem dal jen
  GHS07, CLP možná víc).
- Licence dat z PubChem/ECHA ověřit před vydáním (plán §8.2).
- Obrazovka Opravy ukazuje changelog jen česky (i v angličtině; úvod to říká).
- Hlas maskota (§12) zatím není.
- Domácí návody čekají na učitele (`home_reviewed`).
- 60 fps na zařízení neověřeno.
- Bílý dým (NH3 + HCl) jako pokus odložen: reakce je v datech „za sucha“ z plynů a LAB
  zatím neumí nechat potkat plyny ze dvou nádob. Ze stejného důvodu nejde vápenná voda
  + sodovka: CO2 ze sodovky uteče dřív, než zakalí vápennou vodu (Mars má místo toho
  hoření uhlíku).
- Recyklace (`pr.recyklace`, 10 odpadu → 6 PE + 4 PET) a Recyklační linka nejsou v §8.3
  ani v tabulce strojů; vycházejí z nápadu §17.8 a M6 „recyklace“. Poměr je herní.

## Historie

### M6 — Organika a nekonečno (2026-11-30)

Větev `m6-organika-nekonecno`, PR do `main`. M5 je na `main` (PR #5); tag v0.1.0 existuje,
release běhy čekají na secrets (viz `docs/release.md`).

Hotové:
- **Fabrika K7–K8:** pole s cukrovou řepou a olejninami (Farma stojí na poli), ložiska ropy
  a staré skládky; Fermentor (droždí a octové bakterie ve slotu), Destilační kolona,
  Polymerační reaktor, nová Recyklační linka (PE plave, PET klesne). Zakázky 29–38: cukr,
  líh, ocet, ovocná vůně, mýdlo + glycerol; benzín, asfalt, ethen, polyethylen, PET.
  `released_chapters: 8`.
- **Hoření organiky** jako rodina pravidel: CxHyOz + O2 → CO2 + H2O, vyčíslené ze vzorce
  (12 reakcí; ruční hoření lihu a methanu vyhrávají). Dohromady 49 odvozených reakcí.
- **Prohlížeč molekul** v kartě látky: 2D kresba atomů a vazeb z PubChem (`molecules.json`,
  85 látek, nástroj `tools/bin/molecule_fetch.dart`), ťuknutí pojmenuje prvek.
- **Nekonečno:** po příběhu mapy přicházejí generované zakázky ze seedu (množství, kombinace,
  „zelená“ s limitem na komín, „na čas“); propadlá se bez ztráty nahradí novou. **Nová
  fabrika** začne mapu znovu (+25 % mincí za zakázky za každou), Lexikon, LAB, police,
  Portfolio a plánky zůstanou.
- **Druhý biom Mars** (otevře ho poslední zakázka K8): led místo moře (pumpa dává vodu),
  sběrač dává CO2, vlastní start a 5 zakázek (voda, kyslík, methan, palivo); Sabatier je
  recept jen pro Mars, Palivový článek. Každá mapa má vlastní fabriku a mince
  (`FactoryWorld`), přepínač map v horní liště.
- **Pokusy M6:** Ovocná vůně, Mýdlo z tuku, Černý had (v digestoři), Lihový plamen, Cukr
  v plameni; Mars: Rezavá planeta, Plyn z Marsu, Kyslík pro posádku, Palivo pro raketu,
  Šumivý kámen (v katalogu až po otevření Marsu).

Akceptace M6:
- Po K8 hra nabízí novou zakázku bez konce: `packages/factory_core/test/m6_test.dart`
  (100 zakázek po sobě, deterministicky ze seedu).
- Druhý biom má aspoň 5 vlastních reakcí, karet a pokusů: validátor bod 11
  (`own_reactions`, `own_cards`, pokusy s `needs.unlock: map.mars`), všechno dosažitelné
  v grafu odemykání.


### M5 — K4–K6 a chytřejší LAB (2026-11-29)

Větev `m5-kovy-sklo-dusik`, PR do `main`. M4 je na `main` (PR #4).

Hotové:
- **Fabrika K4–K6:** mapa Přístav je 48×48, pozemek roste 24×32 → 32×32 → 48×48; ložiska
  hematitu, bauxitu, písku a zemního plynu; zakázky 18–28 (železo, měď, hliník, soda, sklo,
  laboratorní sklo, vodík, čpavek, kyselina dusičná, síran amonný, močovina); Vysoká pec,
  Sklárna, Solvayova věž; katalyzátory Fe, Ni, Pt. `released_chapters: 6`.
- **LAB, rodiny pravidel:** srážení, kov + kyselina, vytěsňování (`families.json`: řada
  reaktivity, barvy plamene); plamenové zkoušky; dohromady 37 odvozených reakcí.
- **Pomůcky:** nálevka s filtračním papírem; po Sklárně (vzorek laboratorního skla ve Skladu)
  byreta, destilační aparatura a Hofmannův přístroj. Každá má aspoň jeden pokus.
- **Pokusy M5:** Žlutá sraženina, Zlatý déšť, Filtrace, Zinek a modrá skalice, Hřebík
  v kyselině, Hliník v kyselině, Prací soda šumí, Barvy plamene, Titrace, Čistá voda
  ze slané, Voda na dva plyny.
- **Neznámý vzorek:** denní detektivní úloha v LABu (tlačítko v šuplíku), generovaná ze
  seedu data, 6 zkoušek na stole, výběr ze 4 lahví.

Akceptace M5:
- Validátor bod 9 zelený: odvozené reakce prošly bilancí a odkazy, dvojice bez produktu
  v datech validátor vypíše jako poznámku.
- Každá nová pomůcka má pokus; všechny pokusy jdou dokončit ťukáním
  (`app/test/lab_controller_test.dart`).
- Neznámý vzorek má vždy právě jedno řešení: test přes 366 dní
  (`packages/chem_content/test/unknown_test.dart`).

### M4 — Propojení a K3


Větev `m4-propojeni`, PR do `main`. M3 je na `main` (PR #3).

Hotové:
- **Sklad → police v LABu:** látka, které je ve Skladu poprvé ≥ 10 balíčků, natrvalo postaví
  na školní polici láhev s polem `storage` (kyselina sírová zředěná i koncentrovaná, bělidlo,
  pálené vápno). Fabrika to oznámí hláškou.
- **Objev v LABu → plánek ve Fabrice:** reakce s `blueprint` má recept ve stroji zamčený, dokud
  ji hráč neobjeví v LABu (hoření síry → Pec, modrá skalice → Míchaný reaktor). Objev pošle
  plánek, LAB ukáže animaci „od zkumavky k fabrice“, maskot to řekne.
- **Portfolio s medailemi** (bronz / stříbro / zlato, čistá linka, bez plýtvání), **eko-bonus**
  +20 % za zakázku při eko-skóre ≥ 90, **kyselý déšť a opar** na mapě podle toho, co šlo komínem.
- **Karty Strojů** (15 strojů K1–K3) a **Pojem pH** v Lexikonu; karty se odemykají i z Fabriky
  (stavba, první cyklus receptu, vzorek ve Skladu). Tlačítko **Vyrob ve velkém** otevře Fabriku
  s vybraným strojem.
- **Teploměr a indikátorový papírek** (nástroje v šuplíku, kroky `measure` a `dip`, úspěch
  `papers`).
- **K3:** ložiska síry a malachitu, zakázky 11–17, Katalytický reaktor s katalyzátorem V2O5
  (slot v inspektoru), Absorbér, Pračka plynů (sádrovec), Krystalizátor; elektrolýza solanky
  a syntéza HCl.
- **LAB:** rodiny pravidel neutralizace a uhličitan + kyselina (`chem_content/lib/src/families.dart`,
  13 odvozených reakcí); 6 nových pokusů; Alarm a karta Varování (z M1) platí i pro bělidlo
  ze Skladu.
- **Velká show** pro Sopku a Sloní pastu (DECISIONS §2.1): odemkne ji hvězda za předpověď,
  nic nebere ze Skladu.

Akceptace M4:
- Průchod K1 → K3 bez ladicího odemykání: `packages/factory_core/test/campaign_test.dart`
  staví linky (router pásů a potrubí), splní zakázky 1–17 jen za mince ze zakázek a plánky
  získá skutečnými objevy v `ReactionEngine`.
- Validátor bod 6 (graf odemykání, `GameReach`) zelený; rozbitý graf hlásí, co chybí.
- Každý produkt K1–K3 má kartu a zakázku; pokus mají všechny kromě dusíku, chloru
  a sádrovce (plán pro ně LAB reakci nenabízí, validátor je vypisuje jako poznámku).

### M3 — Fabrika: první mapa K1–K2


Větev `m3-fabrika`, PR do `main`. M2 je na `main` (PR #2).

Hotové:
- **`packages/factory_core`** (čistý Dart, testuje se samostatně): mřížka s vodou, skálou
  a ložisky; pás (4 sloty, 2 balíčky/s), potrubí (8 balíčků, 2/s, jedna látka, červený
  vykřičník při jiné), rozbočka, slučovač, třídič, most, nádrž, Sklad 3×3 s výdejním hrdlem,
  komín s eko-skóre. Stroje s porty podle nejsložitějšího receptu (otáčejí se se strojem),
  recepty z `reactions.json`/`processes.json` se skutečnými poměry, vnitřní zásobníky 2 dávky,
  kontrolky (běží / čeká / plný výstup / málo energie / bez receptu). Energie jako jedna
  bilance mapy, nedostatek zpomalí všechny stroje stejně; exotermní recepty energii vracejí.
  Zakázky (odevzdání ze Skladu, mince, odemykání strojů, ložisek, pozemku a kapitol), stavba
  za mince, bourání s plnou náhradou, uložení do JSON a otisk stavu, dopočet výroby z ustálených
  toků (nejvýš 2 h).
- **Data** (`content_version` 6): `factory.json` (mapa Přístav 32×32, díly, 10 zadavatelů,
  zakázky 1–10 z §5.9), `machines.json` s cenou, energií a těžbou. Validátor kontroluje mapu,
  zakázky a vše, co odemykají.
- **Appka** (`app/lib/factory/`): Flame mapa (vlny, ložiska, zastíněný nekoupený pozemek, pásy
  s jedoucími balíčky, potrubí v barvě látky, porty s barvou látky, kontrolky), posun jedním
  prstem, zoom dvěma, pod zoomem 0,6 se jen prohlíží; lišta se zámky a cenami; pás a potrubí
  tahem prstu; inspektor (recept jako rovnice na úrovni zápisu, otočit, zbourat; Sklad: výdej;
  třídič, most); „Co kam teče“; zakázky vpravo s odevzdáním.
- **Úvod bez textu**: průhledný obrys dalšího dílu první solivarny a ruka nad správnou
  dlaždicí lišty i nad místem na mapě; po dostavbě ruka ukáže na Odevzdat.
- **Ukládání**: Fabrika je v jednom JSON s pokrokem (`factory`, `factory_saved_at`),
  autosave po 30 s a při odchodu z appky; po návratu dopočet a hláška, co se vyrobilo.
- Přechod LAB ↔ Fabrika tlačítkem v šuplíku a v horní liště.

Akceptace M3:
- Zakázky 1–3 do 15 minut: `app/test/factory_test.dart` staví jako dítě podle ruky a pak
  sběrač + děličku; hotovo za 10 herních minut.
- Determinismus: stejný stav + 10 000 ticků = stejný otisk; uložení a načtení dají identický
  stav, který běží dál stejně (`packages/factory_core/test/factory_test.dart`).
- Dopočet nepřekročí 2 hodiny (tamtéž).
- **60 fps se 100 stroji a 800 kusy neověřeno na zařízení**; simulace minuty takové mapy
  trvá v testu desítky ms. Vykreslení je jedna vrstva bez komponent na kus.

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
37. **Porty strojů** se nerozkládají ručně v datech, ale pravidlem: vstupy na západ (pak
    sever), výstupy na východ (pak jih), shora dolů; s otočením se točí. Počet = nejvíc vstupů
    a výstupů ze všech receptů stroje.
38. **Těžba:** pumpa a sběrač vzduchu dávají 0,2 balíčku za tick (= průtok potrubí), vrták
    0,05. Odparka je tak omezená přítokem mořské vody (~40 % rychlosti) — poměr 10 : 1 : 9 drží.
39. **Energie:** poptávku dělají stroje, které minulý tick běžely nebo čekaly na energii;
    stroj bez vstupů nežere. Exotermní recept vrací polovinu svého tepla jako energii, kotel
    navíc +40. Solární panel +20.
40. **Kapitola 2** se otevře, když jsou hotové všechny zakázky K1; vidět jsou vždy dvě
    nejbližší zakázky.
41. **Eko-skóre** = 100 / (1 + škodlivé vypuštěné / 50); dusík, kyslík, voda, vzduch a mořská
    voda se nepočítají.
42. **Pozemek:** zpočátku 24 sloupců z 32; zakázka 9 otevře celou mapu.
43. **Sklad** přijme cokoli z kterékoli strany kromě svého výdejního hrdla (dole uprostřed).
44. **Kreslení pásu tahem** vede pravoúhle; poslední díl míří ve směru posledního kroku, takže
    tah končící na budově míří do ní.
45. **Zakázky K3** (plán je neuvádí): 11 vinař — SO2 40 (500, Katalytický reaktor, V2O5,
    Absorbér); 12 automechanička — H2SO4 40 (700, Pračka plynů); 13 štukatér — sádrovec 30
    (600, Krystalizátor, ložisko malachitu); 14 mydlářka — NaOH 50 (600); 15 plavčík — Cl2 40
    (600); 16 zámečnice — HCl 40 (700); 17 zahradník — modrá skalice 30 (900, kapitola 4).
    Zakázka 10 navíc otevře ložisko síry.
46. **Ložiska síry a malachitu** jsou na mapě Přístav v části, kterou otevře zakázka 9.
    Malachit už v K3 (plán §5.2 ho má v K4), jinak by modrá skalice v K3 neměla měď.
47. **Plánky** jen u K3 receptů (`rx.s_horeni` v Peci, `rx.skalice_vyroba` v Míchaném
    reaktoru); K1–K2 bez plánků, aby úvod zůstal bez LABu. Pole `blueprint` = stroj.
48. **Katalyzátor** je odemčení `cat.<látka>` ze zakázky; vkládá se ťuknutím v inspektoru
    a nespotřebuje se.
49. **Láhve ze Skladu** jen pro `later` láhve s `storage`. Školní skříňka z M1–M3 zůstává
    odemčená napevno, aby LAB + Lexikon šly hrát i bez Fabriky (vydání po M2).
50. **Medaile:** bronz/stříbro/zlato za 10/100/1000 balíčků ve Skladu; „čistá linka“
    a „bez plýtvání“ se posoudí při stříbru: od prvního balíčku produktu nic škodlivého
    komínem / žádný stroj nestojí s plným výstupem déle než minutu.
51. **Eko-bonus:** zakázka při eko-skóre ≥ 90 dá +20 % mincí.
52. **Rodiny pravidel** se odvozují z iontů látek v datech; ruční reakce se stejnými výchozími
    látkami má přednost; dvojice bez soli v datech se vynechá a validátor ji vypíše
    (např. kyselina citronová + soda: citrany v datech nejsou).
53. **Karty z Fabriky:** Stroj postavením, Kouzlo a Postup prvním dokončeným cyklem receptu,
    Látka vzorkem ve Skladu (vzorek se počítá i jako „potkaná látka“ pro periodickou tabulku).
54. **Vydané kapitoly** (`released_chapters: 3` v `meta.json`) určují, co Lexikon ukazuje
    (`GameReach`) a které recepty inspektor nabízí.
55. **Papírek** ukazuje barvu univerzálního indikátoru a stupnici 1–13; suchý papírek nic.
56. **Velká show:** sklo 2,4× větší, objem a dávky ×6 (`Tuning.showScale`, `showDoses`).
57. **Pokusy s digestoří** mají kahan rovnou v digestoři.
58. **Recept na HCl** je syntéza v Peci; zakázka chce plyn HCl, Absorbér na láhev se zatím
    nepoužívá.
59. **Elektrolýza solanky** chce vodu se solí 1 : 1, odparka dává 1 : 9 — přebytek vody je na hráči
    (rozbočka do Skladu); test průchodu to tak dělá.
60. **Mapa Přístav 48×48** s rostoucím pozemkem (24×32, `land.k1` 32×32, `land.k4` 48×48)
    místo druhé mapy: Sklad a rozestavěné linky zůstávají. Plán připouští mapy do 64×64.
61. **Zakázky K4–K6** (plán je neuvádí): 18 kovář Fe 40; 19 elektrikářka Cu 30; 20 cyklistka
    Al 30 (kapitola 5, písek, Solvayova věž, Sklárna); 21 pradlena Na2CO3 40; 22 sklář sklo 20;
    23 učitelka chemie laboratorní sklo 2 (kapitola 6, zemní plyn, Ni, Fe); 24 raketářka H2 100;
    25 rybářka NH3 50 (Pt); 26 barvířka HNO3 30; 27 zemědělec (NH4)2SO4 40; 28 farmářka
    močovina 40 (kapitola 7). Zakázka 17 otevře kapitolu 4, pozemek 48×48, hematit a Vysokou pec.
62. **Soli navíc pro rodiny** (ZnSO4, MgSO4, FeCl2, AlCl3, AgI, Ca(NO3)2) z PubChem nástrojem
    `pubchem_fetch`; MgSO4 bez symbolu (většina hlášení ho neklasifikuje).
63. **Rodiny M5:** srážení = výměna partnerů dvou rozpuštěných iontových látek, běží, když je
    některý produkt nerozpustný (`soluble: no`); kov + kyselina jen pro kovy před vodíkem
    a ne s kyselinou dusičnou; vytěsňování z rozpustné soli ušlechtilejšího kovu. K, Na, Ca
    jsou z kovových rodin vynechané (reagují s vodou).
64. **Školní skříňka:** AgNO3, KI a Pb(NO3)2 jsou od M5 napevno (srážení, Neznámý vzorek);
    čpavková voda, hliníkové piliny a prací soda přijdou ze Skladu.
65. **Pomůcky po Sklárně** (byreta, destilace, Hofmannův přístroj) se objeví v šuplíku se
    vzorkem laboratorního skla ve Skladu (`storage` u pomůcky).
66. **Nálevka:** ťuknutím na nádobu; při nalévání zůstane nerozpuštěná pevná látka na papíře.
    **Byreta:** ťuk na láhev ji naplní, ťuk na nádobu pustí kapku 0,1 dávky.
67. **Destilace:** pára z vařící vody kondenzuje v kádince vedle; líh se zatím nedestiluje
    (látky nemají bod varu).
68. **Hofmannův přístroj** je uzavřená nádoba, proud se zapne ťuknutím; elektrolyt je prací
    soda (ve skutečnosti obvykle síran sodný nebo kyselina sírová).
69. **Plamenová zkouška:** sůl v kleštích nebo kelímku v plameni obarví plamen podle kationtu.
70. **Neznámý vzorek:** 12 lahví z police, 6 zkoušek, 4 možnosti; výsledky zkoušek počítá
    stejný engine jako stůl; možnosti se vybírají tak, aby je dostupné zkoušky rozlišily.
71. **Druhý biom = Mars** (z možností §5.10 jediný, pro který má §8 reakce: Sabatier
    „(Mars)“, palivový článek). „Vlastní reakce“ biomu = recept jen pro tu mapu nebo
    úspěch pokusu, který čeká na otevření biomu; žádná nová chemie mimo §8. Vlastní:
    Sabatier, H2 + O2 (Palivový článek), hoření železa (rezavá planeta), hoření uhlíku
    (CO2 jako vzduch Marsu), hořčík + HCl (vodík pro raketu), CaCO3 + HCl (uhličitany
    z Marsu).
72. **Mars v datech:** `map.mars` s `unlock`, `look: mars`, vlastním startem (2500 mincí,
    pumpa, sběrač, elektrolyzér, solár, díly), `extract` přepisuje těžbu (pumpa na ledu
    → voda, sběrač → CO2); recept Sabatier má `maps: [map.mars]`. Zakázky mají `map`.
73. **Každá mapa má vlastní fabriku a mince** (`FactoryWorld`); LAB, Lexikon, plánky, police
    a Portfolio jsou společné. Uložení: `{version 2, active, maps}`, starý save s jednou
    mapou se načte.
74. **Generované zakázky** (`endless.dart`): chtějí jen produkty receptů, které fabrika už
    vyrobila a má z nich vzorek (ne vzduch a vodu); 20 + 10·n balíčků (nejvýš 500),
    12 mincí/balíček +5 % za každou; zelená (limit 5 škodlivých balíčků do komína)
    a na čas (4 s/balíček + minuta) mají +50 %. Nesplnitelná se nahradí novou; nic se
    neztratí.
75. **Nová fabrika:** jen po dokončení příběhu mapy; +25 % mincí za každou zakázku za každou
    Novou fabriku. Odemčení biomu zůstává.
76. **K7–K8 zakázky** (plán je neuvádí): 29 cukrářka cukr 40; 30 lékárnice líh 40; 31 kuchař
    ocet 40; 32 parfumérka ester 30; 33 mydlář mýdlo 30 + glycerol 10; 34 autoservis benzín
    40; 35 silničář asfalt 30; 36 ovocnářka ethen 30; 37 výrobce hraček PE 10;
    38 ekoložka PET 20 → Mars. Farma, Fermentor a droždí přicházejí s poslední zakázkou K6.
77. **Farma** stojí na poli (`soils` v mapě: `f` řepa → sacharóza, `e` olejniny → tuk
    C57H110O6). Tuk ze Skladu postaví na polici láhev `bottle.olej` (pokus Mýdlo).
78. **Hoření organiky:** hoří molekulové látky a kyseliny jen z C, H, O, které ještě
    potřebují kyslík (H2CO3 ne). Pevné a kapalné za sucha v plameni, plyny zapálením;
    štítek nejméně `school`.
79. **Prohlížeč molekul:** PubChem 2D konformer, iontové „vazby“ (řád 7) vynechané, soli
    se kreslí jako ionty s nábojem; validátor hlídá, že atomy přesně odpovídají vzorci.
80. **Palivový článek** zůstává v kapitole 10; v liště se ukáže, jakmile je odemčený (na
    Marsu), stejně jako každý odemčený stroj.
81. **Pokusy s digestoří bez kahanu** (Černý had) začínají s nádobou v digestoři.
82. **Zdarma = K1–K3 Fabriky + pokusy s `stars` ≤ 2** (§13 „pokusy ★ a ★★“ čteno jako
    obtížnost `stars`, ne hvězdy za výsledek). Mars a K4+ pokusy zavírá už Fabrika.
83. **Hranice v kódu, ne v datech:** `FreeTier` v appce, `chapterLimit` ve `factory_core`
    (neukládá se, řídí ho nákup). Obsah chemie se nemění, `content_version` zůstává 9.
84. **Produkt `com.ol1n.chemomat.pack.full`** podle konvence `com.ol1n.<app>.pack.<packId>`.
85. **Nákup bez tlaku (U5):** po K3 jedna karta s „Pro rodiče“, žádné vyskakování; placené
    pokusy v katalogu se zámkem, Vyzkoušej z Lexikonu je neotevírá.
86. **Brána:** 12–98 × 3–9, po chybě nová otázka (rešerše: malá násobilka je pro 9–11 slabá).
87. **Ol1n Pass** neimplementován: chybí definice a sdílený nárok mezi appkami by potřeboval
    síť nebo účet (U7). Otevřený bod pro Ol1na.
88. **Screenshoty do obchodů** generuje test s fonty z Flutter SDK (Material ikony, Roboto),
    jen při `SHOTS=true`; běžný gate se nemění.
89. **Bez monetizace (Ol1n 2026-12-02):** přepínač `FreeTier.sale` (vypnutý) místo mazání
    kódu nákupu; bez prodeje se `Shop` nevytváří (žádný dotaz na obchod) a vstupy Celá hra
    se neukazují. IAP produkt v obchodech se nezakládá.
90. **Made for Kids na iOS ne** (Ol1n 2026-12-02); texty v obchodech proto neříkají „pro děti“.
91. **Sady místo jednoho nákupu (Ol1n 2026-12-17)** ruší 82 a 89: `FreeTier.sale = true`.
    Zdarma Kuchyně (7 domácích pokusů + 3 další ★), K1–K3 a plochý styl. Sady po USD 0,99:
    Kovy a oheň, Barvy a sraženiny, Laboratoř, Fabrika a Mars (K4–K8 s Marsem i pokusy na Marsu,
    protože ty čekají na mapu Marsu), Styly obrázků (prodávají se, až bude grafika v appce).
    Celá hra USD 4,99, s každou koupenou sadou o stupeň `_s1`–`_s4` levnější (`rules/stores.md`).
    Rozdělení pokusů je v `FreeTier.experiments`, ne v datech: chemie se nemění.
92. **Hodnocení přes `ol1n_liveops` (Ol1n 2026-12-19, pro všechny appky)**: ChemoMat je dětská
    (`kids: true`), takže žádný automatický dialog dítěti. Řádek „Ohodnotit appku“ v Nastavení za
    rodičovskou bránou, `happyMoment(parentZone: true)` jen po nákupu v obchodě hry,
    `coreAction` = vyhraný pokus. Stav v `liveops.json` vedle postupu, nic se neměří.
93. **Obrázky ve hře a sada Styly obrázků (Ol1n 2026-12-21 „1 a“)**: varianty vybral Claude,
    Olin schvaluje ve hře. Plochý styl zdarma, modelína, pohádka a kreslený v sadě
    `com.ol1n.chemomat.pack.styles` (USD 0,99, teď v prodeji). Styl se volí v Nastavení. Co zůstalo
    mimo hru a proč: `docs/art-direction.md`.
