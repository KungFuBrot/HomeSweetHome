# HomeSweetHome 🏡

**How much may our house cost, which houses fit, and who lends us the money?** A website and Android app for buying a house in Germany. In **German and English**, in the style of [Durchblick](https://github.com/KungFuBrot/Durchblick) and [ActivityFinder](https://github.com/KungFuBrot/ActivityFinder).

### ➜ [Open in the browser](https://kungfubrot.github.io/HomeSweetHome/) or [install the Android app](#install)

<img src="docs/budget.jpg" alt="The highest price for an invented family, with instalment and loan" width="200"> <img src="docs/houses.jpg" alt="Searches around Lübeck and saved houses, checked against the budget" width="200"> <img src="docs/house.jpg" alt="One house compared with the limits at low, medium and high risk" width="200"> <img src="docs/loan.jpg" alt="The loan needed and current interest rates" width="200">

## Install

1. On the phone, download [HomeSweetHome-1.3.0.apk](https://github.com/KungFuBrot/HomeSweetHome/releases/download/v1.3.0/HomeSweetHome-1.3.0.apk) (Android 8 or newer).
2. Open the file. Android asks once whether your browser may install apps: allow it.
3. If Play Protect warns about an unknown developer, choose **More details → Install anyway**. The app is not in the Play Store, so Google does not know it.

## What it does

- **Budget:** the highest price at low, medium and high risk, or for the instalment you would like to pay. Every step is explained and can be changed.
- **Houses:** choose a place and radius, and ImmoScout24, Kleinanzeigen, ohne-makler.net or the savings banks' portal open with your own limits filled in. Paste or share an advert, and the app says whether that house fits. For an AI of your choice, it writes a text to share or copy that looks for houses or assesses the ones you saved.
- **Loan:** current interest rates, banks nearby, intermediaries, subsidies, and your offers side by side
- **Tips:** a checklist for viewing a house, the pros, cons and risks of a ground lease (Erbbaurecht), and what raises your price the most

## Good to know

- **Your figures stay on your device.** No account, no tracking, no ads. A portal you tap gets place, radius, price and size, nothing else. The text for an AI leaves out income, savings and notes, and only you send it.
- **The app shows no adverts itself,** as no portal gives them away. The lists of banks are neither ratings nor advertising.
- It is a calculator with simplified assumptions, **not financial, tax or legal advice**.

The [first version of the planner](https://kungfubrot.github.io/HomeSweetHome/classic/) is still there. The website takes over what you entered in it, and its backups work in the app.

## Run it yourself

```sh
cd app && flutter test && flutter build apk
```

What it is meant to be: [docs/SPEC.md](docs/SPEC.md). Data, formulas and releases: [docs/technical.md](docs/technical.md)

## Sources

[Deutsche Bundesbank](https://www.bundesbank.de/) (interest rates), [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL; banks, map, postal codes), [GeoNames](https://www.geonames.org/) (CC BY 4.0), [KfW](https://www.kfw.de/308) (subsidised loan). Fonts: Roboto (Apache 2.0), Barlow (OFL 1.1).
