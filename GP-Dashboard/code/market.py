"""Validate local observations and render the portable dashboard."""
import csv
from datetime import date, datetime, timedelta, timezone
import io
import json
import math
from pathlib import Path
import re
from urllib.parse import urlsplit

from forecast import RECENT, compare
from demo import generate, DEMO
from numpy.linalg import LinAlgError

CODE_DIR = Path(__file__).resolve().parent
ROOT = CODE_DIR.parent
HTML = ROOT / "Aurum.html"
FIELDS = "series date time bid ask open high low close volume_kg source".split()
SPOT_SERIES = {"xauusd", "silvertrade"}
PAIRS = {"tanaka", "ccb", "china_gold", "bochk", "chowsangsang", "chowtaifook"}
ASK_ONLY = {"mikimoto", "ginza", "chj", "ctf_cn", "css_cn", "laofengxiang", "lukfook"}
FX = {"fx_jpy", "fx_cny", "fx_hkd"}


def today(offset=8):
    return datetime.now(timezone(timedelta(hours=offset))).date()


def validate(raw):
    key = raw["series"]
    if key not in PAIRS | ASK_ONLY | FX | SPOT_SERIES | {"sge"}:
        raise ValueError(f"Unknown series {key!r}")
    day = date.fromisoformat(raw["date"])
    if day > today(9 if key in {"tanaka", "ginza", "mikimoto"} else 8):
        raise ValueError("Future date")
    if key in SPOT_SERIES and (day.weekday() >= 5 or day >= today(0)):
        raise ValueError("Enter a completed spot session from a past UTC weekday.")
    stamp = raw.get("time", "") or ""
    if stamp:
        stamp = datetime.strptime(stamp, "%H:%M:%S").time().isoformat()
    url = raw.get("source", "").strip()
    if url and (not url.startswith("https://") or not urlsplit(url).hostname or re.search(r'[\s"<>]', url)):
        raise ValueError("Leave source blank or enter an HTTPS reference")
    record = dict(series=key, date=day.isoformat(), time=stamp, source=url)
    for field in FIELDS[3:-1]:
        value = raw.get(field)
        if value is None or value == "":
            continue
        number = float(str(value).replace(",", ""))
        if not math.isfinite(number) or number < 0 or (number == 0 and field != "volume_kg"):
            raise ValueError(f"Invalid {field}")
        record[field] = number
    expected = {"close"}
    if key in PAIRS:
        expected = {"bid", "ask"}
    elif key in ASK_ONLY:
        expected = {"ask"}
    elif key == "sge" or key in SPOT_SERIES:
        expected = {"open", "high", "low", "close"}
        if key == "sge":
            expected.add("volume_kg")
    if set(record).intersection(FIELDS[3:-1]) != expected:
        raise ValueError(f"{key} needs only these numeric fields: {', '.join(sorted(expected))}")
    if key in PAIRS and record["bid"] > record["ask"]:
        raise ValueError("Bid exceeds ask")
    if "open" in record and not all(record["low"] <= record[k] <= record["high"] for k in ("open", "close")):
        raise ValueError("OHLC inconsistent")
    if key in SPOT_SERIES and record["low"] == record["high"]:
        raise ValueError("Exclude flat holiday placeholders from the spot history.")
    return record


def read_csv(content):
    rows = []
    reader = csv.DictReader(io.StringIO(content.decode("utf-8-sig")))
    if reader.fieldnames != FIELDS:
        raise ValueError("Use the column headers from the exported CSV in the same order.")
    for i, row in enumerate(reader, start=2):
        try:
            if None in row or None in row.values():
                raise ValueError("Wrong number of columns")
            rows.append(validate(row))
        except (ValueError, TypeError) as exc:
            raise ValueError(f"Line {i}: {exc}") from exc
    if not rows:
        raise ValueError("No observations")
    return rows


def merge(existing, updates):
    # One observation per series and local calendar date. Timed quotes take priority.
    index = {}
    for row in [*existing, *updates]:
        key = (row["series"], row["date"])
        if key not in index or row["time"] >= index[key]["time"]:
            index[key] = row
    return [index[k] for k in sorted(index)]


def serialize(rows):
    output = io.StringIO()
    writer = csv.DictWriter(output, fieldnames=FIELDS)
    writer.writeheader()
    writer.writerows(rows)
    return output.getvalue().encode("utf-8-sig")


def spot_prices(rows):
    return sorted([[r["date"], r["close"]] for r in rows if r["series"] == "xauusd"])


def train(rows):
    prices = spot_prices(rows)
    models = compare(tuple(map(tuple, prices)))
    return dict(prices=prices, recent=RECENT, models=models)


def demo_rows():
    return merge([], [validate(r) for r in generate()])


def private_rows(content):
    rows = read_csv(content)
    if any((urlsplit(r["source"]).hostname or "").endswith(".invalid") for r in rows):
        raise ValueError("Synthetic exports cannot be imported as research data.")
    return merge([], rows)


def render(rows, *, demo=False):
    rows = merge([], rows)
    if not rows or any(r["source"].startswith(DEMO) != demo for r in rows):
        raise ValueError("Keep demo and research data separate.")
    info = {"demo": demo, "recent": RECENT, "models": None}
    if len(spot_prices(rows)) < RECENT:
        info["warning"] = "Forecast unavailable. Supply at least 259 completed XAU/USD sessions."
    else:
        try:
            info["models"] = train(rows)["models"]
        except (ValueError, ArithmeticError, LinAlgError, RuntimeError):
            info["warning"] = "ARIMA fit failed. Check spot history and variation. No estimates shown."
    estimates = json.dumps(info, separators=(",", ":"), allow_nan=False)
    content = json.dumps(rows, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
    template = (CODE_DIR / "dashboard.html.template").read_text(encoding="utf-8")
    return template.replace("/*FORECAST*/{}", estimates).replace("/*OBSERVATIONS*/[]", content)


if __name__ == "__main__":
    # The standalone file always uses the seeded generator.
    html = render(demo_rows(), demo=True)
    if '"models":null' in html:
        raise RuntimeError("Demo fit failed. Keeping the previous HTML.")
    HTML.write_text(html, encoding="utf-8")
