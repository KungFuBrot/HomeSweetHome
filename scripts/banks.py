"""Bank branches in Germany for the loan page: app/assets/banks.json, from OpenStreetMap.

By hand about once a year:   python scripts/banks.py [saved answer of Overpass]
"""

import collections
import json
import math
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUERY = '[out:json][timeout:240];area["ISO3166-1"="DE"][admin_level=2]->.a;nwr[amenity=bank](area.a);out center tags;'

# Not places to ask for a house loan: exchange offices, central bank, state banks (they have their own section), machines.
NO_LENDER = re.compile(
    r"reisebank|western union|bundesbank|landeszentralbank|investitionsbank|förderbank|nrw\.?bank|geldautomat|\batm\b|sb-|selbstbedien|exchange|wechselstube|moneygram|ria |bitcoin|crypto"
    r"|goldankauf|schließfach|versicherung|vermögensberatung|\bdvag\b|finanzagentur|pfandkredit|geldspeicher|creditreform|postfinance|spielbank|blutbank|samenbank",
    re.I,
)
# Names that say which kind of bank it is, but not which one.
SAVINGS = {"sparkasse", "kreissparkasse", "stadtsparkasse", "die sparkasse", "ksk", "bezirkssparkasse", "landessparkasse"}
COOPERATIVE = {
    "volksbank", "raiffeisenbank", "vr-bank", "vr bank", "volksbank raiffeisenbank", "volks- und raiffeisenbank", "raiffeisen-volksbank", "volksbank-raiffeisenbank", "raiffeisen", "vb",
    "raiffeisenbanken", "volksbanken", "raiffeisen volksbank", "volksbanken und raiffeisenbanken", "volksbanken raiffeisenbanken", "raiffeisenkasse", "vrbank", "genossenschaftsbank", "volksbank eg", "raiffeisenbank eg", "vr-bank eg", "vr bank eg",
}  # fmt: skip
# Banks with branches all over the country or in large regions that finance houses.
CHAINS = {
    r"commerzbank": "Commerzbank", r"deutsche bank": "Deutsche Bank", r"postbank": "Postbank", r"targobank": "Targobank", r"hypovereinsbank|unicredit|hypo-?vereins": "HypoVereinsbank",
    r"(banco )?santander": "Santander", r"bb ?bank": "BBBank", r"ing\b(?!e)": "ING", r"(.*\b)?lbs\b": "LBS", r"s(ü|ue)dwestbank": "Südwestbank", r"bw[ -]?bank": "BW-Bank", r"oberbank": "Oberbank",
    r"oldenburgische landesbank|olb\b": "Oldenburgische Landesbank", r"bank 1 saar": "Bank 1 Saar", r"national-?bank": "National-Bank", r"gls\b": "GLS Bank", r"degussa bank": "Degussa Bank", r"schwäbisch hall": "Schwäbisch Hall",
    r"wüstenrot": "Wüstenrot",
}  # fmt: skip


def kind(name):
    low = name.lower()
    if "sparkasse" in low or low in SAVINGS:
        return "s"
    if re.search(r"volksb|raiffeisen|\bvr[ -]?bank|\bvr\b", low):
        return "v"
    return "o" if re.match(r"sparda|psd\b", low) else ""


def tidy(name):
    name = re.split(r"\s*[;|]\s*", name)[0]
    name = re.sub(r"(?i)\s+(eG|AG|SE|e\.\s?G\.|A\.G\.|& ?Co\.? ?KGaA)(?=\s|,|$)", "", name)
    name = re.split(r"\s+[-–/]\s+|\s*[,(/]", name)[0]
    name = re.sub(r"(?i)\s*[-–]?\s*(filiale|geschäftsstelle|hauptstelle|zweigstelle|beratungscenter|hauptgeschäftsstelle|kompetenz-?center|betreuungszentrum|immobiliencenter|sb\b).*$", "", name)
    name = re.sub(r"(?i)^(filiale|geschäftsstelle|zweckverbandes?)\s+(der\s+)?", "", name)
    return re.sub(r"\s+", " ", name).strip(" ,-–()")


def km(a, b):
    x = (b[1] - a[1]) * math.cos(math.radians((a[0] + b[0]) / 2))
    return 111.2 * math.hypot(b[0] - a[0], x)


def host(url):
    if not url:
        return ""
    name = (urllib.parse.urlparse(url if "//" in url else "https://" + url).hostname or "").lower()
    return name if re.fullmatch(r"[a-z0-9.-]+\.(de|com|bank|net|eu|info|org)", name) else ""


def read(elements):
    """Rows of [name or generic name, kind, lat, lon, address, host]; the best name each branch has."""
    for e in elements:
        tags = e.get("tags", {})
        names = [tidy(tags[k]) for k in ("name", "operator", "brand") if tags.get(k)]
        names = [n for n in names if len(n) > 2]
        if not names or any(NO_LENDER.search(n) for n in names) or tags.get("disused") == "yes":
            continue
        chain = next((full for n in names for key, full in CHAINS.items() if re.match(key, n.lower())), None)
        generic = SAVINGS | COOPERATIVE
        own = [n for n in names if n.lower() not in generic]
        name = chain or (own[0] if own else names[0])
        if not chain and not kind(name):
            continue  # private and foreign banks, or no bank at all
        at = e if "lat" in e else e["center"]
        street = " ".join(filter(None, (tags.get("addr:street"), tags.get("addr:housenumber"))))
        yield [name, kind(name), round(at["lat"], 4), round(at["lon"], 4), ", ".join(filter(None, (street, tags.get("addr:city")))), host(tags.get("website") or tags.get("contact:website"))]


def resolve(rows):
    """Gives "Sparkasse" the name of the savings bank next to it: their areas hardly overlap."""
    generic = SAVINGS | COOPERATIVE
    grid = collections.defaultdict(list)
    for r in rows:
        if r[1] and r[0].lower() not in generic:
            grid[int(r[2] * 5), int(r[3] * 3)].append(r)
    for r in rows:
        if r[0].lower() not in generic:
            yield r
            continue
        cell = int(r[2] * 5), int(r[3] * 3)
        near = [(km(r[2:4], n[2:4]), n) for dy in (-1, 0, 1) for dx in (-1, 0, 1) for n in grid[cell[0] + dy, cell[1] + dx] if n[1] == r[1]]
        near = sorted((d, n[0]) for d, n in near if d < 12)[:3]
        # Only if the closest ones agree; a wrong name would be worse than a vague one.
        if near and all(name == near[0][1] for _, name in near[:2]):
            yield [near[0][1], *r[1:]]
        else:
            yield r


def key(name):
    return re.sub(r"[^a-zäöüß0-9]", "", name.lower())


def unite(rows):
    """One name per bank: other spellings, and savings banks that somebody named after the part of town."""
    spellings = collections.defaultdict(collections.Counter)
    for r in rows:
        spellings[key(r[0])][r[0]] += 1
    for r in rows:
        r[0] = spellings[key(r[0])].most_common(1)[0][0]
    count = collections.Counter(r[0] for r in rows)
    savings = [r for r in rows if r[1] == "s" and r[0].lower() not in SAVINGS]
    large = [r for r in savings if count[r[0]] >= 4]
    hosts = collections.defaultdict(collections.Counter)
    for r in large:
        hosts[r[5]][r[0]] += 1
    better = {}
    for r in savings:
        if count[r[0]] < 4:
            if r[5] and r[5] != "www.sparkasse.de" and hosts[r[5]]:
                better[id(r)] = hosts[r[5]].most_common(1)[0][0]
                continue
            near = min(((km(r[2:4], n[2:4]), n[0]) for n in large if abs(n[2] - r[2]) < 0.12), default=(99, ""))
            if near[0] < 12:
                better[id(r)] = near[1]
    for r in rows:
        if id(r) in better:
            r[0], r[5] = better[id(r)], ""
    return rows


def without_vague(rows):
    """"Volksbank" says little where a Volksbank with a full name is close by."""
    vague = SAVINGS | COOPERATIVE
    named = [r for r in rows if r[1] in ("s", "v") and r[0].lower() not in vague]
    for r in rows:
        if r[0].lower() not in vague or not any(n[1] == r[1] and abs(n[2] - r[2]) < 0.2 and km(r[2:4], n[2:4]) < 20 for n in named):
            yield r


def main():
    if len(sys.argv) > 1:
        answer = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    else:
        request = urllib.request.Request("https://overpass-api.de/api/interpreter", urllib.parse.urlencode({"data": QUERY}).encode(), {"User-Agent": "HomeSweetHome/1.0"})
        with urllib.request.urlopen(request, timeout=300) as reply:
            answer = json.loads(reply.read())
    if answer.get("remark"):
        sys.exit("incomplete answer: " + answer["remark"])
    rows = list(without_vague(unite(list(resolve(list(read(answer["elements"])))))))
    if len(rows) < 12000:
        sys.exit(f"only {len(rows)} branches, that cannot be all")

    sites = collections.defaultdict(collections.Counter)
    for r in rows:
        if r[5] and r[5] not in ("www.sparkasse.de", "sparkasse.de", "www.vr.de") and r[0].lower() not in SAVINGS | COOPERATIVE | {"sparda-bank", "psd bank"}:
            sites[r[0]][r[5]] += 1
    def site(name):
        """The address most branches agree on; none is better than that of another bank."""
        if not sites[name]:
            return ""
        best, times = sites[name].most_common(1)[0]
        return best if times * 2 > sites[name].total() else ""

    banks = sorted({r[0] for r in rows})
    number = {name: i for i, name in enumerate(banks)}
    data = {
        "source": "OpenStreetMap contributors, ODbL",
        "day": answer["osm3s"]["timestamp_osm_base"][:10],
        "banks": [[name, site(name)] for name in banks],
        "branches": sorted([number[r[0]], r[2], r[3], r[4]] for r in rows),
    }
    out = ROOT / "app" / "assets" / "banks.json"
    out.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    vague = sum(r[0].lower() in SAVINGS | COOPERATIVE for r in rows)
    print(f"{len(rows)} branches of {len(banks)} banks, {vague} with a vague name, {out.stat().st_size // 1024} kB")


if __name__ == "__main__":
    main()
