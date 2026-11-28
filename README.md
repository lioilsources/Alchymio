# ChemoMat

Mobilní hra o chemii pro děti 8–13 let. Tři části jedné appky:

- **FABRIKA** — suroviny, pásy, potrubí a stroje podle skutečné průmyslové chemie,
- **LAB** — laboratorní stůl se skutečnými pomůckami a pokusy,
- **LEXIKON KOUZEL** — karty látek, reakcí a postupů: proč to funguje.

Appka nic neodesílá, nemá účet ani reklamy. Pracovní název je ChemoMat, pro anglický obchod Alchymio.

## Stav

Hotové je jádro chemie a obsah (milník M0): 80 látek, 59 vyčíslených reakcí, validátor obsahu.
Herní rozhraní (Flutter + Flame) přijde v M1. Podrobnosti v `HANDOFF.md`.

## Jak spustit

Potřebuješ Dart SDK 3.10+.

```
dart pub get
dart run chem_content:validate packages/chem_content/data
(cd packages/chem_core && dart test)
(cd packages/chem_content && dart test)
```

## Obsah

Všechna chemie je v `packages/chem_content/data/*.json`. Každá rovnice prochází kontrolou počtu
atomů, hodnoty látek pocházejí z PubChem (pole `source`). Najdeš-li chybu, oprava zvedne
`content_version` a zapíše se do `packages/chem_content/CONTENT_CHANGELOG.md`.
