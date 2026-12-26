"""Interest on new house loans, as shipped with the app: app/assets/interest.json.

The app asks the Bundesbank itself; this file is for the first start without internet.
Before a release:   python scripts/interest.py
"""

import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# Fixed for up to 1 year (or variable), 1 to 5, 5 to 10, more than 10 years; the same letters as in app/lib/interest.dart
KEYS = "FIOP"


def series(letter):
    url = f"https://api.statistiken.bundesbank.de/rest/data/BBIM1/M.DE.B.A2C.{letter}.R.A.2250.EUR.N?startPeriod=2016-01&detail=dataonly"
    request = urllib.request.Request(url, headers={"Accept": "application/vnd.sdmx.data+csv;version=1.0.0", "User-Agent": "HomeSweetHome/1.0"})
    with urllib.request.urlopen(request, timeout=60) as answer:
        lines = answer.read().decode("utf-8-sig").splitlines()
    head = lines[0].split(";")
    month, value = head.index("TIME_PERIOD"), head.index("OBS_VALUE")
    return {c[month]: float(c[value]) for c in (line.split(";") for line in lines[1:]) if len(c) > value and c[value] not in ("", "NaN")}


data = {letter: series(letter) for letter in KEYS}
assert all(len(v) > 100 for v in data.values()), {k: len(v) for k, v in data.items()}
(ROOT / "app" / "assets" / "interest.json").write_text(json.dumps(data, separators=(",", ":")) + "\n", encoding="utf-8")
print({k: list(v.items())[-1] for k, v in data.items()})
