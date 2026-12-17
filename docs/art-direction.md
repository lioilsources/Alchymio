# Kurátorství vzhledu

Plán §12 a STOP body M1 a M3. Rozhodnutí mimo plán jsou níže. Grafika ve hře je zatím zástupná: Fabrika kreslí dlaždice
a stroje barevnými obdélníky (`app/lib/factory/factory_view.dart`), zadavatelé mají jen barvu
(`factory.json` → `givers[].color`), maskot Bublík nemá obrázek.

## Co se mění

| Co | Kolik | Jak |
|---|---|---|
| Maskot Bublík | 1 + ~6 nálad | generovaný, kurátorovaný |
| Zadavatelé zakázek | 38 portrétů | generovaný, jeden styl |
| Stroje Fabriky | 24 | generovaný, shora ve 3/4 pohledu, na průhledném pozadí |
| Dlaždice terénu | ~8 (tráva, voda, skála, půda, Mars…) | generovaný základ, ručně dlaždicový |
| Hlavičky kapitol | 8 + Mars | generovaný |
| Pozadí stolu v LABu | 1 | generovaný, střed prázdný |
| Sklo, kapaliny, lahve | — | zůstává vektorové a procedurální (§12) |

## Postup

1. **Pilot stylu:** 4 styly × 4 předměty × 2 seedy (`tools/art/pilot.json`).
   Předměty: Bublík, kuchařka (zadavatel), odparka (stroj), stůl v LABu.
   Styly: a) plochý vektor, b) 3D modelína, c) malovaná kniha, d) cartoon s obrysem.
2. Výběr stylu v artefaktu (Olin). Kritéria: čitelnost na telefonu v malé velikosti,
   jednotnost napříč předměty, žádný text v obrázku.
3. Plná dávka ve vybraném stylu: aspoň 4 varianty na položku, opět výběr v artefaktu.
4. Zapojení do appky: `app/assets/art/`, Fabrika kreslí sprity místo obdélníků,
   zadavatel má portrét, Bublík ve hlášce.
5. Nové screenshoty do obchodů (`app/test/store_shots_test.dart`).

## Styly v appce

Rozhodnutí Olina 17. 12.: plochý vektor (a) je výchozí a zdarma. Ostatní tři styly odemkne
jeden nákup za $0,99 za rodičovskou bránou. Proto se generují všechny čtyři styly.

## Model a licence

Generuje se **Qwen-Image** (Apache 2.0), výstupy smí do appky i do placeného obsahu.
FLUX.1-dev zůstává jen pro srovnání (`--model flux`). Jeho licence (FLUX.1 [dev] Non-Commercial
License) sice komerční využití výstupů výslovně dovoluje, ale zakazuje produkční použití dat
z modelu, takže pro grafiku ve hře a pro ikonu appky není jistá.

## Generování

ComfyUI na SPARKu (přes broker) nebo na L40S (fronta `qctl`, okno s profilem D):

```
sparkctl exec chemomat comfyui 60 10 "chemomat art pilot" -- \
  dart run chemomat_tools:gen_art tools/art/pilot.json
```

Qwen-Image potřebuje 20–35 s na obrázek, plná dávka (`tools/art/full.json`, 1408 obrázků)
se proto pouští po částech: `--seeds 2` vezme jen první dva seedy, zbytek doplní další běh.
Výstup jde do gitignorovaného `run/art/<model>/<spec>/<styl>/`. Hotové soubory se přeskakují,
takže přerušená dávka pokračuje. Vybrané obrázky se kopírují do `app/assets/art/`.

## Ikona appky

Od 17. 12. je ikona z Qwen-Image, návrh 1 (`gen_icon`, seed 4401). Qwen vždy kreslí ikonu jako
zaoblenou dlaždici na pozadí, a to ani s promptem „full-bleed“ nevynechá. Proto se z obrázku
vyřízne vnitřní čtverec bez zaoblených rohů (725 px od 150, 150) a s okrajem roztaženým z krajních
pixelů se uloží jako `app/assets/icon/icon.png` (motiv na 88 %). `icon_android.png` je totéž
s motivem na 67 %, protože adaptivní ikona Androidu ukazuje jen střed.
