# HANDOFF

## Stav: M3 — Fabrika: první mapa K1–K2 (2026-11-28)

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

## Co je na Ol1novi

1. **STOP podle plánu: kurátorství dlaždic a zadavatelů.** Teď jsou dlaždice a stroje
   procedurální (Material ikony), zadavatelé barevný kruh s postavou. Ilustrace zadavatelů
   a dlaždic Fabriky z FLUX (§12, aspoň 4 varianty) ještě nejsou.
2. Merge PR M3, dogfooding Fabriky (ovládání tahem, čitelnost portů).
3. Ladění čísel (ceny, rychlosti, množství zakázek) podle dogfoodingu.

## Kde pokračovat: M4 — Propojení a K3, plán §14

## Otevřené body (pro Ol1na)

- Látka ≥ 10 balíčků ve Skladu → police v LABu (§5.8) a Portfolio s medailemi patří do M4
  (Propojení); data (`delivered`) už se počítají.
- Karty Strojů v Lexikonu (§7.1) zatím nejsou.
- Katalyzátorový slot stroje je v jádru (`catalyst`), v UI až s K3.
- Odborná kontrola (neblokuje): `reviewed` všude `false`; pochybnosti z M2 viz níže v historii
  (`ca_oh_2` rozpustnost, GHS u skalice, …) — data se bez kontroly neměnila.
- Licence dat z PubChem/ECHA ověřit před vydáním (plán §8.2).
- iOS české jméno appky: chybí `cs.lproj/InfoPlist.strings`.
- Hlas maskota (§12) zatím není.
- Domácí návody čekají na učitele (`home_reviewed`).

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
