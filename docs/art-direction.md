# Kurátorství vzhledu

Plán §12 a STOP body M1 a M3. Grafika ve hře je zatím zástupná: Fabrika kreslí dlaždice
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

## Generování

FLUX.1-dev v ComfyUI na SPARKu, jen přes broker:

```
sparkctl exec chemomat comfyui 60 10 "chemomat art pilot" -- \
  dart run chemomat_tools:gen_art tools/art/pilot.json
```

Výstup jde do gitignorovaného `run/art/<spec>/<styl>/`. Hotové soubory se přeskakují,
takže přerušená dávka pokračuje. Vybrané obrázky se kopírují do `app/assets/art/`.
