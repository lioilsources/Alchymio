# CHEMOMAT_PLAN.md — ChemoMat (pracovní název)

**Verze 1.0 · 2026-11-27 · handoff pro Opus (Claude Code)**
Stav: návrh ke schválení. Rozhodnutí v §17 mají defaulty; dokud je Ol1n nezmění, platí default.

**Jednou větou:** mobilní hra, kde si dítě ve FABRICE vyrobí látky podle skutečné průmyslové chemie, v LABu s nimi dělá skutečné pokusy a v LEXIKONU KOUZEL zjistí, proč to funguje.

---

## 0. Jak s plánem pracovat

- Milníky M0–M7 (§14) jdou po sobě. Uvnitř milníku jsou vlny: úkoly jedné vlny na sobě nezávisí a sahají na různé soubory.
- Po každém milníku: commit, zápis do `HANDOFF.md` (co je hotové, hash, otevřené body, kde přesně pokračovat) a STOP na dogfooding.
- Tenhle soubor se nepřepisuje. Změna plánu = nový přírůstkový soubor `CHEMOMAT_<TÉMA>_PLAN.md`, který říká, co z tohoto plánu nahrazuje.
- Když plán něco neříká: zvol nejjednodušší variantu, která neporušuje ústavu (§2), a zapiš ji do `HANDOFF.md` pod „Rozhodnuto bez plánu“.
- Chemii nevymýšlej. Reakce, která není v §8 nebo neprojde validátorem (§11), do hry nepatří.

## 1. Co stavíme

| Pilíř | Co v něm dítě dělá | Co si odnese |
|---|---|---|
| **FABRIKA** | těží suroviny, vede je pásy a potrubím do strojů, vyrábí látky pro zakázky | odkud se látky berou; v jakém poměru reagují; že nic nemizí (vedlejší produkty) |
| **LAB** | na stole s opravdovými pomůckami míchá, zahřívá, filtruje; pokusy z katalogu i volně | pozorování, postup, bezpečnost, předpověď a její ověření |
| **LEXIKON KOUZEL** | sbírá karty látek, reakcí, postupů a prvků; každá vede zpět do LABu nebo Fabriky | proč se to děje, jak se to zapisuje, kde to potká v životě |

Žánr sedí na látku: průmyslová chemie *je* výrobní řetězec (surovina → meziprodukt → produkt → odpad). Nic se nemusí přibarvovat.

Tři části jsou tři záložky jedné appky a sdílejí jeden stav (Sklad, objevy, sbírka). LAB je hratelný kdykoli a samostatně.

## 2. Ústava

Pravidla, která mají přednost před vším ostatním v plánu.

- **U1 — Chemie je pravdivá.** Každá reakce je vyčíslená a prochází validátorem. Zjednodušení jsou dovolená (souhrnná rovnice místo tří kroků), ale karta v Lexikonu je přizná.
- **U2 — Jeden zdroj pravdy.** Reakce existuje v datech jednou. LAB, Fabrika i Lexikon čtou tentýž záznam. Kód neobsahuje žádnou chemii natvrdo.
- **U3 — Co není v datech, nestane se.** Neznámá kombinace = „nic se nestalo“ + vysvětlení. Žádné vymyšlené výbuchy pro efekt.
- **U4 — Bezpečnost má tři štítky** (§6.8): `home_ok` (Zkus doma s dospělým), `school` (Jen ve škole), `game_only` (Jen ve hře). Bez štítku se obsah nevydá. Zakázaná témata jsou v §8.5.
- **U5 — Dítě není produkt.** Žádné reklamy, žádný tracking, žádná analytická SDK, žádná prémiová měna, žádné časovače nutící k návratu, žádné notifikace typu „vrať se“. Nákup jen za rodičovskou bránou.
- **U6 — Grind odemyká, nebrzdí.** Fabrika odemyká *přístup* k látce v LABu, ne její množství. V LABu se nikdy nečeká na dobití zásob. (Poučení z ChemCrafteru, §19.)
- **U7 — Offline a lokálně.** Appka nedělá jediný síťový požadavek kromě nákupu v obchodě. Žádný účet.
- **U8 — Efekt se odvozuje z chemie.** Bubliny jsou proto, že vzniká plyn; sraženina proto, že produkt je nerozpustný. Ručně se přidává jen to, co odvodit nejde (barva plamene, štěknutí, vůně).

## 3. Pro koho

Hlavní cílovka: **8–13 let**. Mladší dítě může hrát LAB na úrovni zápisu 0. Appka neobsahuje nic, co by vyžadovalo čtení k dokončení pokusu na úrovni 0–1 (ikony, maskot ukazuje, namluvené hlášky).

**Úroveň zápisu** — jedno nastavení, které mění vykreslení všech rovnic v LABu, Fabrice i Lexikonu:

| Úroveň | Název | Jak vypadá „vodík + kyslík“ | Pro koho |
|---|---|---|---|
| 0 | Obrázky | ikona lahve + ikona lahve → ikona kapky | předčtenáři |
| 1 | Slova | vodík + kyslík → voda | 7–10 |
| 2 | Vzorce | H₂ + O₂ → H₂O (poměry jako počet ikon) | 10–12 |
| 3 | Rovnice | 2 H₂ + O₂ → 2 H₂O, molární hmotnosti, slovo „mol“ | 12+ |

Default je úroveň 1; přepíná se v nastavení a nabídne se zvýšení po dokončení kapitoly.

## 4. Smyčka hry

```
        suroviny                    vzorek ≥ 10 balíčků
   ┌──────────────┐   výroba   ┌─────────┐  odemkne látku   ┌───────┐
   │   FABRIKA    │───────────▶│  SKLAD  │─────────────────▶│  LAB  │
   └──────────────┘            └─────────┘                  └───────┘
          ▲   ▲                     │                           │
          │   │ plánek stroje       │ zakázky → mince,          │ objev reakce
          │   └─────────────────────┼───────────────────────────┤
          │                         ▼                           ▼
          │  „Vyrob ve velkém“  ┌──────────────────────────────────┐
          └─────────────────────│         LEXIKON KOUZEL           │
                                │ karta se odemkne objevem/výrobou │
              „Vyzkoušej“ ─────▶│ a odkazuje do LABu i do Fabriky  │
                                └──────────────────────────────────┘
```

Pravidlo střídání: **Fabrika odemyká látky pro LAB, LAB odemyká plánky pro Fabriku.** Dítě spálí v LABu síru, objeví oxid siřičitý, dostane plánek na spalování síry ve velkém; Fabrika pak dodá SO₂, se kterým jde v LABu dál. Tak se pracuje i doopravdy: zkumavka → poloprovoz → výroba.

## 5. FABRIKA

Mindustry-lite: malé mapy, žádní nepřátelé, důraz na čitelnost toků.

### 5.1 Mapa a simulace

- Čtvercová mřížka. Mapa kapitoly 1 má 32×32 dlaždic, pozdější až 64×64. Velikost je daná mapou, nemění se.
- Typy dlaždic: půda, voda, skála (nezastavitelná), ložisko (nese `substance`).
- Simulace běží 10 ticků/s, vykreslení se interpoluje. `FactoryState.step()` je deterministická: žádný čas systému, náhoda jen ze seedovaného generátoru uloženého ve stavu.
- **Jednotka je „balíček“** = 1 mol dané látky. Jeden kus na pásu = 1 balíček. Slovo „mol“ se ukáže až na úrovni zápisu 3; do té doby „balíček = stejný počet částic“.

### 5.2 Suroviny (to, co nejde vyrobit)

| Surovina | Odkud | Dává | Kapitola |
|---|---|---|---|
| vzduch | Sběrač vzduchu kdekoli | N₂, O₂ (zjednodušeně 4 : 1) | K1 |
| mořská voda | Pumpa na vodě | H₂O, NaCl | K1 |
| vápenec | ložisko | CaCO₃ | K2 |
| uhlí | ložisko | C | K2 |
| síra | ložisko | S | K3 |
| hematit | ložisko | Fe₂O₃ | K4 |
| malachit | ložisko | Cu₂CO₃(OH)₂ | K4 |
| bauxit | ložisko | Al₂O₃ | K4 |
| písek | ložisko | SiO₂ | K5 |
| cukrová řepa, olejniny | Farma | sacharóza, tuk | K7 |
| zemní plyn, ropa | ložisko | CH₄, směs uhlovodíků | K6, K8 |

### 5.3 Logistika

- **Pás** (1×1, směr N/E/S/W): pevné látky. 4 sloty na dlaždici, posun o slot každých 5 ticků → nejvýš 2 balíčky/s.
- **Potrubí** (1×1, směrové): kapaliny a plyny. Kapacita 8 balíčků, průtok nejvýš 2 balíčky/s. Nese vždy jen jednu látku; jinou přijme, až je prázdné. Pokus připojit jinou látku ukáže červený vykřičník (nic se nesmíchá, nic nevybuchne).
- **Rozbočka** (střídá výstupy), **Slučovač**, **Třídič** (propustí jen zvolenou látku), **Most** (přeskočí až 3 dlaždice), **Nádrž** (200 balíčků).
- **Sklad** (3×3, jeden na mapě): neomezená kapacita; sem se odevzdává. Má i výdejní port, aby šly produkty vracet do výroby.

### 5.4 Stroje

Každý stroj odpovídá skutečné jednotkové operaci a má kartu v Lexikonu. Stroj má pevný počet vstupních a výstupních portů (hrdel) — tolik, kolik chce jeho nejsložitější recept — a ty se otáčejí s ním. Zvolený recept přiřadí portům látky a zobrazí je na nich ikonou. Druh portu se řídí látkou: pevná jde na pás, kapalina a plyn do potrubí. Nevyužité porty jsou zaslepené.

| Stroj | Rozměr | Co dělá | Skutečný protějšek | Od |
|---|---|---|---|---|
| Vrták | 2×2 na ložisku | těží pevnou surovinu | důl, lom | K1 |
| Pumpa | 1×1 na vodě | čerpá | čerpací stanice | K1 |
| Sběrač vzduchu | 2×2 | nasává vzduch | kompresor | K1 |
| Odparka | 2×2 | mořská voda → sůl + voda | solivar | K1 |
| Dělička vzduchu | 2×3 | vzduch → dusík + kyslík | kryogenní destilace | K1 |
| Elektrolyzér | 2×2 | rozklad proudem | elektrolýza | K1 |
| Pec | 2×2 | hoření a žíhání | rotační pec, spalovna | K2 |
| Míchaný reaktor | 2×2 | reakce v kapalině | reaktor s míchadlem | K2 |
| Kotel | 2×2 | uhlí nebo zemní plyn + kyslík → energie + spaliny | elektrárna | K2 |
| Katalytický reaktor | 3×3 | reakce plynů na katalyzátoru (slot) | kontaktní věž | K3 |
| Absorbér | 2×2 | plyn do kapaliny | absorpční věž | K3 |
| Krystalizátor | 2×2 | roztok → krystaly | krystalizátor | K3 |
| Pračka plynů | 2×2 | čistí odplyn | odsíření | K3 |
| Vysoká pec | 3×3 | ruda + koks → kov | vysoká pec | K4 |
| Sklárna | 3×3 | sklo → laboratorní sklo | sklářská pec | K5 |
| Solvayova věž | 3×3 | sůl + vápenec → soda | Solvayův způsob | K5 |
| Farma | 2×2 na půdě | pěstuje řepu a olejniny | pole | K7 |
| Fermentor | 2×2 | kvašení | kvasná káď | K7 |
| Destilační kolona | 2×3 | dělení kapalin podle varu | rektifikace | K7 |
| Polymerační reaktor | 2×2 | malé molekuly → řetězec | polymerace | K8 |
| Solární panel | 2×2 | energie bez paliva | fotovoltaika | K1 |
| Palivový článek | 2×2 | vodík + kyslík → energie + voda | palivový článek | K10 |
| Komín / Výpusť | 1×1 | cokoli pustí ven (eko −) | komín | K1 |

Stav stroje je vidět barvou kontrolky: zelená běží, žlutá čeká na vstup, červená má plný výstup, šedá nemá energii. Vnitřní zásobník: 2 dávky receptu na vstupu, 2 na výstupu.

### 5.5 Recepty a stechiometrie

Recept ve Fabrice = záznam reakce z dat (§10) + stroj + doba cyklu. Výchozí cyklus je 20 ticků.

**Poměry jsou skutečné.** `2 H₂ + O₂ → 2 H₂O` spotřebuje za cyklus 2 balíčky vodíku a 1 kyslíku a vydá 2 balíčky vody. Kdo přivede kyslíku dvakrát víc, uvidí, že se hromadí. Tím se dítě učí vyčíslování, aniž by vidělo jediné číslo; na úrovni 3 se čísla ukážou.

### 5.6 Podmínky, katalyzátory, energie

- Podmínky reakce (žár, tlak, proud, katalyzátor) musí stroj umět. Validátor hlídá, že každý recept běží jen ve stroji s potřebnými schopnostmi.
- **Katalyzátor** je předmět ve slotu stroje. Nespotřebovává se. Bez něj reakce neběží a stroj ukáže prázdný slot s nápovědou. (V₂O₅ pro SO₃, železo pro čpavek, platina pro kyselinu dusičnou, nikl pro methan.)
- **Energie** je jedna globální bilance mapy, bez drátů: výroba − spotřeba. Při nedostatku zpomalí všechny stroje stejným poměrem. Exotermní výrobny (spalování síry) energii vracejí — jako ve skutečných závodech.

### 5.7 Vedlejší produkty a eko-skóre

- Každý výstup musí někam téct. Plný výstup zastaví stroj.
- Tři možnosti: využít v jiné výrobě (nejlepší), prodat do Skladu, vypustit Komínem.
- Vypouštění snižuje **eko-skóre** mapy. Je to vidět: SO₂ → kyselý déšť a žloutnoucí stromy, CO₂ → opar. Nikdy to není prohra; čistá výroba dává bonus k odměně a medaili „čistá linka“.
- Pračka plynů mění problém v produkt: odsíření dává sádrovec, ze kterého je sádra.

### 5.8 Sklad a Portfolio

- **Sklad**: seznam látek s množstvím. Látka, které je poprvé ≥ 10 balíčků, se natrvalo objeví na polici v LABu.
- **Portfolio**: každý produkt má medaile bronz/stříbro/zlato za 10/100/1000 vyrobených balíčků a zvláštní medaile „čistá linka“ (nic do komína) a „bez plýtvání“ (žádný stroj dlouhodobě červený).

### 5.9 Zakázky

Zadavatelé z města chtějí produkty; odměnou jsou mince a odemčení strojů, ložisek a kapitol. Mince platí stavbu. Jiná měna neexistuje.

Zakázky K1–K2 (pro M3; čísla jsou výchozí, ladí se dogfoodingem):

| # | Zadavatel | Chce | Balíčků | Mince | Odemkne |
|---|---|---|---|---|---|
| 1 | kuchařka | sůl | 20 | 100 | Sběrač vzduchu |
| 2 | akvaristka | destilovaná voda | 30 | 120 | Dělička vzduchu |
| 3 | svářeč | kyslík | 40 | 200 | Elektrolyzér |
| 4 | zmrzlinář | dusík | 40 | 200 | Nádrž, Třídič |
| 5 | meteoroložka | vodík do balónu | 30 | 250 | K2: ložisko uhlí, Pec, Kotel |
| 6 | limonádník | oxid uhličitý | 60 | 300 | ložisko vápence |
| 7 | zedník | pálené vápno | 50 | 350 | Míchaný reaktor |
| 8 | natěračka | hašené vápno | 50 | 400 | Most |
| 9 | nemocnice | kyslík | 200 | 600 | větší pozemek |
| 10 | hasiči | oxid uhličitý | 150 | 600 | K3 |

Na startu jsou k dispozici: Pumpa, Odparka, Solární panel, Pás, Potrubí, Rozbočka, Slučovač, Sklad, Komín.

### 5.10 Nekonečno

Po příběhových kapitolách:
- **Generované zakázky**: rostoucí množství, kombinace produktů, „zelené“ zakázky (limit na vypouštění), zakázky na rychlost. Generují se lokálně ze seedu.
- **Nové mapy (biomy)** s jinou sadou surovin: pobřeží, sopka (síra), deštný les (kaučuk, barviva), Mars (CO₂ atmosféra, led → Sabatierova reakce). Každý biom přináší nové reakce, karty a pokusy.
- **Nová fabrika**: začít mapu znovu s trvalým bonusem; Lexikon, LAB a Portfolio zůstávají.

### 5.11 Výroba při zavřené appce

Při návratu se dopočte nejvýš 2 hodiny výroby z naměřených ustálených průtoků (ne přehráním simulace). Žádné notifikace.

### 5.12 Ovládání

- Na šířku. Jeden prst posouvá, dva zoomují.
- Režim stavby: vybrat stroj z lišty, ťuknout na mřížku. Pás a potrubí se kreslí tahem prstu; směr je směr tahu.
- Ťuknutí na stroj: výběr receptu (dlaždice s rovnicí na aktuální úrovni zápisu), otočení, zbourání (vrátí plnou cenu).
- Tlačítko „Co kam teče“: ztmaví mapu a rozsvítí toky barvou látky.
- Dotykové cíle nejméně 48 dp; při oddálení se stavět nedá, jen prohlížet.

### 5.13 Co ve Fabrice není

Nepřátelé a obrana, dráty, logické obvody, vlaky, roboti, multiplayer. Kdyby se to mělo změnit, je to přírůstkový plán.

## 6. LAB

### 6.1 Scéna

Stůl na šířku. Nahoře **police** se zásobními lahvemi (dvě skříňky: Kuchyňská police od začátku, Školní skříňka se plní ze Skladu). Dole **šuplík** s pomůckami. Vpravo **digestoř** (zóna, kam patří pokusy s plynem), vlevo **umyvadlo** (vylít, umýt, uklidit stůl). Maskot stojí u stolu a komentuje.

Dva režimy: **Katalog pokusů** (vedené úlohy s kroky) a **Volný stůl** (cokoli s čímkoli z police).

### 6.2 Pomůcky

| Pomůcka | Gesto | Co umí | Od |
|---|---|---|---|
| ochranné brýle | ťuknout na začátku | bez nich se láhve neotevřou (rituál) | M1 |
| kádinka, Erlenmeyerova baňka | táhnout, naklonit nad jinou nádobu | nádoba; nalévání | M1 |
| zkumavka + stojan | táhnout; zatřepat prstem | malá nádoba; protřepání | M1 |
| lžička | nabrat z lahve, vysypat | 1 dávka pevné látky | M1 |
| kapátko | ťuk na zdroj, ťuk na cíl | 1 kapka = 0,1 dávky | M1 |
| skleněná tyčinka | kroužit v nádobě | míchání (urychlí rozpouštění) | M1 |
| kahan | ťuknutím zapálit, 3 stupně | ohřev; plamen pro zkoušky | M1 |
| špejle | zapálit o kahan, přiblížit k ústí | zkouška plynů | M1 |
| trojnožka se síťkou, odpařovací miska | postavit nad kahan | ohřev nádoby, odpaření | M2 |
| kleště, kelímek | držet pevnou látku v plameni | žíhání, hoření kovů | M2 |
| balónek | nasadit na baňku | jímání plynu | M2 |
| přesýpací hodiny | ťuknout | zrychlí čas ×10 pro pomalé reakce | M2 |
| teploměr | ponořit | ukáže teplotu | M4 |
| indikátorový papírek | namočit | barva podle pH se stupnicí | M4 |
| nálevka + filtrační papír | nasadit na baňku, lít skrz | oddělí sraženinu | M5 |
| byreta | kohoutek po kapkách | titrace | M5 (po Sklárně) |
| destilační aparatura | sestavit ze tří dílů | destilace | M5 (po Sklárně) |
| Hofmannův přístroj | zapnout proud | elektrolýza vody, plyny ve dvou ramenech | M5 (po Sklárně) |

Zkouška plynů špejlí: doutnající špejle v kyslíku vzplane; hořící u vodíku štěkne; v oxidu uhličitém zhasne.

### 6.3 Model nádoby

`Vessel` v `chem_core`: kapacita v ml, obsah jako mapa látka → množství (v dávkách), teplota, otevřená/uzavřená/s balónkem.

- 1 dávka kapaliny = 10 ml; pevné látky objem nepřidávají. Hladina se kreslí z objemu.
- Dávka z lahve nese vždy 1 díl účinné látky; ředění se vyjadřuje množstvím vody v dávce. Poměry dávek tak vycházejí stejně jako koeficienty v rovnici.
- Zásoby v LABu jsou neomezené (U6), ale **poměry platí**: 1 dávka zinku + 1 dávka kyseliny chlorovodíkové → půlka zinku zbyde. Limitující látka je vidět.
- Teplota: kahan přidává 5/10/20 °C za sekundu podle stupně až do varu rozpouštědla; reakce přidá nebo ubere své teplo; nádoba se exponenciálně vrací k 20 °C. Teplotní prahy podmínek: `room` (vždy), `warm` ≥ 40 °C, `hot` ≥ 80 °C, `flame` (látka přímo v plameni).
- Plynný produkt z otevřené nádoby uniká (bubliny + obláček), v uzavřené nebo s balónkem zůstává.

### 6.4 Jak se rozhoduje, co se stane

`ReactionEngine.step(vessel, dt)`:

```
pro každou reakci r, jejíž všechny výchozí látky v nádobě jsou (podle priority):
  pokud nejsou splněné podmínky r (teplota, katalyzátor, zapálení, prostředí) → přeskoč
  rozsah = min přes výchozí látky (množství / koeficient)      // limitující látka
  krok   = min(rozsah, rychlost(r) · dt)
  uber výchozí látky, přidej produkty podle koeficientů
  teplota += teplo(r) · krok
  vyšli odvozené a ruční efekty (§6.5)
  při prvním proběhnutí vyšli událost Objev(r.id)
```

Rychlosti: `instant`, `fast` (2 s), `medium` (6 s), `slow` (20 s).

Reakce pocházejí ze dvou zdrojů:

**A) Ruční reakce** — seznam v §8.3. V M1 jediný zdroj.

**B) Rodiny pravidel** — obecná pravidla, která z tabulek odvodí reakci pro libovolnou dvojici. Výsledek musí být vyčíslený (hlídá test nad všemi kombinacemi). Zavádějí se postupně:

| Rodina | Pravidlo | Tabulka | Od |
|---|---|---|---|
| neutralizace | kyselina + hydroxid → sůl + voda | ionty látek | M4 |
| uhličitan + kyselina | → sůl + CO₂ + voda | ionty látek | M4 |
| indikátory | barva podle stupně pH | 7 stupňů × indikátor | M1 |
| srážení | dva roztoky → nerozpustná sůl vypadne | rozpustnost kationt × aniont | M5 |
| kov + kyselina | kov před vodíkem → sůl + H₂ | řada reaktivity | M5 |
| vytěsňování | méně ušlechtilý kov vytěsní ušlechtilejší z roztoku | řada reaktivity | M5 |
| plamenové zkoušky | sůl kovu v plameni → barva | kov → barva | M5 |
| hoření organiky | CₓHᵧO_z + O₂ → CO₂ + H₂O | vzorec | M6 |

Řada reaktivity: K, Na, Ca, Mg, Al, Zn, Fe, Sn, Pb, **H**, Cu, Ag, Au.
Barvy plamene: Li karmínová, Na žlutá, K fialová, Ca cihlově červená, Sr červená, Ba zelená, Cu modrozelená.

**Model pH (v1):** sedm stupňů (1, 3, 5, 7, 9, 11, 13). Každá látka má `acid_eq` (počet H⁺ na díl, záporné číslo = OH⁻) a `strength` (`strong`/`weak`); slabé mají navíc `ph_step` — stupeň, který dají samy v lahvové koncentraci (ocet 3, sodovka 5, jedlá soda 9, mýdlová voda 11).

```
c = součet acid_eq silných látek / počet dávek vody      // kladné = kyselé
|c| ≥ 0,5        → stupeň 1 (kyselé) nebo 13 (zásadité)
0,05 ≤ |c| < 0,5 → 3 nebo 11
0 < |c| < 0,05   → 5 nebo 9
c = 0            → ph_step slabé látky, které je v nádobě nejvíc; žádná slabá → 7
```

| Indikátor | 1 | 3 | 5 | 7 | 9 | 11 | 13 |
|---|---|---|---|---|---|---|---|
| červené zelí | červená | růžová | fialová | modrofialová | modrozelená | zelená | žlutá |
| lakmus | červená | červená | červená | fialová | modrá | modrá | modrá |
| fenolftalein | bez barvy | bez barvy | bez barvy | bez barvy | světle růžová | růžovofialová | růžovofialová |
| univerzální | červená | oranžová | žlutá | zelená | modrozelená | modrá | fialová |

**„Nic se nestalo“** je plnohodnotný výsledek (U3). Maskot řekne proč, pokud na to data mají vysvětlení (`non_reactions`, např. měď + kyselina chlorovodíková: „měď je ušlechtilý kov, vodík z kyseliny nevytlačí“), jinak obecnou hlášku a nápovědu, co zkusit.

### 6.5 Efekty

Odvozené automaticky z chemie (U8):

| Co se v nádobě stalo | Efekt |
|---|---|
| vznikl plyn v kapalině | bubliny (hustota podle rychlosti) + obláček v barvě plynu |
| plyn + saponát v nádobě | pěna, která stoupá a může přetéct |
| vznikla nerozpustná pevná látka | sraženina v barvě látky, pomalu sedá |
| změnily se rozpuštěné barevné látky | plynulý přechod barvy kapaliny |
| reakce uvolnila teplo | chvění vzduchu nad nádobou, od 60 °C pára, sklo zčervená od 300 °C |
| reakce teplo spotřebovala | orosení až námraza na skle |
| pevná látka reaguje nebo se rozpouští | kousky se zmenšují |
| kapalina dosáhla varu | var ode dna, pára, ubývá objem |
| odpařeno do sucha | krystaly v barvě látky |

Ruční efekty (pole `fx` u reakce): `flame{color,size}`, `sparks`, `bang{size}` (záblesk, otřes obrazovky, zvuk), `glow`, `smoke{color}`, `scent{icon}` (vůně jako ikona), `sound{id}`.

Technicky: kapalina je vlastní vykreslení oříznuté tvarem skla (vlnící se hladina, vrstvy), částice přes částicový systém Flame. Strop 1500 částic na scénu.

### 6.6 Katalog pokusů

Pokus = příprava stolu + kroky + podmínka úspěchu + odměna. Kroky se odškrtávají samy podle událostí z enginu. Obtížnost ★ až ★★★★★. Seznam pro M1–M2 je v §8.4.

Tlačítko **Vyzkoušej** na kartě v Lexikonu otevře LAB s připraveným pokusem. Chybí-li látka nebo pomůcka, karta řekne, kde ji získat (zakázka, stroj, Sklárna).

### 6.7 Předpověď a Deník

- Před posledním krokem pokusu se maskot zeptá **„Co myslíš, že se stane?“** — tři obrázkové možnosti. Správný tip dává hvězdu navíc; špatný nic nebere.
- **Laboratorní deník** se plní sám: datum, pokus, co bylo smícháno, co bylo vidět, rovnice na aktuální úrovni zápisu, předpověď vs. výsledek. Dítě může přidat vlastní kresbu. Vše jen v zařízení.

### 6.8 Bezpečnost jako součást hry

- Lahve nesou skutečné výstražné symboly (GHS). Lexikon má ke každému symbolu kartu.
- Bez brýlí se nezačíná. Pokusy s dráždivým plynem patří do digestoře; mimo ni maskot pokus zastaví a vysvětlí.
- **Alarm**: nebezpečné kombinace (např. chlornanové bělidlo + kyselina → chlor) spustí odsávání, pokus skončí a odemkne se karta typu Varování: „Proto se doma nikdy nemíchají čisticí prostředky.“ Alarm není odměna: žádné hvězdy, žádný plánek.
- Štítek `home_ok` má jen pokus z kuchyňských surovin, který schválila odborná kontrola (§16). Karta pak nabídne **Zkus doma s dospělým** se seznamem věcí z kuchyně.

### 6.9 Velká show

Vybrané pokusy mají verzi XXL (obří sloní pasta přes celý stůl). Ta jediná spotřebovává zásoby ze Skladu — je to výkladní skříň pro to, co Fabrika vyrobila.

## 7. LEXIKON KOUZEL

Rámec: chemie je kouzlo, které opravdu funguje — a tady je napsáno jak.

### 7.1 Typy karet

| Typ | Příklad | Odemkne se |
|---|---|---|
| Prvek | vodík | prvním získáním prvku (ve sloučenině / čistého — dva stavy) |
| Látka | modrá skalice | prvním vzorkem ve Skladu nebo vznikem v LABu |
| Kouzlo (reakce) | Štěkající vodík | objevem v LABu |
| Postup | filtrace, destilace, krystalizace, titrace | prvním provedením |
| Pomůcka | Erlenmeyerova baňka | získáním |
| Stroj | Elektrolyzér — jak vypadá opravdový | postavením |
| Pojem | atom, molekula, ion, pH, katalyzátor, mol | průběžně podle kapitol |
| Osobnost | Heyrovský, Wichterle, Curie-Skłodowska, Mendělejev, Lavoisier | dokončením kapitoly |
| Varování | proč nemíchat čističe | alarmem |

### 7.2 Karta Kouzla

1. Dětské jméno („Štěkající vodík“) a odborný název.
2. Rovnice na aktuální úrovni zápisu.
3. **Co uvidíš** — krátká animace efektu z LABu.
4. **Proč se to děje** — tři hloubky textu: Kouzelník (2 věty), Učeň (odstavec), Mistr (se vzorci a pojmy).
5. **Kde to potkáš** — skutečné použití.
6. **Bezpečnost** — symboly + štítek.
7. **Budeš potřebovat** — látky a pomůcky s odznakem mám/nemám.
8. Tlačítka: **Vyzkoušej** (LAB), **Vyrob ve velkém** (plánek ve Fabrice, existuje-li), **Zkus doma s dospělým** (jen `home_ok`).
9. Související karty.

### 7.3 Odemykání

Neodemčená karta je silueta s nápovědou, která neprozradí řešení („Zkus smíchat něco kyselého s něčím, co šumí“). Lexikon ukazuje procenta sbírky po typech a kapitolách.

### 7.4 Periodická tabulka

Sbírka prvků je periodická tabulka. Prvek se rozsvítí napůl, když ho dítě poprvé drží ve sloučenině, a naplno, když ho získá čistý. Ťuknutí otevře kartu prvku se seznamem látek, kde už ho dítě potkalo.

## 8. Obsah

### 8.1 Kapitoly

| K | Název | Fabrika | LAB |
|---|---|---|---|
| K1 | Voda, vzduch, sůl | dělení směsí, elektrolýza vody | kuchyňské pokusy, zkouška plynů špejlí |
| K2 | Oheň | hoření, oxidy, pálení a hašení vápna | hoření kovů, vápenná voda |
| K3 | Kyselé a zásadité | kyselina sírová a chlorovodíková, hydroxid sodný, modrá skalice, odsíření | neutralizace, indikátory, krystaly |
| K4 | Kovy | železo, měď, hliník | vytěsňování kovů, plamenové zkoušky |
| K5 | Sklo a soda | soda, sklo, laboratorní sklo | byreta, destilace, Hofmannův přístroj |
| K6 | Dusík pro pole | čpavek, kyselina dusičná, hnojiva, vodík ze zemního plynu | bílý dým, srážení |
| K7 | Ze života | cukr, kvašení, líh, ocet, estery, mýdlo | vůně, mýdlo, škrob |
| K8 | Ropa a plasty | destilace ropy, krakování, polyethylen, recyklace | vlastnosti plastů |
| K9 | Lékárna a barvy | aspirin, barviva | — doplní přírůstkový plán |
| K10 | Energie a vesmír | vodíkový článek, Sabatierova reakce na Marsu | — doplní přírůstkový plán |

Tento plán detailně pokrývá K1–K3, obsahově K4–K8; K9–K10 jsou výhled.

### 8.2 Látky, lahve, materiály

Tři druhy záznamů:
- **Látka** (`substance`): čistá látka se vzorcem. Vše, co vystupuje v rovnicích.
- **Láhev** (`reagent`): to, co stojí na polici — směs látek v daném poměru na dávku (ocet = kyselina octová + voda).
- **Materiál** (`material`): směs bez jednoho vzorce (vzduch, ropa, droždí, saponát). V rovnicích typu `reaction` vystupovat nesmí, jen v `process` nebo jako katalyzátor.

**Kuchyňská police (od začátku):** voda · ocet (kyselina octová 8 %) · jedlá soda `NaHCO3` · sůl `NaCl` · cukr `C12H22O11` · hroznový cukr `C6H12O6` · citronová šťáva (kyselina citronová) · výluh z červeného zelí (indikátor) · droždí (materiál, katalyzátor) · peroxid vodíku 3 % · saponát (materiál) · vaječná skořápka `CaCO3` · škrob (materiál) · jodová tinktura · mýdlová voda · sodovka (`CO2` ve vodě).

**Školní skříňka (plní se ze Skladu; v M1–M3 odemčená napevno):** kyselina chlorovodíková zředěná `HCl` · hydroxid sodný roztok `NaOH` · zinek `Zn` · hořčík `Mg` · železný hřebík a ocelová vata `Fe` · měď `Cu` · modrá skalice `CuSO4.5H2O` · fenolftalein, lakmus, univerzální indikátor · vápenná voda `Ca(OH)2` · síra `S` · uhlík `C` · malachit `Cu2CO3(OH)2` · líh `C2H5OH` · burel `MnO2` · později: sodík `Na`, čpavková voda `NH3`, dusičnan stříbrný `AgNO3`, jodid draselný `KI`, dusičnan olovnatý `Pb(NO3)2`, kyselina sírová zředěná a koncentrovaná `H2SO4`, chlornanové bělidlo `NaClO`, olej (tuk) `C57H110O6`.

**Produkty a meziprodukty** (vznikají reakcemi): `H2 O2 N2 CO2 CO SO2 SO3 Cl2 NH3 CH4` · `H2O H2O2 H2CO3 HCl H2SO4 HNO3 CH3COOH` · `NaOH Ca(OH)2 Cu(OH)2` · `CaO MgO CuO Fe2O3 Fe3O4 Al2O3 SiO2` · `NaCl CaCl2 ZnCl2 MgCl2 NH4Cl AgCl` · `CuSO4 FeSO4 Na2SO4 CaSO4.2H2O (NH4)2SO4` · `Na2CO3 NaHCO3 CaCO3` · `NaNO3 KNO3 PbI2 NaClO` · `CH3COONa Ca(CH3COO)2` · `Fe Cu Al` · `C2H5OH CH3COOC2H5 C3H8O3 C18H35NaO2 CO(NH2)2` · sklo `Na2O.CaO.6SiO2`.

Katalyzátory jako předměty: `V2O5`, železo, platina, nikl, `MnO2`, droždí.

Id látky je vzorec malými písmeny, závorky a tečky jako podtržítko (`h2so4`, `ca_oh_2`, `cuso4_5h2o`).

Ke každé látce validátor vyžaduje: český a anglický název, dětské jméno (je-li), skupenství při 20 °C, barvu, rozpustnost ve vodě (`yes`/`no`/`reacts`), ionty v roztoku (je-li sůl, kyselina nebo hydroxid), `acid_eq`, `strength` a u slabých `ph_step`, výstražné symboly, štítek bezpečnosti. Hodnoty se přebírají z PubChem a bezpečnostních listů, ne z hlavy; zdroj se zapisuje do pole `source` (licenci přebíraných dat ověřit).

### 8.3 Reakce

Všech 59 rovnic prošlo strojovou kontrolou počtu atomů (stejný test dělá validátor v §11). Hydráty se v datech píší s tečkou. „Co je vidět“ uvádí jen to, co se nedá odvodit podle §6.5.

| id | Rovnice | Podmínky | Co je vidět navíc | Fabrika | Štítek |
|---|---|---|---|---|---|
| `rx.soda_ocet` | NaHCO3 + CH3COOH → CH3COONa + H2O + CO2 | ve vodě, `fast` | — | — | home_ok |
| `rx.skorapka_ocet` | CaCO3 + 2 CH3COOH → Ca(CH3COO)2 + H2O + CO2 | ve vodě, `slow` | — | — | home_ok |
| `rx.peroxid_rozklad` | 2 H2O2 → 2 H2O + O2 | katalyzátor droždí nebo MnO2, `medium` | hřeje | — | home_ok (jen 3 %) |
| `rx.kvaseni` | C6H12O6 → 2 C2H5OH + 2 CO2 | droždí, `warm`, `slow` | — | Fermentor | home_ok |
| `rx.neutralizace_hcl_naoh` | HCl + NaOH → NaCl + H2O | ve vodě, `instant` | hřeje | — | school |
| `rx.zn_hcl` | Zn + 2 HCl → ZnCl2 + H2 | ve vodě, `medium` | — | — | school |
| `rx.mg_hcl` | Mg + 2 HCl → MgCl2 + H2 | ve vodě, `fast` | hřeje | — | school |
| `rx.h2_o2` | 2 H2 + O2 → 2 H2O | zapálení | `bang` malý, orosení | Palivový článek (K10) | school |
| `rx.caco3_hcl` | CaCO3 + 2 HCl → CaCl2 + H2O + CO2 | ve vodě, `fast` | — | — | school |
| `rx.fe_cuso4` | Fe + CuSO4 → FeSO4 + Cu | ve vodě, `slow` | měď se usadí na hřebíku | — | school |
| `rx.cuso4_naoh` | CuSO4 + 2 NaOH → Cu(OH)2 + Na2SO4 | ve vodě, `instant` | — | — | school |
| `rx.cuoh2_rozklad` | Cu(OH)2 → CuO + H2O | `hot` | — | — | school |
| `rx.skalice_dehydratace` | CuSO4.5H2O → CuSO4 + 5 H2O | `hot`; vratná, zpět s vodou hřeje | — | Krystalizátor (zpětný směr) | school |
| `rx.malachit_rozklad` | Cu2CO3(OH)2 → 2 CuO + CO2 + H2O | `hot` | — | Pec | school |
| `rx.mg_horeni` | 2 Mg + O2 → 2 MgO | `flame` | `flame` oslnivě bílý | — | school |
| `rx.c_horeni` | C + O2 → CO2 | `flame` | `glow` | Pec, Kotel | school |
| `rx.s_horeni` | S + O2 → SO2 | `flame`, digestoř | `flame` modrý | Pec | school |
| `rx.fe_horeni` | 3 Fe + 2 O2 → Fe3O4 | `flame`, ocelová vata | `sparks` | — | school |
| `rx.haseni_vapna` | CaO + H2O → Ca(OH)2 | `fast` | silně hřeje | Míchaný reaktor | game_only |
| `rx.vapenna_voda_co2` | Ca(OH)2 + CO2 → CaCO3 + H2O | ve vodě | — | — | school |
| `rx.co2_voda` | CO2 + H2O → H2CO3 | vratná | — | Absorbér (sodovka) | home_ok |
| `rx.na_voda` | 2 Na + 2 H2O → 2 NaOH + H2 | — | sodík běhá po hladině, `flame` žlutý | — | game_only |
| `rx.nh3_hcl` | NH3 + HCl → NH4Cl | plyny, digestoř | `smoke` bílý | — | game_only |
| `rx.agno3_nacl` | AgNO3 + NaCl → AgCl + NaNO3 | ve vodě, `instant` | — | — | school |
| `rx.pbi2` | Pb(NO3)2 + 2 KI → PbI2 + 2 KNO3 | ve vodě, `instant` | — | — | game_only |
| `rx.cukr_dehydratace` | C12H22O11 → 12 C + 11 H2O | koncentrovaná H2SO4, digestoř | černý sloup roste z kádinky | — | game_only |
| `rx.esterifikace` | CH3COOH + C2H5OH → CH3COOC2H5 + H2O | `warm`, katalyzátor H2SO4, vratná | `scent` ovoce | Míchaný reaktor | school |
| `rx.zmydelneni` | C57H110O6 + 3 NaOH → C3H8O3 + 3 C18H35NaO2 | `hot`, `slow` | směs zhoustne | Míchaný reaktor | school |
| `rx.ch4_horeni` | CH4 + 2 O2 → CO2 + 2 H2O | zapálení | `flame` modrý (plamen kahanu) | Kotel | school |
| `rx.lih_horeni` | C2H5OH + 3 O2 → 2 CO2 + 3 H2O | zapálení | `flame` bledý | — | school |
| `rx.chlornan_kyselina` | NaClO + 2 HCl → NaCl + H2O + Cl2 | ve vodě | **ALARM** | — | alarm |
| `rx.elektrolyza_vody` | 2 H2O → 2 H2 + O2 | proud | v Hofmannově přístroji dvakrát víc vodíku | Elektrolyzér | school |
| `rx.elektrolyza_solanky` | 2 NaCl + 2 H2O → 2 NaOH + Cl2 + H2 | proud, ve vodě | — | Elektrolyzér | game_only |
| `rx.paleni_vapna` | CaCO3 → CaO + CO2 | žár | — | Pec | game_only |
| `rx.kontakt` | 2 SO2 + O2 → 2 SO3 | `hot`, katalyzátor V2O5 | — | Katalytický reaktor | game_only |
| `rx.absorpce_so3` | SO3 + H2O → H2SO4 | — | — | Absorbér | game_only |
| `rx.synteza_hcl` | H2 + Cl2 → 2 HCl | zapálení | — | Pec, pak Absorbér | game_only |
| `rx.haber` | N2 + 3 H2 → 2 NH3 | `hot`, tlak, katalyzátor železo | — | Katalytický reaktor | game_only |
| `rx.ostwald` | NH3 + 2 O2 → HNO3 + H2O | katalyzátor platina; souhrn tří kroků | — | Katalytický reaktor | game_only |
| `rx.co_vyroba` | CO2 + C → 2 CO | žár | — | krok uvnitř vysoké pece (jen Lexikon) | game_only |
| `rx.vysoka_pec` | Fe2O3 + 3 CO → 2 Fe + 3 CO2 | žár | — | krok uvnitř vysoké pece (jen Lexikon) | game_only |
| `rx.vysoka_pec_souhrn` | 2 Fe2O3 + 3 C → 4 Fe + 3 CO2 | žár; souhrn | — | Vysoká pec | game_only |
| `rx.sklo` | Na2CO3 + CaCO3 + 6 SiO2 → Na2O.CaO.6SiO2 + 2 CO2 | žár; sklo má ve skutečnosti proměnlivé složení | — | Sklárna | game_only |
| `rx.solvay_souhrn` | 2 NaCl + CaCO3 → Na2CO3 + CaCl2 | souhrn; čpavek obíhá uvnitř věže | — | Solvayova věž | game_only |
| `rx.solvay_1` | NaCl + NH3 + CO2 + H2O → NaHCO3 + NH4Cl | — | — | krok (jen Lexikon) | game_only |
| `rx.solvay_2` | 2 NaHCO3 → Na2CO3 + H2O + CO2 | `hot` | v LABu: jedlá soda zahřátím | krok (jen Lexikon) | school |
| `rx.chlornan` | Cl2 + 2 NaOH → NaCl + NaClO + H2O | ve vodě, za studena | — | Míchaný reaktor | game_only |
| `rx.odsireni` | 2 CaCO3 + 2 SO2 + O2 + 4 H2O → 2 CaSO4.2H2O + 2 CO2 | — | — | Pračka plynů | game_only |
| `rx.hlinik` | 2 Al2O3 + 3 C → 4 Al + 3 CO2 | proud, tavenina | — | Elektrolyzér | game_only |
| `rx.med_redukce` | 2 CuO + C → 2 Cu + CO2 | žár | — | Pec | school |
| `rx.skalice_vyroba` | CuO + H2SO4 → CuSO4 + H2O | ve vodě, `warm` | — | Míchaný reaktor | school |
| `rx.siran_amonny` | 2 NH3 + H2SO4 → (NH4)2SO4 | ve vodě | — | Míchaný reaktor | game_only |
| `rx.mocovina` | CO2 + 2 NH3 → CO(NH2)2 + H2O | `hot`, tlak | — | Katalytický reaktor (bez katalyzátoru) | game_only |
| `rx.ocet_vyroba` | C2H5OH + O2 → CH3COOH + H2O | octové bakterie, `slow` | — | Fermentor | game_only |
| `rx.hydrolyza_sacharozy` | C12H22O11 + H2O → 2 C6H12O6 | `warm`; glukóza a fruktóza jsou v datech jedna látka | — | Míchaný reaktor | school |
| `rx.reforming` | CH4 + H2O → CO + 3 H2 | žár, katalyzátor nikl | — | Katalytický reaktor | game_only |
| `rx.shift` | CO + H2O → CO2 + H2 | `hot`, katalyzátor železo (zjednodušeno) | — | Katalytický reaktor | game_only |
| `rx.sabatier` | CO2 + 4 H2 → CH4 + 2 H2O | `hot`, katalyzátor nikl | — | Katalytický reaktor (Mars) | game_only |
| `rx.aspirin` | C7H6O3 + C4H6O3 → C9H8O4 + CH3COOH | `warm`; suroviny doplní plán K9 | — | Míchaný reaktor | game_only |

Štítky jsou výchozí a schválně opatrné; konečné určí odborná kontrola (§16).

**Procesy** (`process`, bez bilance atomů, s přiznaným zjednodušením):

| id | Co dělá | Poměr ve hře | Skutečnost na kartě |
|---|---|---|---|
| `pr.odparka` | mořská voda → sůl + voda | 10 → 1 + 9 | asi 35 g soli v litru |
| `pr.deleni_vzduchu` | vzduch → dusík + kyslík | 5 → 4 + 1 | 78 % a 21 %, zbytek hlavně argon |
| `pr.rozpousteni_hcl` | chlorovodík + voda → kyselina chlorovodíková | 1 + 1 → 1 láhev | rozpouštění, ne reakce |
| `pr.laboratorni_sklo` | sklo → sada laboratorního skla | 20 → 1 | tvarování |
| `pr.destilace_ropy` | ropa → plyn + benzín + nafta + asfalt | 10 → 2 + 3 + 3 + 2 | frakce podle teploty varu |
| `pr.krakovani` | benzín → ethen | 2 → 3 | štěpení dlouhých řetězců |
| `pr.polymerace` | ethen → polyethylen | 10 → 1 granulát | řetězec z tisíců jednotek |

**Zvláštní pravidla bez rovnice:** škrob + jod → modročerné zbarvení (zkouška, zapisuje se jako detekční pravidlo vedle indikátorů).

### 8.4 Pokusy pro M1 a M2

| # | ★ | Název | Jádro | Pomůcky | Štítek | Milník |
|---|---|---|---|---|---|---|
| 1 | 1 | Sopka | `rx.soda_ocet` + saponát | kádinka, lžička | home_ok | M1 |
| 2 | 1 | Šumivá skořápka | `rx.skorapka_ocet` | kádinka | home_ok | M1 |
| 3 | 1 | Duha z červeného zelí | indikátor + ocet, voda, jedlá soda, mýdlová voda (čtyři různé barvy) | 4 zkumavky, kapátko | home_ok | M1 |
| 4 | 1 | Sloní pasta | `rx.peroxid_rozklad` + saponát | baňka, lžička | home_ok | M1 |
| 5 | 1 | Modrý škrob | škrob + jod | zkumavka, kapátko | home_ok | M1 |
| 6 | 2 | Kouzelná růžová | hydroxid + fenolftalein, pak `rx.neutralizace_hcl_naoh` | kádinka, kapátko, tyčinka | school | M1 |
| 7 | 2 | Štěkající vodík | `rx.zn_hcl`, pak `rx.h2_o2` | zkumavka, kahan, špejle | school | M1 |
| 8 | 2 | Poměděný hřebík | `rx.fe_cuso4` | kádinka | school | M1 |
| 9 | 1 | Balónek z droždí | `rx.kvaseni` | baňka, balónek, hodiny | home_ok | M2 |
| 10 | 1 | Krystaly soli | rozpuštění a odpaření (postup) | kádinka, tyčinka, miska, trojnožka, kahan | home_ok | M2 |
| 11 | 2 | Modrá, bílá, modrá | `rx.skalice_dehydratace` tam a zpět | miska, trojnožka, kahan, kapátko | school | M2 |
| 12 | 2 | Oslnivý hořčík | `rx.mg_horeni` | kleště, kahan | school | M2 |

Pořadí odpovídá příběhu obsahu: **kuchyň → škola → průmysl**. První pokusy jsou přesně ty, které jde s dospělým zopakovat doma.

### 8.5 Zakázané a hlídané

- **Do hry vůbec:** výbušniny a pyrotechnické slože, drogy a jejich výroba, bojové látky, cílená výroba jedů. Ani jako pokus, ani jako recept, ani jako vtip. Validátor má seznam `forbidden.json` (vzorce a názvy) a obsah s nimi odmítne.
- **Jen jako Alarm a karta Varování:** směsi domácí chemie, které uvolňují jedovatý plyn.
- **Barvy ohňostroje:** jen plamenové zkoušky v kahanu. Žádné složení.
- **Hnojiva:** síran amonný a močovina.
- **`home_ok`:** jen kuchyňské suroviny, vždy s dospělým, bez otevřeného ohně, peroxid jen 3 %, nic žíravého.
- Texty psané modelem nesmí přidat množství ani postup pro skutečný svět mimo schválené `home_ok` návody.

## 9. Architektura

```
chemomat/
  packages/
    chem_core/      čistý Dart: vzorce, látky, reakce, bilance, Vessel, ReactionEngine, pH, FxEvent
    factory_core/   čistý Dart: mřížka, pásy, potrubí, stroje, energie, zakázky, dopočet výroby
    chem_content/   data (JSON), loader, validátor
  app/              Flutter + Flame: Fabrika, LAB, Lexikon, Sklad a Portfolio, Deník, Nastavení
  tools/            obsahové nástroje (Dart); Python jen pro práci s LLM
  CLAUDE.md
  HANDOFF.md
```

- Flutter + Flame v aktuálních stabilních verzích. Fabrika a LAB jsou scény Flame, Lexikon a nabídky jsou widgety. Stav appky drží Riverpod. `chem_core` a `factory_core` o Flutteru nevědí a testují se samostatně.
- Písmo z balíčku `cute_kid_fonts`.
- **Ukládání:** jeden verzovaný JSON (`schema: 1`) — pokrok, Sklad, objevy, mapy Fabriky, rozložení stolu, Deník, nastavení. Autosave po 30 s a při odchodu z appky; zápis přes dočasný soubor a přejmenování; drží se jedna záloha. Od první vydané verze povinné migrace schématu.
- **Navigace mezi částmi** interními odkazy: `lab/experiment/<id>`, `lexikon/card/<id>`, `factory/blueprint/<id>`.
- **Jazyky:** cs + en. Obsah v datech jako `{ "cs": …, "en": … }`, rozhraní v ARB.
- **Výkon** (Android střední třídy): 60 fps; Fabrika 64×64 s 300 stroji a 2000 kusy na pásech; LAB do 1500 částic.
- **Síť:** žádná knihovna pro síť kromě nákupu v obchodě.

## 10. Datová schémata

Rovnice se píše jednou, řetězcem s id látek; koeficienty a seznamy látek si loader odvodí.

```json
// substance
{ "id": "h2so4", "formula": "H2SO4",
  "names": { "cs": "kyselina sírová", "en": "sulfuric acid" },
  "state": "l", "color": "#F2F2EA", "soluble": "yes",
  "aq": { "cation": "H+", "anion": "SO4^2-", "n": [2, 1] },
  "acid_eq": 2, "strength": "strong",
  "hazards": ["GHS05"], "safety": "game_only",
  "source": "…", "reviewed": false }

// reagent (láhev na polici)
{ "id": "bottle.ocet", "names": { "cs": "ocet", "en": "vinegar" },
  "per_dose": { "ch3cooh": 1, "h2o": 4 }, "shelf": "kitchen" }

// reaction
{ "id": "rx.zn_hcl", "type": "reaction",
  "eq": "zn + 2 hcl -> zncl2 + h2",
  "conditions": { "medium": "aq", "temp": "room", "catalyst": null, "ignite": false },
  "rate": "medium", "heat": 8, "reversible": false,
  "fx": [],
  "safety": "school", "card": "spell.stekajici_vodik",
  "blueprint": null }

// machine
{ "id": "m.electrolyzer", "size": [2, 2],
  "ports": { "in":  [{ "side": "W", "at": 0 }, { "side": "W", "at": 1 }],
             "out": [{ "side": "E", "at": 0 }, { "side": "E", "at": 1 }, { "side": "N", "at": 0 }] },
  "caps": ["current"], "power": -30, "cost": 150,
  "recipes": [{ "rx": "rx.elektrolyza_vody", "cycle": 20 },
              { "rx": "rx.elektrolyza_solanky", "cycle": 20 }] }

// experiment
{ "id": "exp.sopka", "stars": 1, "title": { "cs": "Sopka", "en": "Volcano" },
  "needs": { "equipment": ["beaker", "spoon"], "bottles": ["bottle.soda", "bottle.ocet", "bottle.saponat"] },
  "steps": [
    { "do": "add", "what": "bottle.soda", "to": "beaker", "min": 2 },
    { "do": "add", "what": "bottle.saponat", "to": "beaker", "min": 1 },
    { "predict": { "options": ["fx.nothing", "fx.foam", "fx.color"], "answer": 1 } },
    { "do": "add", "what": "bottle.ocet", "to": "beaker", "min": 2 } ],
  "success": { "event": "reaction", "rx": "rx.soda_ocet" },
  "rewards": { "cards": ["spell.sopka"], "stars": 1 },
  "safety": "home_ok", "home": "home.sopka" }

// card (Kouzlo)
{ "id": "spell.stekajici_vodik", "type": "spell", "rx": ["rx.zn_hcl", "rx.h2_o2"],
  "kid_name": { "cs": "Štěkající vodík", "en": "…" },
  "why": { "wizard": { "cs": "…" }, "apprentice": { "cs": "…" }, "master": { "cs": "…" } },
  "where": { "cs": "…" }, "experiment": "exp.stekajici_vodik",
  "related": ["el.h", "sub.zn", "proc.zkouska_plynu"], "reviewed": false }

// contract
{ "id": "c.k1.sul", "giver": "npc.kucharka", "chapter": 1,
  "wants": [{ "s": "nacl", "n": 20 }],
  "reward": { "coins": 100, "unlock": ["m.air_collector"] } }
```

## 11. Validátor obsahu

`dart run chem_content:validate` běží v CI a před každým buildem. Hlídá:

1. Každý vzorec jde rozparsovat (závorky, hydráty s tečkou). Molární hmotnost se počítá, neukládá.
2. Každá `reaction` má stejné počty atomů vlevo a vpravo. Každý `process` má `nominal: true` a kartu, která zjednodušení přizná.
3. Všechny odkazy existují (látky, lahve, reakce, stroje, pomůcky, karty, pokusy, zakázky).
4. Každá reakce má štítek bezpečnosti a kartu. Každá látka má všechna pole z §8.2.
5. Každý recept Fabriky běží ve stroji, který umí jeho podmínky (`caps`).
6. **Graf odemykání:** ze startovního stavu je dosažitelná každá látka, stroj, pomůcka, pokus a karta; žádná zakázka nechce nedosažitelný produkt; žádný cyklus typu „A potřebuje B, B potřebuje A“.
7. Texty cs i en u všeho ve vydávaných kapitolách.
8. `home_ok` jen s vyplněným `reviewed_by`. Vydávací build odmítne obsah s `reviewed: false`.
9. Rodiny pravidel: test projde všechny dvojice lahví a ověří, že každá odvozená reakce je vyčíslená a její produkty existují v datech. Dvojici, pro kterou produkt chybí, pravidlo vynechá a validátor ji vypíše.
10. Obsah neobsahuje nic ze `forbidden.json`.

Při chybě vypíše id, soubor a co přesně nesedí (u bilance i který prvek a o kolik).

## 12. Grafika, zvuk, hlas

- **Sklo a kapaliny** vektorově a procedurálně — musí se ořezávat, plnit a barvit.
- **Lahve na polici:** jedna šablona + barva obsahu + etiketa + výstražný symbol. Žádná ilustrace na látku.
- **Generované ilustrace** (ComfyUI na Sparku) jen pro maskota, zadavatele zakázek, hlavičky kapitol, karty Osobností a dlaždice Fabriky. Vždy aspoň 4 varianty z různých modelů a promptů ke kurátorství přes artefakt.
- **Zvuk** je půlka kouzla LABu: šumění, bublání, štěknutí, syčení, cinknutí skla, lití. Krátké, čisté. Hudba klidná a vypínatelná.
- **Hlas maskota** pro úrovně zápisu 0–1 (cs, en), předgenerovaný, přibalený v appce.

## 13. Monetizace a obchody

- Zdarma: K1–K3, pokusy ★ a ★★, odpovídající část Lexikonu.
- Jeden jednorázový nákup odemkne zbytek. Je součástí Ol1n Pass. Cenu určí Ol1n.
- Nákup a všechny odkazy ven jsou za rodičovskou bránou.
- Před M7 ověřit aktuální znění pravidel pro dětské appky v App Store a Google Play a podle nich rozhodnout o zařazení do dětské kategorie.

## 14. Milníky

### M0 — Jádro chemie a obsah (bez UI)
- **Vlna 1:** kostra repozitáře, CI (analýza, testy), projektový `CLAUDE.md`; `chem_core`: parser vzorců, molární hmotnost, modely látky a reakce, bilance atomů.
- **Vlna 2:** `chem_content`: všechny látky z §8.2 a reakce z §8.3 v JSON; validátor (§11, body 1–5, 10); `Vessel`, `ReactionEngine` (ruční reakce, limitující látka, teplota, únik plynu), model pH a indikátory.
- **Vlna 3:** testy: ke každé reakci scénář „smíchej ve správném poměru → zbydou jen produkty“; test validátoru na schválně rozbitých datech.
- **Akceptace:** testy zelené; validátor hlásí 0 chyb a vypíše 59 reakcí; rovnice `h2 + o2 -> h2o` validátor shodí a řekne, že nesedí kyslík; „1 Zn + 2 HCl“ skončí bez zinku i kyseliny, „2 Zn + 2 HCl“ nechá 1 zinek.

### M1 — LAB: první stůl
- **Vlna 1:** scéna stolu, police, šuplík; přetahování; vykreslení skla a kapaliny; nalévání po dávkách; brýle.
- **Vlna 2:** efekty z §6.5 (bubliny, pěna, sraženina, přechod barvy, plamen, štěknutí, pára), zvuky; kahan, špejle, kapátko, tyčinka.
- **Vlna 3:** katalog s pokusy 1–8 (§8.4), samočinné odškrtávání kroků, předpověď, hlášky „nic se nestalo“, Volný stůl, umyvadlo.
- **STOP:** kurátorství vzhledu stolu, skla a maskota. Pak dogfooding s dětmi.
- **Akceptace:** 8 pokusů jde dokončit jen dotykem na úrovni zápisu 0; žádná kombinace lahví z police appku neshodí a každá dá reakci nebo hlášku; 60 fps při pěně s bublinami; v logu žádný síťový požadavek.

### M2 — Lexikon Kouzel, Deník, ohřev
- **Vlna 1:** model karet, obrazovka Lexikonu (mřížka, filtr typů, siluety), karty Kouzlo / Látka / Pomůcka; interní odkazy.
- **Vlna 2:** úrovně zápisu 0–3; periodická tabulka jako sbírka; Deník.
- **Vlna 3:** trojnožka, miska, kleště, balónek, hodiny; pokusy 9–12; texty karet cs + en pro vše odemykatelné v M1–M2.
- **STOP:** odborná kontrola textů a štítků první várky karet.
- **Akceptace:** z každé karty Kouzla tlačítko Vyzkoušej připraví správný stůl; dokončený pokus odemkne kartu a zapíše se do Deníku; přepnutí úrovně zápisu změní rovnice v LABu i Lexikonu; validátor body 7–8 zelené.
- *Po M2 je LAB + Lexikon samostatně vydatelná appka.* (Rozhodnutí §17.)

### M3 — Fabrika: první mapa (K1–K2)
- **Vlna 1:** `factory_core`: mřížka, pásy, potrubí, porty, stroje, recepty, energie, Sklad; testy propustnosti a determinismu.
- **Vlna 2:** scéna: kamera, stavba a bourání, kreslení pásů tahem, výběr receptu, kontrolky, „Co kam teče“.
- **Vlna 3:** zakázky 1–10 (§5.9), mince, odemykání, ukládání, dopočet výroby, úvod prvních 5 minut bez textu (ukazující ruka).
- **STOP:** kurátorství dlaždic a zadavatelů. Dogfooding.
- **Akceptace:** nový hráč splní zakázky 1–3 do 15 minut; stejný stav + stejné vstupy dají po 10 000 ticích stejný otisk stavu; mapa 32×32 se 100 stroji a 800 kusy drží 60 fps; uložení a načtení vrátí identický stav; dopočet nepřekročí 2 hodiny.

### M4 — Propojení a K3
- Sklad → police v LABu (vzorek ≥ 10 balíčků odemyká natrvalo).
- Objev v LABu → plánek ve Fabrice, s animací „od zkumavky k fabrice“.
- Portfolio s medailemi; karty Strojů; tlačítko Vyrob ve velkém; teploměr, indikátorový papírek.
- K3: síra → SO2 → SO3 → kyselina sírová; solanka → hydroxid, chlor, vodík; kyselina chlorovodíková; modrá skalice; Pračka plynů; eko-skóre.
- LAB: rodiny neutralizace a uhličitan + kyselina; Alarm a karty Varování.
- **Akceptace:** průchod K1 → K3 bez ladicího odemykání; každý produkt K1–K3 má kartu, pokus a zakázku; validátor bod 6 (graf odemykání) zelený.

### M5 — K4–K6 a chytřejší LAB
- Kovy (Vysoká pec, měď, hliník), soda a sklo → pokročilé sklo v LABu, dusík (čpavek, kyselina dusičná, hnojiva).
- LAB: srážení, kov + kyselina, vytěsňování, plamenové zkoušky, filtrace, titrace, destilace, Hofmannův přístroj.
- **Neznámý vzorek:** denní detektivní úloha — určit látku zkouškami; generuje se lokálně ze seedu podle data.
- **Akceptace:** validátor bod 9 zelený; každá nová pomůcka má aspoň jeden pokus; Neznámý vzorek má vždy právě jedno řešení dosažitelné odemčenými zkouškami.

### M6 — Organika a nekonečno
- K7–K8: cukr, kvašení, líh, ocet, estery, mýdlo; ropa, krakování, polyethylen, recyklace.
- Hoření organiky jako rodina pravidel; prohlížeč molekul.
- Generované zakázky, druhý biom, Nová fabrika.
- **Akceptace:** po dokončení K8 hra nabízí novou zakázku bez konce; druhý biom má aspoň 5 vlastních reakcí, karet a pokusů.

### M7 — Vydání
- Nákup, Ol1n Pass, rodičovská brána; pipeline do obchodů, web projektu, screenshoty, video; kontrola pravidel dětských kategorií; dokončená odborná kontrola (`reviewed: true` všude).
- **Akceptace:** vydávací build projde validátorem; čistá instalace v letadlovém režimu odehraje K1–K3 celé.

## 15. Testy a dogfooding

- `chem_core`: jednotkové testy + vlastnostní test „po libovolné posloupnosti kroků enginu se počet atomů každého prvku v uzavřené nádobě nezmění“.
- `factory_core`: determinismus, propustnost pásů a potrubí, zachování balíčků (co vešlo, je ve strojích, na pásech, ve Skladu nebo vyšlo Komínem).
- Zlaté testy vykreslení rovnic na všech 4 úrovních zápisu.
- Bez telemetrie se zpětná vazba sbírá jen pozorováním. Při dogfoodingu s dětmi sledovat: kde se zaseknou bez čtení, co opakují dobrovolně, co přeskočí, kdy poprvé samy otevřou Lexikon.

## 16. Rizika

| Riziko | Co s tím |
|---|---|
| Rozsah: tři hry v jedné | LAB první a po M2 samostatně vydatelný; Fabrika schválně malá (§5.13) |
| Chybná chemie | validátor, příznak `reviewed`, placená kontrola učitelem chemie nebo doktorandem: rovnice §8.3, štítky, texty hloubky Mistr |
| „Zkus doma“ a odpovědnost | jen kuchyňské suroviny, vždy s dospělým, bez ohně; návody schvaluje odborná kontrola; text pro rodiče |
| Fabrika na malém displeji | tablet jako první cíl, velké dlaždice, kreslení tahem, ověřit s dětmi hned v M3 |
| Výkon efektů | strop částic, snížení detailu na slabších zařízeních |
| Grind omrzí | U6, krátké zakázky, LAB vždy otevřený |
| Název | „chemo“ zní v angličtině jako chemoterapie → jiný název pro anglický obchod (§17) |

## 17. Rozhodnutí pro Ol1na

| # | Otázka | Default |
|---|---|---|
| 1 | Název | ChemoMat jako pracovní; pro anglický obchod jiný název |
| 2 | Věk | 8–13; mladší jen LAB na úrovni zápisu 0 |
| 3 | Orientace | na šířku, tablet jako první cíl, telefon podporovaný |
| 4 | Objev v LABu odemyká plánek ve Fabrice | ano |
| 5 | Zásoby v LABu | neomezené po prvním vzorku; spotřeba jen ve Velké show |
| 6 | Nepřátelé a obrana ve Fabrice | ne |
| 7 | Pořadí stavby | LAB a Lexikon dřív než Fabrika |
| 8 | Vydat LAB + Lexikon samostatně po M2 | ano, jako první verzi téže appky; Fabrika přijde aktualizací |
| 9 | Jazyky při vydání | cs + en |
| 10 | Placená odborná kontrola | ano |
| 11 | Monetizace | K1–K3 zdarma, jeden jednorázový nákup, součást Ol1n Pass |
| 12 | Maskot a průvodci | vlastní maskot (pracovně Bublík); skuteční chemici jako kreslení průvodci kapitol s kartou Osobnost |
| 13 | Energie ve Fabrice | jedna bilance bez drátů |

## 18. Zásobník nápadů

Seřazeno podle poměru užitek / práce. Nic z toho není v milnících, dokud to neřekne přírůstkový plán.

1. **České názvosloví jako minihra:** koncovky -ný, -natý, -itý, -ičitý, -ičný/-ečný, -ový, -istý, -ičelý → oxidační číslo → vzorec. Pro české školy nejsilnější argument.
2. **Mapa učiva:** které karty a pokusy pokrývají chemii 8.–9. třídy; režim pro učitele (sada pokusů na hodinu). Otevírá nabídku školám.
3. **Koroze ve Fabrice:** kyselina v obyčejné trubce ji časem rozežere → skleněné nebo nerezové potrubí. Učí, proč záleží na materiálu.
4. **Sdílení plánku fabriky QR kódem** a výměna vzorků mezi kamarády přes lokální spojení, bez serveru.
5. **Most do KosmoMatu:** biom Mars a karty o chemii vesmíru odkazují tam a zpět.
6. **Ohňostroj za dokončenou kapitolu:** barvy podle kovů, které dítě zná z plamenových zkoušek. Jen obraz.
7. **Fotka domácího pokusu do Deníku** (zůstává v zařízení).
8. **Recyklace jako výroba** (K8): třídění plastů podle hustoty, zpracování zpět na granulát.
9. **Rozšířená realita:** stůl LABu na skutečném stole. Až úplně nakonec.

## 19. Konkurence a zdroje

Rychlá rešerše z 2026-11-27; před vydáním zopakovat.

**Výrobní hry s chemií**
- Alchemy Factory — PC, fantasy alchymie a automatizace, předběžný přístup: https://store.steampowered.com/app/3669570/
- SpaceChem — logická hra o automatizaci a vazbách, i na mobilu; těžká, ne pro děti: https://www.wikipedia.org/wiki/SpaceChem
- Formula Factory — webová, 118 prvků: https://slothscript.github.io/formulafactory.html
- Elemundustry — demo ve vývoji: https://pitheguy.itch.io/elemundustry-demo
- ChemFactory — textová, historická průmyslová chemie: https://charrec.itch.io/chemfactory

**Virtuální laboratoře**
- CHEMIST by THIX — placená, 17 pomůcek, 180 anorganických a přes 60 organických látek. Uživatelé v recenzích chtějí byretu, plamenové zkoušky a poznámky: https://apps.apple.com/app/id440666387
- ChemCrafter — iPad; Common Sense chválí věrné efekty a vytýká umělé čekání a pomalý přístup k látkám: https://www.commonsense.org/education/reviews/chemcrafter
- MEL Science — appka k fyzickým sadám: https://apps.apple.com/gb/app/mel-science/id988394506
- ChemLab: Chemistry Simulator — úrovně a volný režim: https://apps.apple.com/us/app/-/id6770002282
- Science Kids Experiments in AR — pokusy v rozšířené realitě s mluvícím průvodcem: https://apps.apple.com/us/app/id1524302912

**Co z toho plyne:** výrobu, skutečný laboratorní stůl a lexikon pro děti na mobilu v jedné appce jsem nenašel. Z recenzí bereme dvě věci: nenechat děti čekat na látky (U6) a mít byretu, plamenové zkoušky a deník (§6.2, §6.4, §6.7).

**Data o látkách:** PubChem a bezpečnostní listy výrobců; u každé přebírané hodnoty zapsat zdroj.

