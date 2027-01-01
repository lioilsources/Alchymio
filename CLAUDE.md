# ChemoMat (pracovně; anglicky Alchymio)

<!-- Max 80 řádků. Co se nevejde, jde do docs/ a sem jeden odkaz. Veřejné repo: žádné LAN IP, domovské cesty, ID. -->

## Účel
Mobilní hra pro děti 8–13: FABRIKA (průmyslová chemie), LAB (skutečné pokusy) a LEXIKON KOUZEL.
Plán je v `Prompts/00-CHEMOMAT_PLAN.md` + přírůstky `Prompts/01-*.md` (přírůstek má přednost).

## Build a test
```
dart pub get
dart format --set-exit-if-changed packages tools
dart analyze --fatal-infos packages tools
(cd packages/chem_core && dart test)
(cd packages/chem_content && dart test)
(cd packages/factory_core && dart test)
dart run chem_content:validate packages/chem_content/data
(cd app && flutter analyze && flutter test)
```
Robot Fabriky (`wanderer_test.dart`) jede v `dart test`; dlouhý běh: `GAME_BOT_RUNS=200 dart test test/wanderer_test.dart`,
jeden běh znovu: `GAME_BOT_SEED=<n> … -N <messy|closed|tidy>`.
Gate před pushem = všechny řádky. YOTTA bývá pomalá: gate jde pustit i v kopii repa na systémovém
disku (`rsync` bez `build/`, `.dart_tool/`, `run/`).

## Mapa
- `packages/chem_core/` — čistý Dart: vzorce, bilance, modely, `Vessel`, `ReactionEngine`, pH, `Tuning`
- `packages/factory_core/` — čistý Dart: Fabrika (mřížka, pásy, potrubí, stroje, energie, Sklad, zakázky, uložení, dopočet);
  `lib/src/world.dart` mapy/biomy a Nová fabrika, `lib/src/endless.dart` generované zakázky
- `packages/chem_content/data/` — veškerá chemie v JSON (jediný zdroj pravdy, U2)
- `packages/chem_content/lib/src/` — loader, validátor (§11), rodiny pravidel (`families.dart`),
  graf odemykání (`game_reach.dart`), Neznámý vzorek (`unknown.dart`); `bin/validate.dart`
- `app/` — Flutter + Flame: `lib/lab/` logika stolu (čistý Dart), `lib/lab/scene/` Flame, `lib/lab/widgets/`
  `lib/lexikon/` Lexikon, úrovně zápisu, periodická tabulka; `lib/journal/` Deník;
  `lib/factory/` Fabrika (controller, Flame mapa, obrazovka, Portfolio); `app_state.dart` most LAB ↔ Fabrika;
  `lib/store/` Celá hra (nákup, `FreeTier`), `lib/parental_gate.dart`
- `tools/bin/` — `pubchem_fetch` (GHS z PubChem), `molecule_fetch` (2D molekuly z PubChem), `gen_sounds` (WAV),
  `gen_icon` a `gen_art` (Qwen-Image v ComfyUI), `pack_art` (výběr do `app/assets/art/`), viz `docs/art-direction.md`
- `docs/` — GitHub Pages (index, privacy, support), `release.md` ruční kroky, `kids-category.md`,
  `store-listing.md`
- `HANDOFF.md` — stav milníků, kde pokračovat, rozhodnutí bez plánu

## Invarianty
- Ústava U1–U8 (plán §2) má přednost před vším. Žádná síť v appce, žádný tracking.
- Kód neobsahuje chemii natvrdo; ruční reakce v `reactions.json`, odvozené jen rodinami pravidel
  (§6.4 B) z iontů v datech; vše vyčíslené, s kartou a štítkem.
- Chemii nevymýšlej: reakce mimo plán §8 do dat nepatří. Hodnoty látek z PubChem, zdroj do `source`.
- Změna dat = `content_version` +1 v `data/meta.json` + řádek v `CONTENT_CHANGELOG.md`.
- Laditelné konstanty LABu jen v `chem_core/lib/src/tuning.dart`.
- Engine je deterministický; náhoda jen ze seedu.
- `reviewed` je informační, build neshazuje; Zkus doma jen s `home_reviewed: true` (přírůstek 01).

## Odchylky
Žádné.

## Kam dál
`HANDOFF.md`, `Prompts/`, `packages/chem_content/CONTENT_CHANGELOG.md`
