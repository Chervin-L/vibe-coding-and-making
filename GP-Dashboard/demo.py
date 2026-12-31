"""Deterministic artificial observations. No file or network inputs."""
from datetime import date, timedelta
from random import Random
from math import exp

DEMO = "https://example.invalid/synthetic/"


def generate():
    rng = Random(781)
    price, day = 1650, date(2023, 1, 1)
    for i in range(400):
        day += timedelta(days=1)
        while day.weekday() >= 5:
            day += timedelta(days=1)

        def point(key, stamp="", **values):
            return dict(series=key, date=day.isoformat(), time=stamp, source=DEMO+key,
                        **{k: round(v, 4) for k, v in values.items()})

        old = price
        price *= exp(rng.gauss(0.00025, 0.009))
        yield point("xauusd", open=old, high=max(old, price)*1.005,
                    low=min(old, price)*0.995, close=price)
        if i < 360:
            continue
        fx = [base*rng.uniform(.995, 1.005) for base in (135, 7.8, 7)]
        for code, val in zip(("jpy", "hkd", "cny"), fx):
            yield point("fx_"+code, close=val)
        jp, hk, cn = [price*v/31.1034768 for v in fx]
        hk *= 37.429
        yield point("sge", "15:30:00", open=cn*.999, high=cn*1.01, low=cn*.99,
                    close=cn, volume_kg=rng.randint(1000, 5000))
        for key, value, margin, stamp in [
            ("tanaka", jp*1.1, .015, "09:30:00"), ("bochk", hk, .003, "10:00:00"),
            ("ccb", cn, .001, "14:00:00"), ("china_gold", cn*1.02, .01, ""),
            ("chowsangsang", hk*1.1, .1, ""), ("chowtaifook", hk*1.12, .11, "")
        ]:
            yield point(key, stamp, bid=value*(1-margin), ask=value*(1+margin))
        for j, key in enumerate(("chj", "ctf_cn", "css_cn", "lukfook", "laofengxiang")):
            yield point(key, ask=cn*(1.22+j*.01))
        yield point("mikimoto", ask=jp*14)
        yield point("ginza", ask=jp*18)
