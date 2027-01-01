# Technical notes

| Path | What |
| --- | --- |
| `app/` | the Flutter app; the website is the same app, built for the browser |
| `classic/` | the first version of the planner, one HTML file, published at `/classic/` |
| `scripts/plan_fixtures.mjs` | lets the first version calculate 40 plans; the app must come to the same numbers (`app/test/plan_test.dart`) |
| `scripts/interest.py` | before a release: interest rates for the first start without internet, `app/assets/interest.json` |
| `scripts/banks.py` | by hand about once a year: bank branches from OpenStreetMap, `app/assets/banks.json` |
| `scripts/check_release.py` | looks for local folder names in a finished APK |
| `.github/workflows/publish.yml` | tests, builds and publishes the website after every push to `master` |

`app/assets/places.json` (towns and postal codes) comes from [ActivityFinder](https://github.com/KungFuBrot/ActivityFinder), `scripts/places_index.py`.

## Calculation

`app/lib/plan.dart` holds the whole arithmetic. If it is changed on purpose, the comparison with the first version has to be given up or limited to what is still the same.

Plans are stored under the same German keys as in the first version (`Plan.toJson`), so its backups can be restored. On the website the app also takes over what the first version kept in the browser (`hauskauf-planer-v1`), as long as nothing was entered in the app.

A house is checked with the plan plus what is special about it: size, tax of its state, agent's fee, renovation (`House.applyTo`).

## Houses

No portal allows other apps to show its adverts: the [API of ImmoScout24](https://api.immobilienscout24.de/more/faq/faq-developer/) is for business customers only. So `app/lib/portals.dart` builds addresses that open the portals' own search. They were tried out on 26 December 2026 and can change at any time; open each one before a release. Immowelt needs an internal number for each place and is therefore missing.

`readAdvert` in `app/lib/houses.dart` reads price, size, town and more from pasted or shared text. It works on the device, nothing is fetched.

`app/lib/prompt_page.dart` writes the texts for an AI (`searchPrompt`, `ratingPrompt`). They go to the share menu of Android or the browser (`lib/share.dart`) or to the clipboard. The app talks to no AI, so the Content Security Policy needs no new address. Browsers without a share menu only show the copy button.

**Prices per district, not built in:** the [market data of the committees of valuation experts](https://redaktion-akoga.niedersachsen.de/startseite/download/daten_der_immobilienmarktberichte) have price ranges per m² for every district (`Abb_4_55`: detached houses). Their report says that parts of it and results may only be reproduced with permission of the editors, so ask redaktion-ak-oga@lgln.niedersachsen.de first.

## Loan

- **Interest:** MFI interest rate statistics of the Bundesbank, new housing loans, series `BBIM1.M.DE.B.A2C.{F,I,O,P}.R.A.2250.EUR.N`. The app asks the Bundesbank itself. The published rates are effective ones; `nominal` turns them into the nominal interest the plan needs. For high risk 0.4 points are added, as nearly the whole price is financed.
- **Banks nearby:** names in OpenStreetMap are often only "Sparkasse". `scripts/banks.py` gives such branches the name of the savings bank next to them, leaves out banks that do not finance houses, and keeps a website only if most branches agree on it. Some entries will be wrong or outdated.
- **Lists of lenders:** `app/lib/lenders.dart`, alphabetical, without commission. Check the links before a release.

## Viewing a house

`app/lib/viewing.dart` holds the checklist; every point has an `id`, under which the ticks of each house are saved. The points come from the checklists of [Finanztip](https://www.finanztip.de/baufinanzierung/checkliste-hausbesichtigung/), [Dr. Klein](https://www.drklein.de/checkliste-hausbesichtigung.html) and Haus & Grund Bayern, the duties from the law, read on 27 December 2026:

- Insulating roof or top ceiling and pipes within two years of a purchase: §§ 35 and 69 [GModG](https://www.gesetze-im-internet.de/geg/), for houses with one or two flats whose owner already lived there on 1 February 2002. The duty to replace boilers after 30 years is gone (§ 72 is repealed), although many guides still name it.
- Energy certificate at the viewing at the latest: § 80 (4) GModG.
- Lead pipes: [§ 17 TrinkwV](https://www.gesetze-im-internet.de/trinkwv_2023/__17.html).

## Ground lease

`app/lib/lease_page.dart` explains the Erbbaurecht. Read on 27 December 2026:

- **Law:** [ErbbauRG](https://www.gesetze-im-internet.de/erbbauv/). § 9a limits on raising the ground rent, §§ 5 and 7 consent to sale and loan, § 9 (4) Heimfall for arrears only once two yearly amounts are owed, §§ 27 and 32 compensation, which a contract may rule out unless the lease was meant for people with little money. Property transfer tax also counts the ground rent still to come: [§ 9 (2) no. 2 GrEStG](https://www.gesetze-im-internet.de/grestg_1983/__9.html).
- **Ground rent, consent, compensation:** [survey of 2026](https://www.erbbaurechtsverband.de/2026/06/16/erbbaurechtsmonitor-2026/) by the association of the land owners (average for homes 3.42%; the charts are pictures in the PDF). **Heimfall:** its [survey of 2022](https://www.presseportal.de/en/download/document/6270d3fc270000fd2ce417c5-pm-heimfall-umfrage.pdf).
- **Share of all plots, banks, resale:** [study by bulwiengesa for Berlin Hyp](https://www.kreditwesen.de/sites/default/files/content/inserts/2025/volltext_kurzstudie_erbbaurecht_berlin_hyp.pdf), [Interhyp](https://www.interhyp.de/ratgeber/immobilienkauf/erbbaurecht/) (60 and 40 years left), [checklist of the Pfandbrief banks](https://www.pfandbrief.de/wp-content/uploads/2026/01/Anlage-Checkliste-Indeckungnahme-bei-Erbbaurechtsfinanzierungen-ID-63415.pdf) (loan paid off ten years before the end).
- **Contracts that end:** [Wasserburg](https://www.wasserburger-stimme.de/2026/09/28/wie-geht-es-weiter-mit-den-erbbaurrechten/), [Lüneburg](https://www.lgheute.de/hansestadt-lueneburg/menu-hansestadt-politik-und-verwaltung/12512-erbbauzins-soll-drastisch-sinken.html).

How likely each risk is called is our own judgement, and the page says so. `LeaseExample` does the arithmetic of the example; a test fails when the interest it names is more than half a point away from `interest.json`.

## To check every year

The duties in the viewing checklist (above), `usualGroundRent` and `usualLoanInterest` in `lease_page.dart`, property transfer tax (`transferTax`), child benefit (`childBenefit`), amounts and limits of KfW 308 (`OldHouseLoan`); the guideline of that programme ran until 31 December 2026.

## App

- Browser: `--no-web-resources-cdn`, the bundled Roboto and `web/flutter_bootstrap.js` keep Flutter from loading anything from Google. The Content Security Policy in `web/index.html` only allows the Bundesbank and OpenStreetMap; a new service has to be added there.
- Android: other apps can share text with it, and it can share text with them (`MainActivity.kt`, `lib/share.dart`). Permissions: internet and the rough position, the latter only after a tap.
- Preview: `flutter build web --no-web-resources-cdn`, then serve `app/build/web`.
- The version is in `pubspec.yaml`, `settings_page.dart` and the README; a test compares them.

## Making a release

Flutter writes the folder it builds in into the app. So a release is built from a fresh copy in a neutral folder:

1. Raise the version, run `scripts/interest.py` and the tests, commit.
2. `git clone <this folder> C:/src/HomeSweetHome`, there in `app`: `flutter build apk --release`
3. `python scripts/check_release.py <app-release.apk>` must find no folders. It also prints the checksum for the release notes.
4. Name the file `HomeSweetHome-<version>.apk`, upload it as a draft release, push, then publish the draft.

The release key lives outside the repository, in `keys/homesweethome` in the home folder. Without it, a release build is signed with the debug key.
