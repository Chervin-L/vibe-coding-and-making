"""Walk-forward estimates for daily international spot closes in USD per troy ounce."""

import numpy as np
from statsmodels.tsa.arima.model import ARIMA
from threadpoolctl import threadpool_limits


ORDER = (5, 1, 5)
MODEL_NAME = "ARIMA(" + ",".join(map(str, ORDER)) + ")"
RECENT = 259
HORIZONS = (1, 5, 10, 20)
TEST_DAYS = 60


def fit_path(closes, steps, start_params=None):
    # Use log percentage points so the innovation variance is well scaled.
    model = ARIMA(100 * np.log(closes), order=ORDER, trend="t")
    fit = model.fit(start_params=start_params, method_kwargs={"maxiter": 600}, cov_type="none")
    if not fit.mle_retvals["converged"]:
        # Retry from neutral coefficients using only this origin's training data.
        diff = np.diff(100 * np.log(closes))
        initial = np.r_[diff.mean(), np.zeros(ORDER[0]+ORDER[2]), diff.var()]
        fit = model.fit(start_params=initial, method_kwargs={"maxiter": 600}, cov_type="none")
    if not fit.mle_retvals["converged"]:
        raise ValueError("The spot price model did not converge.")
    prediction = fit.get_forecast(steps)
    median = np.exp(prediction.predicted_mean / 100)
    low, high = np.exp(prediction.conf_int(alpha=0.05).T / 100)
    path = np.column_stack([median, low, high])
    if not np.isfinite(path).all() or (path <= 0).any():
        raise ValueError("Invalid prediction interval.")
    return path, fit.params


def research(spot):
    """Use identical target dates for every horizon, always fitting up to the origin."""
    dates, prices = zip(*spot)
    closes = np.asarray(prices, dtype=float)
    end = len(closes)
    first = end - TEST_DAYS
    max_step = max(HORIZONS)
    # Keys are the counts of observations known at the time of each fit.
    paths = {}
    params = None
    # Start each optimization at the preceding fit. No later quotes enter the backtest.
    with threadpool_limits(limits=1, user_api="blas"):
        for n in range(first - max_step + 1, end + 1):
            paths[n], params = fit_path(closes[:n], max_step, params)
    tests = {}
    for h in HORIZONS:
        rows = []
        for target in range(first, end):
            origin = target - h
            median, low, high = paths[origin + 1][h - 1]
            rows.append(dict(origin=dates[origin], date=dates[target], actual=closes[target],
                             baseline=closes[origin], forecast=median, lower=low, upper=high))
        tests[h] = rows
    forward = [dict(session=i, forecast=m, lower=lo, upper=hi)
               for i, (m, lo, hi) in enumerate(paths[end], 1)]
    return {"name": MODEL_NAME, "path": forward, "tests": tests}


def compare(spot):
    return {"full": research(spot), "recent": research(spot[-RECENT:])}
