# Kids kategorie v obchodech: App Store a Google Play

Pravidla pro ChemoMat platí ke dni 30. 11. 2026. Profil aplikace:

- vzdělávací chemická hra pro děti 8–13 let,
- bez reklam, analytiky, trackingu a účtu, funguje offline,
- jednorázové (non-consumable) nákupy v obchodě odemykají sady a celou hru (od 2026-12-17; dřív jeden nákup),
- před nákupem a před odkazem `mailto` je rodičovská brána s otázkou na násobení,
- hodnocení (`ol1n_liveops`, `kids: true`): automatická žádost dítěti nikdy; řádek „Ohodnotit appku“
  v Nastavení otevře stránku v obchodě až za bránou, systémový dialog jen po nákupu v obchodě hry,
  nic se neměří (od 2026-12-19),
- iOS a Android, orientace na šířku.

> Čísla pravidel a citace pocházejí z primárních zdrojů v sekci 4. Co se ověřit nepodařilo, je označené **[neověřeno]**.

---

## 1. Apple: kategorie Kids

### Pravidla, která platí

- **1.3 Kids Category**
  - Žádné odkazy ven z aplikace, žádné nákupy a „jiné rozptylování“. Výjimkou je vyhrazená část za rodičovskou bránou.
  - Do Apple ani k jiné třetí straně se nesmí odesílat PII ani informace o zařízení.
  - „Should not include third-party analytics or third-party advertising“. Výjimky jsou úzké.
  - Kdo jednou splňuje pravidla Kids, musí je splňovat i v dalších updatech, a to i po odznačení kategorie.
- **5.1.4 Kids**
  - (a) Je potřeba dodržet COPPA, GDPR a další zákony.
  - (b) Aplikace v Kids kategorii **musí mít zásady ochrany soukromí** (privacy policy).
  - Apple výslovně říká, že rodičovská brána **není** totéž co souhlas rodiče se sběrem dat podle zákonů o ochraně soukromí.
- **2.3.8**
  - Výrazy jako „For Kids“ nebo „For Children“ v metadatech jsou vyhrazené pro kategorii Kids.
  - Aplikace mimo Kids nesmí v názvu, podtitulu, ikoně, screenshotech ani popisu naznačovat, že cílí hlavně na děti.
  - Metadata musí odpovídat ratingu 4+.
- **Nastavení v App Store Connect**
  - Cesta: App Information → Age Ratings → *Age Categories and Override* → **Made for Kids** a věkové pásmo.
  - Volba je dostupná jen při ratingu 4+ nebo 9+.
  - **Po schválení se nedá změnit.** Všechny další updaty musí splňovat pravidla Kids.
  - Není dostupná pro visionOS.
- **Věkový rating** (systém z let 2025–26) má stupně 4+, 9+, 13+, 16+ a 18+. Dotazník se nově ptá i na *in-app controls*, tedy rodičovské kontroly a ověření věku. Hra bez násilí a bez UGC vyjde nejspíš na 4+.

### Věkové pásmo

Apple nabízí pásma **5 a méně**, **6–8** a **9–11**. Kategorie Kids je jen pro děti do 11 let.

Pro cílovku 8–13 let vyberte **9–11**. Pásmo určuje primární publikum a jádro cílovky (9–11) do něj padá. Pásmo 6–8 by sliboval obsah pro mladší, než pro jaké hra je.

### Rodičovská brána: co Apple očekává

Podle stránky „Design safe and age-appropriate experiences“ je brána „adult-level task“, tedy úkol na úrovni dospělého. Má zabránit nákupu bez svolení a odchodu ven z aplikace (web, sociální sítě, jiné aplikace). Jako příklady Apple ukazuje úlohu „that requires math“ a úlohu s otázkou.

Přesná kritéria Apple **nezveřejňuje** [neověřeno: žádný oficiální seznam toho, co projde]. Praktické dopady:

- Malá násobilka je pro děti 9–11 let řešitelná. Recenzent ji může odmítnout jako bránu, kterou dítě snadno projde. Pravděpodobnost je střední, opírá se o neoficiální zkušenosti vývojářů z fór, ne o pravidlo.
- Lepší je úloha nad úroveň cílovky. Příklad: dvojciferné × jednociferné číslo, čísla psaná **slovy**, náhodně generovaná, odpověď se zadává (ne vybírá z možností), po chybě nová úloha.
- Brána musí být před **každým** nákupním tokem i před **každým** odkazem ven, tedy i před `mailto`. Mailto otevírá jinou aplikaci, takže jde o „link out“.
- Brána nenahrazuje *Ask to Buy*. To obstará systém StoreKit a Apple ho doporučuje.

### Nákupy v aplikaci pro děti

- Jsou povolené, ale jen „in a designated area behind a parental gate“ (1.3). Nákupní obrazovka i tlačítko „Koupit“ patří až za bránu.
- Žádný nákupní tlak ani pop-upy uprostřed hry. Výzva typu „odemkni“ může vést jen k bráně.
- Povinné je obnovení nákupů (Restore Purchases). U non-consumable to vyžaduje obecné pravidlo 3.1.1. Tlačítko patří taky za bránu.

### Privacy nutrition label

- „Collect“ podle Apple znamená přenos dat mimo zařízení, kde jsou čitelná déle, než je nutné pro obsloužení požadavku. Data zpracovaná jen na zařízení se nesbírají.
- Data, která sbírá Apple (StoreKit, platby), neuvádíte: „You are not responsible for disclosing data collected by Apple“.
- **Výsledek: „Data Not Collected“** (v ASC odpověď „No, we do not collect data from this app“).
- E-mail přes `mailto`: uživatel ho sám odešle ze své pošty a nedává se do aplikace. Pravděpodobně splňuje i kritéria *optional disclosure* (dobrovolné, výjimečné, uživatel to vidí). [neověřeno: Apple mailto výslovně nezmiňuje.] Doporučení je uvést tuto možnost v privacy policy.
- Privacy policy URL je i tak povinná (5.1.4 a obecně 5.1.1).

### Zařadit do Kids, nebo ne?

| Získáte | Ztratíte nebo riskujete |
|---|---|
| Viditelnost v sekci Kids a v pásmu 9–11 | Nevratnost: Made for Kids nejde po schválení odvolat a pravidla platí navždy |
| Smíte psát „pro děti“ v názvu, popisu a na screenshotech (2.3.8) | Do budoucna nepůjde přidat analytiku, crash reporting třetí strany, reklamu ani externí odkazy bez brány |
| Důvěru rodičů | Přísnější a pomalejší review, riziko odmítnutí kvůli slabé bráně |
| | Bez Kids je zakázané marketingově tvrdit, že hra je pro děti (2.3.8) |

**Doporučení: ano, zařadit.** Aplikace už teď splňuje vše, co Kids vyžaduje: žádná síť, tracking ani reklamy, nákup i odkazy za bránou. Bez Kids by navíc nesměla v metadatech říkat, že je pro děti, a to je pro tento produkt podstatné.

---

## 2. Google Play: Families

### Volba cílových věkových skupin

Možnosti jsou 5 a méně, **6–8**, **9–12**, 13–15, 16–17 a 18+. Vybrat můžete víc skupin, ale jen ty, pro které je aplikace opravdu navržená.

- **Jakákoli skupina pod 13 let znamená, že platí Families policy.** Platí i pro mixed audience, tedy kombinaci dětských a starších skupin.
- **Doporučeno: 9–12.** Pokud je obsah opravdu hratelný pro osmileté, přidejte i 6–8.
- **Přidat 13–15:**
  - Vznikne mixed audience a Families policy platí stejně.
  - Kvůli reklamě by vznikla povinnost mít neutrální věkovou obrazovku (neutral age screen). Bez reklam a bez SDK ale nic nezískáte.
  - Riziko: Google může deklarované publikum zpochybnit.
  - Nepřidávat.
- **Jen 13+:**
  - Zakázané je cokoli, co marketingově láká děti.
  - Google může aplikaci odmítnout a přikázat změnu na „under 13“.
  - Pro tento produkt nevhodné.

### Požadavky Families policy relevantní pro tuto aplikaci

- **Obsah:** obsah dostupný dětem musí být pro děti vhodný. Platí i pro chemické pokusy „Zkus doma“, viz invariant `home_reviewed`.
- **Data:**
  - Žádné trvalé identifikátory (AAID, IMEI, IMSI).
  - Žádné oprávnění k poloze.
  - **Žádné oprávnění `AD_ID`** (cíl API 33+).
  - Žádné telefonní číslo přes TelephonyManager.
- **API a SDK:** jen takové, které jsou schválené pro služby určené dětem. Zkontrolujte, co do APK přidávají Flutter pluginy.
- **Monetizace:** pravidla platí i pro „offers for in-app purchases“.
  - Žádné „shocking or emotionally manipulative tactics“ pro nákupy.
  - Nabídka musí být zřetelně oddělená od herního obsahu.
  - Hra nesmí mít virtuální měnu zaměnitelnou se skutečnými penězi.
  - Google si vyhrazuje zásah proti „overly aggressive commercial tactics“.
- **Reklamy:** nejsou, takže pravidla pro Families Self-Certified Ads SDK se netýkají.
- **Zákony:** aplikace i její SDK musí splňovat COPPA, GDPR a další.
- **Formulář Play Console:** Target audience, Data safety a IARC musí být přesné a aktuální.

### Ads declaration

V sekci App content → Ads uveďte **„No, my app does not contain ads“**. Musí se vyplnit ještě před sekcí Target audience.

### Data safety

- „Collect“ znamená přenos mimo zařízení. Data zpracovaná jen lokálně se neuvádějí.
- Platby: finanční údaje, které Google Play Billing sbírá sám a aplikace k nim nemá přístup, se nedeklarují.
- **Odpovědi:**
  - „Does your app collect or share any of the required user data types?“ → **No**
  - Data encrypted in transit: nerelevantní, protože se nic nesbírá.
  - Account deletion: aplikace nemá účty.
  - Opt-in odznaku **„Committed to follow the Play Families Policy“** (Security practices, přes Target audience and content): **ano**.
- **Privacy policy URL je povinná** i u aplikace, která nic nesbírá.
- `mailto`: sdílení na základě akce uživatele je výjimka, „user reasonably expects“. Mailto Google výslovně nezmiňuje [neověřeno]. Rozumný výklad je, že nejde o sběr.

### Nákup v aplikaci a rodičovská brána

- Families policy rodičovskou bránu před nákupem **výslovně nevyžaduje** [neověřeno: v textu policy jsem ji nenašel]. Rodičovské schvalování nákupů řeší Family Link a Google Play Billing (nastavení „In-app purchases only“ a další).
- Bránu i tak ponechte. Je to jeden kód pro obě platformy a podporuje to zákaz agresivních obchodních praktik.

### Teacher Approved

- **Způsobilost:** jen aplikace v souladu s Families policy, publikované, bez probíhajícího policy řízení. Do fronty se přidávají automaticky po publikaci. Stav najdete v Play Console → Policy and programs → Teacher approved.
- **Vyloučené typy:** aplikace vyžadující fyzickou hračku, zařízení nebo jinou aplikaci, výuka jazyků, použití s dospělým, primárně do třídy, sociální funkce.
- **Podporované jazyky:** EN, FR, DE, ID, JA, KO, PT, RU, ES, TR, AR. **Čeština chybí.** Šanci má jen anglická lokalizace. Hlídejte, aby hra nepůsobila jako „designed to be used with an adult“, protože část LAB pokusů je doma s rodičem.
- Aplikace může dostat stav „Can't be reviewed“ i kvůli „insufficient downloads“. Prah Google neuvádí.
- Výhoda: odznak a možnost objevit se v záložce Kids.

### Poznámky k COPPA a GDPR-K

- **COPPA (USA):** aplikace nesbírá osobní údaje dětí (ani trvalé identifikátory), takže povinnost ověřitelného souhlasu rodiče nevzniká. FTC v roce 2025 přijala novelu COPPA Rule s povinností souladu v roce 2026 [neověřeno v tomto průzkumu: přesné datum ani dopad jsem z primárního zdroje neověřil]. Při nulovém sběru by se aplikace dotknout neměla.
- **GDPR čl. 8 (EU/ČR):** souhlas rodiče se vyžaduje u služeb informační společnosti, které zpracovávají data dítěte na základě souhlasu. V ČR je hranice 15 let [neověřeno zde]. Aplikace nic nezpracovává, takže se nepoužije. Privacy policy to má jasně uvést, včetně toho, že e-mail ze `mailto` posílá dospělý ze své pošty.
- **Americké státní zákony o ověřování věku v obchodech** (například Texas, Utah) [neověřeno: aktuální stav účinnosti a soudních sporů]. Povinnosti nesou hlavně obchody. Vývojářům Apple nabízí Declared Age Range API a Google Play Age Signals API. Bez účtů a bez obsahu 13+ se aplikace nejspíš nedotknou, ale stav je potřeba sledovat.

---

## 3. Doporučení

### App Store (App Store Connect)

| Nastavení | Volba | Proč |
|---|---|---|
| Age rating | Vyplnit dotazník. Očekávaný výsledek je 4+, aplikace nemá UGC, chat, reklamy ani web | Podmínka pro Made for Kids je 4+ nebo 9+ |
| Age Categories and Override | **Made for Kids → 9–11** | Jádro cílovky, metadata smí říkat „pro děti“ |
| Primární kategorie | Education. Sekundární Games (Educational / Puzzle) | Kids se přidá automaticky. Kategorie Education vystihuje účel aplikace |
| App Privacy | **Data Not Collected** | Nic neopouští zařízení. StoreKit uvádí Apple |
| Privacy Policy URL | GitHub Pages `docs/privacy` | Povinná (5.1.4) |
| IAP | 1× Non-Consumable, Restore Purchases za branou | 1.3, 3.1.1 |

### Google Play (Play Console)

| Nastavení | Volba | Proč |
|---|---|---|
| Ads | **No ads** | Pravda. Families Self-Certified Ads SDK pak odpadá |
| Target age | **9–12** (6–8 jen pokud je obsah opravdu pro osmileté) | Pod 13 let: Families policy, žádný mixed audience |
| Data safety | **No data collected/shared** a opt-in „Committed to follow the Play Families Policy“ | Nic se nepřenáší, platby řeší Google Play |
| Content rating (IARC) | Vyplnit pravdivě, očekávaný výsledek je PEGI 3 / Everyone | Chemie bez násilí. Pozor na otázky o „drogách a nebezpečných látkách“: odpovídat podle skutečného obsahu |
| Privacy policy | Stejná URL | Povinná |
| Teacher Approved | Automaticky po publikaci. Reálně jen s EN lokalizací | Čeština není podporovaná |

### Kontrolní seznam: co musí aplikace ještě udělat nebo ověřit

- [ ] **Rodičovská brána**
  - Zpřísnit z malé násobilky na úlohu nad úroveň dětí 9–11 let: například dvojciferné × jednociferné, čísla slovy, náhodné, zadání vstupem, po chybě nová úloha.
  - Brána před **každým** nákupem, Restore Purchases i odkazem (`mailto`, privacy, support, hodnocení v obchodě).
  - Ověřit, že žádné jiné místo neotevírá URL bez brány: „O aplikaci“, licence, odkazy na PubChem v kartách látek.
- [ ] **Nákupy**
  - Žádný nákupní prvek mimo vyhrazenou oblast za branou.
  - Zamčený obsah nesmí ukazovat agresivní výzvy ani časový tlak.
  - Hra nesmí mít virtuální měnu zaměnitelnou se skutečnými penězi.
- [ ] **Android manifest**
  - Ověřit výsledný `merged manifest` nebo `aapt dump permissions`: žádné `AD_ID`, poloha ani `READ_PHONE_STATE`.
  - Kromě `com.android.vending.BILLING` pouze to, co je nutné. `INTERNET` přidává billing a je to v pořádku.
- [ ] **Závislosti**
  - Žádný Firebase, Crashlytics, Sentry ani analytika, ani tranzitivně.
  - Kontrola: `flutter pub deps`, Podfile.lock, Gradle dependencies.
- [ ] **iOS privacy manifest**
  - `PrivacyInfo.xcprivacy`: `NSPrivacyTracking = false`, žádné tracking domény.
  - Required-reason API, například UserDefaults, kvůli ukládání stavu.
- [ ] **Síť**
  - Kromě StoreKit / Play Billing žádné síťové volání.
  - Ověřit proxy nebo Little Snitch na reálném buildu.
- [ ] **Privacy policy** (`docs/privacy`)
  - Uvést: žádný sběr dat, žádné třetí strany.
  - Nákup zpracovává Apple/Google.
  - `mailto` je dobrovolný, otevře poštu rodiče a e-mail se použije jen k odpovědi.
  - Kontakt.
  - Česky i anglicky.
- [ ] **Metadata**
  - Ikona a screenshoty vhodné pro 4+.
  - Formulaci „pro děti“ používat na iOS jen s Made for Kids.
  - Na Google Play je při cílení pod 13 let v pořádku.
- [ ] **Obsah**
  - „Zkus doma“ jen s `home_reviewed: true`.
  - Nebezpečné pokusy jen jako simulace, s jasným varováním. Jde o vhodnost pro děti podle Families policy a dotazníků k ratingu.
- [ ] **Před odesláním na iOS** si uvědomit, že **Made for Kids je nevratné**. Případná budoucí analytika nebo crash reporting třetí strany pak nebude možná.
- [ ] **Teacher Approved**
  - Zvážit anglickou lokalizaci listingu i aplikace.
  - Zkontrolovat, že hra funguje bez dospělého.

---

## 4. Zdroje (navštíveno 30. 11. 2026)

- Apple: App Review Guidelines (Last Updated: October 16, 2026), body 1.3, 2.3.8, 5.1.4: https://developer.apple.com/app-store/review/guidelines/
- Apple: Design safe and age-appropriate experiences (Kids): https://developer.apple.com/app-store/kids-apps/ (alias https://developer.apple.com/kids/)
- Apple: Categories and Discoverability (věková pásma Kids): https://developer.apple.com/app-store/categories/
- Apple: Set an app age rating (Made for Kids, nevratnost): https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating/
- Apple: Age ratings values and definitions: https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/
- Apple: App privacy details: https://developer.apple.com/app-store/app-privacy-details/
- Google Play: Families policies: https://support.google.com/googleplay/android-developer/answer/9893335
- Google Play: Target audience and app content: https://support.google.com/googleplay/android-developer/answer/9867159
- Google Play: Data safety section: https://support.google.com/googleplay/android-developer/answer/10787469
- Google Play: Teacher Approved (eligibility, jazyky): https://support.google.com/googleplay/android-developer/answer/10075896
- Google Play: Purchase approvals (Family Link, pro rodiče): https://support.google.com/googleplay/answer/7039872
- Google Play Console: Teacher Approved program: https://play.google.com/console/about/programs/teacherapproved

Nepodařilo se načíst: Apple HIG „Designing for kids“ (404) a starší URL pro Teacher Approved (404). Primární text novely COPPA Rule (FTC) ani zákony o ověřování věku v obchodech nebyly v tomto průzkumu otevřeny. Body o nich jsou výše označené jako neověřené.
