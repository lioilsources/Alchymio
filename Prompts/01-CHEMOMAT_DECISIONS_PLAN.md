# CHEMOMAT_DECISIONS_PLAN.md — přírůstek 1 k CHEMOMAT_PLAN.md

**2026-11-27 · čte se spolu s `CHEMOMAT_PLAN.md` v1.0 · kde se liší, platí tento soubor**

## 1. Rozhodnuto

| §17 # | Otázka | Rozhodnutí Ol1na | Dopad |
|---|---|---|---|
| 5 | Zásoby v LABu | neomezené bez výjimky; omezení až v případném survival módu | 2.1, 2.2 |
| 8 | Vydat LAB + Lexikon po M2 | ano | potvrzuje default |
| 10 | Odborná kontrola | ano, ale nespěchá a neblokuje vydání; chyby se opravují podle zpětné vazby | 2.3, 2.4 |
| 1 | Název pro anglický obchod | kandidáti Alchymio, Chemistrymat, Alchemy | 2.5 |

Ostatní defaulty z §17 platí beze změny.

## 2. Změny proti v1.0

### 2.1 Velká show nic nespotřebovává (nahrazuje §6.9)

U6 platí bez výjimky: v běžné hře LAB ze Skladu nikdy nic nebere.

Velká show (XXL verze pokusu přes celý stůl) zůstává jako efektní varianta. Odemkne se u daného pokusu hvězdou za správnou předpověď (§6.7). První dvě: Sopka a Sloní pasta. Zařazení: M4.

### 2.2 Survival mód — do zásobníku, teď jen příprava

Do §18 přibývá: **Survival mód** — volitelný režim, kde LAB spotřebovává zásoby ze Skladu a suroviny na mapě jsou omezené. Není v žádném milníku; rozsah určí vlastní přírůstkový plán.

Jediná příprava už teď (M1): LAB bere látky přes rozhraní `LabSupply` (`canTake(bottle, doses)`, `take(bottle, doses)`). V běžné hře je za ním `UnlimitedSupply` (odemčená láhev = vždy ano). Survival později dodá jinou implementaci bez zásahu do LABu.

### 2.3 Kontrola obsahu neblokuje vydání (mění §11 bod 8, M2, M7, §16)

- Pole `reviewed` je nově jen informační. Validátor vypíše počty zkontrolovaných a nezkontrolovaných položek podle typu; build to neshodí.
- M2: STOP „odborná kontrola textů a štítků“ se ruší.
- M7: z podmínek vypadává „dokončená odborná kontrola“.
- Všechno strojové zůstává tvrdé: body 1–7, 9 a 10 validátoru. Bilance atomů chytí většinu špatných rovnic zadarmo.
- Až bude kontrolor po ruce, dostane obsah v tomto pořadí: návody Zkus doma → bezpečnostní štítky → texty hloubky Mistr → zbytek.

**Výjimka: Zkus doma s dospělým** (návrh Clauda; Ol1n může zrušit). Tlačítko a domácí návod se na kartě ukážou jen u pokusu s `home_reviewed: true`. Bez příznaku pokus ve hře funguje normálně, jen nenabízí domácí verzi. Důvod: špatný vzorec opraví aktualizace; návod, podle kterého dítě něco míchá doma, se má přečíst dřív, než vyjde. Jde o 7 návodů (pokusy 1–5, 9 a 10 z §8.4) a stačí na ně učitel chemie.

**Oprava v1.0:** pokus 10 (Krystaly soli) má ve hře kahan a zároveň štítek `home_ok`, což odporuje §8.5. Platí: domácí návod je samostatný text, ne přepis herních kroků. Doma se roztok nechá pomalu odpařit na talířku bez zahřívání; kahan je jen ve hře.

### 2.4 Zpětná vazba a opravy obsahu (nové)

Aby „opraví se při feedbacku“ mělo kudy přijít, když appka nic neodesílá (U7):

- Na každé kartě Lexikonu, pokusu a receptu je **„Našel jsi chybu?“** — za rodičovskou bránou. Otevře poštovního klienta s předvyplněným předmětem a tělem: id položky, `content_version`, verze appky, jazyk, úroveň zápisu. Appka sama nic neposílá.
- Adresa je konstanta `feedbackEmail` v konfiguraci; hodnotu doplní Ol1n.
- `chem_content` nese `content_version` (celé číslo, +1 při každé změně dat) a `CONTENT_CHANGELOG.md` (verze, datum, id položky, co se opravilo).
- Nastavení → **Opravy**: seznam z changelogu, aby rodič i učitel viděli, že se chyby opravují.
- Opravy vycházejí s aktualizací appky. Obsah se nikdy nestahuje.
- Ke každé opravené chemické chybě přibude test nebo pravidlo validátoru, které by ji příště chytilo, pokud to strojově jde.

### 2.5 Název

- Česky zůstává ChemoMat (pracovní).
- Název je lokalizovaný: jméno appky se nastavuje pro každý jazyk v konfiguraci platformy a v listingu obchodu. V kódu a v id balíčku vystupuje jen `chemomat`.
- Default pro angličtinu, dokud Ol1n nevybere: **Alchymio**, s podtitulem nesoucím slovo *chemistry* (pracovně „Alchymio: Chemistry Factory & Lab“).

| Kandidát | Co ukázala rychlá rešerše na webu (2026-11-27) | Poznámka |
|---|---|---|
| Alchymio | přesná shoda nenalezena; nejblíž jsou Alchymia (budovatelský roguelike o alchymii, Pseudoscience Interactive) a mobilní Alchademy | krátké, funguje česky i anglicky, sedí k Lexikonu Kouzel |
| Chemistrymat | shoda nenalezena | drží řadu -Mat, ale je dlouhé a špatně se vyslovuje |
| Alchemy | obecné slovo, v obchodech hustě obsazené (Alchemy Factory, Alchemic Phone, Alchademy) | samotné se nedá odlišit ani dohledat |

Před zamluvením ověřit přímo App Store, Google Play a rejstřík ochranných známek; rešerše na webu to nenahrazuje. Funguje-li Alchymio i česky, dá se použít všude a ChemoMat opustit — rozhodne Ol1n.

Zdroje: https://www.gamecity-hamburg.de/projects/alchymia/ · https://apps.apple.com/sg/app/alchademy/id1156716750 · https://apps.apple.com/us/app/id529501618

## 3. Dopad na milníky

| Milník | Změna |
|---|---|
| M1 | + rozhraní `LabSupply` s `UnlimitedSupply` |
| M2 | − STOP odborná kontrola; + tlačítko „Našel jsi chybu?“; + `home_reviewed` řídí tlačítko Zkus doma; domácí návody jako samostatné texty |
| M4 | + Velká show pro Sopku a Sloní pastu, odemčená hvězdou za předpověď |
| M7 | − podmínka `reviewed` všude; + obrazovka Opravy a `CONTENT_CHANGELOG.md` |
