# ROADMAP — Alchymio

ChemoMat: dětská hra o chemii (FABRIKA, LAB, LEXIKON), Flutter + Flame, čisté Dart balíčky.

Rozdíl mezi plánem a skutečným stavem k **31. 12. 2026**, ověřeno proti hlavní větvi repa. Co z repa ověřit nejde, je označené „neověřeno“.

## Stav

- Stav: aktivní (M0–M7 v kódu)
- Poslední commit 2026-12-21
- Sdílené balíčky: žádost o hodnocení; chybí Ol1n Pass, telemetrie

## Zbývá

- [ ] Vydání: listing, věkové hodnocení, Data safety, Play cílovka; do review až na pokyn (`HANDOFF.md`, `docs/release.md`)
- [ ] Ol1n Pass (§13) dotáhnout; zatím jen sady a celá hra (`HANDOFF.md`)
- [ ] Odborná kontrola dat: `reviewed` všude false, GHS vápenatého dusičnanu, licence PubChem/ECHA (`HANDOFF.md`)
- [ ] Zkontrolovat seznam Families/Kids požadavků: Android manifest, závislosti, síť, privacy (`docs/kids-category.md`, 11 nezaškrtnutých, část už hotová – neověřeno)
- [ ] Ověřit v letadlovém režimu a 60 fps na zařízení; ladit čísla zakázek K3–K8 (`HANDOFF.md`)
- [ ] Vzhled: finální dlaždice/stroje/ikony, screenshoty, video do obchodů, hlas maskota (`HANDOFF.md`)
- [x] Robot „procházeč“ hlídá Fabriku při každém PR, kapitoly 4–8 a Mars se dohrávají v testu (`packages/factory_core/test/`)
- [ ] Domácí návody čekají na učitele (`home_reviewed`); pokusy NH3+HCl a vápenná voda odložené (`HANDOFF.md`)

## Údržba

Po milníku odškrtni hotové, doplň nové a oprav datum. Podrobnosti patří do plánů, tady je jen výtah.
