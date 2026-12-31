"""Offline integrity checks. No downloads or local quote files needed."""
import json
import re
import unittest
from unittest.mock import patch

from streamlit.testing.v1 import AppTest

import forecast
import market


class Checks(unittest.TestCase):
    def test_demo_and_backtest(self):
        html = market.HTML.read_text(encoding="utf-8")
        rows = json.loads(re.search(r"const observations = (.*)", html)[1])
        self.assertEqual(rows, market.demo_rows())
        with self.assertRaises(ValueError):
            market.private_rows(market.serialize(rows))
        data = json.loads(re.search(r"const research = (.*)", html)[1])
        self.assertTrue(data["demo"])
        prices = dict(market.spot_prices(rows))
        dates = list(prices)
        for model in data["models"].values():
            self.assertEqual(model["name"], "ARIMA(5,1,5)")
            self.assertEqual(len(model["path"]), 20)
            for h in forecast.HORIZONS:
                test = model["tests"][str(h)]
                self.assertEqual([r["date"] for r in test], dates[-60:])
                for r in test:
                    self.assertEqual(dates.index(r["date"]) - dates.index(r["origin"]), h)
                    self.assertEqual(prices[r["origin"]], r["baseline"])
                    self.assertEqual(prices[r["date"]], r["actual"])
                    self.assertTrue(0 < r["lower"] <= r["forecast"] <= r["upper"])

    def test_local_input(self):
        example = (market.ROOT / "README.md").read_text(encoding="utf-8").split("```csv\n")[1].split("```")[0]
        rows = market.private_rows(example.encode())
        self.assertEqual(len(rows), 2)
        self.assertTrue(all(row["source"] == "" for row in rows))
        html = market.render(rows)
        self.assertIn("connect-src 'none'", html)
        self.assertNotIn("example.invalid", html)

    def test_csv(self):
        row = dict(series="tanaka", date="2024-01-02", time="11:00:00",
                   bid=10, ask=11, source="https://example.org/test")
        earlier = dict(row, time="09:00:00", bid=9)
        rows = market.private_rows(market.serialize([row, earlier]))
        self.assertEqual(rows, [row])
        self.assertIn("Forecast unavailable", market.render(rows))
        for change in (dict(bid=12), dict(ask="nan"), dict(source="file:///data")):
            with self.assertRaises(ValueError):
                market.validate(dict(row, **change))

    def test_fit_failure(self):
        with patch.object(market, "train", side_effect=ValueError("failed")):
            self.assertIn("ARIMA fit failed", market.render(market.demo_rows(), demo=True))

    def test_streamlit(self):
        app = AppTest.from_file(str(market.CODE_DIR / "app.py"), default_timeout=30).run()
        self.assertFalse(app.exception)
        app.radio[0].set_value("Local research").run()
        self.assertEqual(app.session_state.quotes, [])
        app.radio[1].set_value("SGE Au99.99").run()
        for field, value in zip(app.number_input, [20., 23., 19., 22., 760.]):
            field.set_value(value)
        next(b for b in app.button if b.label == "Add observation").click().run()
        self.assertFalse(app.exception)
        self.assertEqual(len(app.session_state.quotes), 1)
        self.assertIn("Forecast unavailable", app.session_state.view)
        next(b for b in app.button if b.label == "Clear local session").click().run()
        self.assertEqual(app.session_state.quotes, [])


if __name__ == "__main__":
    unittest.main()
