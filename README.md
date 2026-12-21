# HomeSweetHome – home purchase planner

> Hobby project. **Use online:** https://kungfubrot.github.io/HomeSweetHome/ (user interface in German)

A calculator for buying a house: how expensive can the house be, what do the extra costs and financing amount to, when is it paid off?
Three scenarios (low, medium, high risk) are calculated side by side, and every step is explained.

The whole application is a single static HTML file with no build step and no dependencies.

## Privacy and security

- **Input never leaves the browser.** It is stored only in the `localStorage` of your own browser. Backups can be exported as a JSON file and imported again.
- **No outgoing connections.** A Content Security Policy blocks every network connection from the script (`connect-src 'none'`), form submissions and loading of third-party resources. Fonts (Barlow, SIL OFL 1.1) are stored locally in `fonts/` instead of being loaded from Google Fonts.
- **No HTML from user input.** All text from inputs and imported backups is escaped. Imported files pass through a whitelist (`sanitize`) that accepts only known fields with limited value ranges.
- **Sharing a link transfers no data.** The `#anchor` in the address bar only opens a section and is checked first.

## Run locally

Open `index.html` directly in the browser, or use any static server, for example:

```bash
npx http-server . -p 8765
```
