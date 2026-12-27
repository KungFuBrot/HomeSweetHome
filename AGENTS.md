# Working on HomeSweetHome

Flutter app in `app/`, the website is the same app built for the browser. `classic/` is the first version of the planner, one HTML file.

## Read first, only what you need

- [docs/SPEC.md](docs/SPEC.md): what it is for, and decisions that stand
- [docs/technical.md](docs/technical.md): files, calculation, portals, loan data, law behind the checklists, what to check every year, releases

## Commands

| Command | Purpose |
| --- | --- |
| `cd app && flutter test` | All tests |
| `cd app && flutter build web --no-web-resources-cdn` | Website, then serve `app/build/web` |
| `python scripts/interest.py` | Interest rates for the first start, before a release |
| `python scripts/banks.py` | Bank branches, about once a year |

## Rules

- `app/lib/plan.dart` holds the whole arithmetic. It has to agree with 40 plans of the first version (`app/test/plan_test.dart`).
- Plans keep the German keys of the first version, so that old backups can be restored.
- Never put real household figures into the repository. Pictures and tests use invented families.
- Do not collect adverts from portals. The app only opens their search.
- Open every portal address and every link to a lender once before a release.
- Laws, taxes and subsidies need a source with the date it was read.
- App texts exist in German and English.
- The website loads nothing from elsewhere (Content Security Policy in `app/web/index.html`).
- A push to `master` tests and publishes the website, the app needs a release by hand. Push and release only after the owner has said yes.
- Signing keys stay outside the repository. Never print or commit them. Without the same key no installed app can be updated.
- No private data in tracked files or packages: no folder paths of a computer, names, addresses or mail. Commit with a GitHub noreply address. Flutter and other build tools write the build folder into the app, so releases are built in a neutral folder and checked with `scripts/check_release.py`.
- Docs are English and short. When behaviour changes, update `docs/SPEC.md` in the same change.
