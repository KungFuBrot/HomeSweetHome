// Writes app/test/fixtures/plans.json: plans and what the first version of the planner makes of them.
// The app has to come to the same numbers.   node scripts/plan_fixtures.mjs
import { readFileSync, writeFileSync, existsSync } from "node:fs";

const root = new URL("..", import.meta.url);
const file = ["classic/index.html", "index.html"].map((f) => new URL(f, root)).find((f) => existsSync(f));
const page = readFileSync(file, "utf8").replace(/\r\n/g, "\n");
const part = (from, to) => page.slice(page.indexOf(from), page.indexOf(to));
const { calc, DEFAULTS } = new Function(
  `${part("const SCHEMA", "const SZ")}${part("const DEFAULTS", "/* =====================================================================\n   2. Helfer")}
   ${part("function restschuld", "/* =====================================================================\n   4. Zustand")}
   return { calc, DEFAULTS };`,
)();

// The same "random" plans every time.
let seed = 7;
const random = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
const between = (a, b, step = 1) => Math.round((a + random() * (b - a)) / step) * step;
const keep = ["eink", "rateMax", "rate", "annuPct", "darlehenMax", "kfwMax", "vermAnr", "notgroschen", "ek", "preisA", "preisB", "preis", "ekFehlt", "preisMitEk", "nk", "gesamt", "ekEingesetzt", "darlehen", "kfw", "rateEff", "iBlend", "beleihung", "wohnNeu", "rest", "laufzeitJ", "rate2", "stressDelta", "fehlbetrag", "reicht", "restRente", "rateNoetig", "tilgNoetig", "jahrFertig", "alterEnde", "fertigVorRente"];
const short = (v) => (v === Infinity ? "inf" : typeof v === "number" ? Number(v.toFixed(6)) : v);
const pick = (o) => Object.fromEntries(keep.map((k) => [k, short(o[k])]));

const cases = [];
for (let n = 0; n < 40; n++) {
  const st = JSON.parse(JSON.stringify(DEFAULTS));
  st.jahrKauf = 2026;
  if (n > 0) {
    st.grest = between(3.5, 6.5, 0.5);
    st.makler = random() < 0.3 ? 0 : 3.57;
    st.flaeche = between(60, 220, 5);
    st.anschluss = between(2, 9, 0.5);
    st.custom = { rate: between(0, 3000, 50), basis: between(0, 2) };
    st.bisRente = random() < 0.6;
    st.rentenalter = between(60, 70);
    st.personen = st.personen.slice(0, between(1, 2)).map((p) => ({ ...p, geb: between(1955, 2002) }));
    st.kfw = { betrag: random() < 0.4 ? between(50000, 180000, 10000) : 0, zins: between(0, 3, 0.1) };
    st.income[0].betrag = between(1500, 9000, 100);
    st.income[1].betrag = between(0, 4000, 100);
    st.expenses[2].betrag = between(300, 2500, 50);
    st.assets[0].betrag = between(0, 400000, 5000);
    for (const [key, a, b, step] of [["zins", 0, 8, 0.1], ["tilgung", 0, 5, 0.5], ["quote", 20, 50, 5], ["bindung", 5, 30, 5], ["notMonate", 0, 12, 1], ["minEK", 0, 30, 5]]) st.sz[key] = [0, 1, 2].map(() => between(a, b, step));
  }
  const r = calc(st);
  cases.push({ plan: st, basics: { leben: r.g.leben, entfaellt: r.g.entfaellt, einkVoll: r.g.einkVoll, bisRente: r.g.bisRente }, scenarios: r.s.map(pick), own: { ...pick(r.c), uebrig: r.c.uebrig, ueberRate: r.c.ueberRate } });
}
writeFileSync(new URL("app/test/fixtures/plans.json", root), JSON.stringify(cases) + "\n");
console.log(`${cases.length} plans from ${file.pathname.split("/").slice(-2).join("/")}, first medium price ${Math.round(cases[0].scenarios[1].preis)}`);
