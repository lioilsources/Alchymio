# HANDOFF

## Stav: M0 hotový (2026-11-28) → STOP na kontrolu

**M0 — Jádro chemie a obsah (bez UI)**, commit `M0_HASH`.

Hotové:
- Vlna 1: kostra (Dart pub workspace), CI `.github/workflows/ci.yml`, `CLAUDE.md`; `chem_core`:
  parser vzorců (závorky, hydráty s tečkou, ionty), molární hmotnost (118 prvků), bilance atomů,
  modely látky, materiálu, lahve, reakce a procesu.
- Vlna 2: `chem_content/data`: 80 látek, 16 materiálů, 42 lahví, 59 reakcí, 7 procesů, 59 karet,
  23 strojů, 4 indikátory, škrob + jod, 2 vysvětlené nereakce, `forbidden.json`, `meta.json`
  (`content_version` 1) a `CONTENT_CHANGELOG.md`. Validátor §11 body 1–5 a 10, počty
  `reviewed` jen informačně. `Vessel`, `ReactionEngine` (limitující látka, rychlost, teplota,
  var a odpařování, únik plynu, kyslík ze vzduchu, vratné reakce, digestoř, alarm, objevy),
  pH model, indikátory, barva kapaliny.
- Vlna 3: 107 testů. Ke každé reakci scénář „správný poměr → zbydou jen produkty“ (+ zpětné
  směry), rozbitá data pro validátor, vlastnostní test zachování atomů (uzavřená i otevřená
  nádoba), všechny dvojice lahví bez pádu, pokusy z M1 na úrovni enginu.
- `tools/bin/pubchem_fetch.dart` doplnil všem látkám CID, GHS symboly a `source`.

Akceptace M0: testy zelené; validátor 0 chyb a 59 reakcí; `h2 + o2 -> h2o` hlásí
`not balanced: O (left has 1 more)`; „1 Zn + 2 HCl“ skončí bez zinku i kyseliny,
„2 Zn + 2 HCl“ nechá 1 zinek (`packages/chem_content/test/engine_test.dart`).

## Kde pokračovat: M1 — LAB: první stůl

1. `app/` (Flutter + Flame, Riverpod), hned skill `setup-flutter-app` (bundle id `com.ol1n.chemomat`,
   Distribution pipeline, ikona, stránka na olin.now). Jméno appky lokalizované (přírůstek 01 §2.5).
2. Rozhraní `LabSupply` s `UnlimitedSupply` (přírůstek 01 §2.2).
3. Engine dává `FxEvent`y; scéna je mapuje na efekty §6.5. `LabEnv` nastavují pomůcky
   (kahan → `burnerLevel`, kleště → `inFlame`, špejle → `ignite`, digestoř → `inHood`).
4. Pokusy 1–8 do `experiments.json` + validace odkazů; `home_reviewed` (přírůstek 01 §2.3).

## Otevřené body (pro Ol1na)

- **GitHub repo zatím neexistuje.** Rozhodni public/private; pak push a CI.
- Odborná kontrola (neblokuje): GHS NaCl je nastavené ručně (`hazards_note`), štítky reakcí
  jsou výchozí z plánu, stav `reviewed` všude `false`.
- Licence přebíraných dat z PubChem/ECHA ověřit před vydáním (plán §8.2).
- `feedbackEmail` doplní Ol1n (přírůstek 01 §2.4, M2).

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
