# Změny obsahu

Každá změna dat zvedne `content_version` v `data/meta.json` o 1 a přidá sem řádek.
Ke každé opravené chemické chybě přibude test nebo pravidlo validátoru, pokud to strojově jde.

| Verze | Datum | Položka | Co se změnilo |
|---|---|---|---|
| 1 | 2026-11-28 | — | první várka: látky, materiály, lahve, 59 reakcí, 7 procesů, karty, stroje |
| 2 | 2026-11-28 | equipment, experiments, spell.duha_zeli | pomůcky M1, pokusy 1–8 z §8.4, karta duhy z červeného zelí |
| 3 | 2026-11-28 | cuso4_5h2o, rx.skalice_dehydratace | modrá skalice se ve vodě rozpustí na síran měďnatý (`hydrate_of`); zpětná hydratace jen při nedostatku vody (`scarce_water`) |
| 4 | 2026-11-28 | exp.duha_zeli | výluh zelí se přilévá celou dávkou (zkumavka se sodou měla jen pár kapek) |
| 5 | 2026-11-28 | cards, home, elements, equipment, experiments, rx.kvaseni | texty karet Lexikonu cs + en (Kouzla, látky, pomůcky), domácí návody, názvy prvků, pomůcky M2, pokusy 9–12; kvašení běží i při pokojové teplotě (těsto kyne i bez ohřevu); přiznané zjednodušení u hoření železa a hořčíku |
| 6 | 2026-11-28 | factory.json, machines | Fabrika K1–K2: mapa Přístav 32×32, díly logistiky, zadavatelé a zakázky 1–10 (§5.9); stroje dostaly cenu, energii a těžbu |
| 7 | 2026-11-29 | factory.json, reagents, reactions, experiments, equipment, cards, meta | K3: ložiska síry a malachitu, zakázky 11–17 a zadavatelé; láhve ze Skladu (`storage`), pálené vápno; plánky u hoření síry a výroby skalice; teploměr a papírek; 6 pokusů M4 a Velká show; karty strojů, rodin reakcí, pH a látek K3; texty karet Fabriky; `released_chapters` |
| 8 | 2026-11-29 | factory.json, substances, reagents, equipment, experiments, cards, families.json, unknowns.json, meta | K4–K6: mapa 48×48, ložiska, zakázky 18–28; soli pro rodiny (ZnSO4, MgSO4, FeCl2, AlCl3, AgI, Ca(NO3)2); tabulky rodin (řada reaktivity, barvy plamene); pomůcky M5 a 11 pokusů; Neznámý vzorek; karty M5; `released_chapters` 6 |
| 9 | 2026-11-30 | factory.json, machines, materials, processes, reagents, experiments, cards, molecules.json, meta | K7–K8: pole, ložiska ropy a skládky, zakázky 29–38; Recyklační linka a `pr.recyklace`; Mars (mapa, start, zakázky, recept Sabatier jen pro Mars); 10 pokusů M6; karty strojů, látek, rodiny hoření, Marsu; 2D molekuly z PubChem; `released_chapters` 8 |
