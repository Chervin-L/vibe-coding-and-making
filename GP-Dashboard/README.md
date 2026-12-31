# Aurum · East Asian gold dashboard

Compare gold prices in Japan, Hong Kong and mainland China. Explore daily retail and buyback prices, then see how an international spot forecast compares with the last close.

Both demos use synthetic prices and work without a market feed. [View the synthetic demo screenshots](images/Synthetic%20demo/).

| Choose a demo | How to start | What you can do |
|---|---|---|
| [Aurum.html](https://github.com/Chervin-L/vibe-coding-and-making/raw/refs/heads/main/GP-Dashboard/Aurum.html) | Save the file and open it in a browser. No installation needed. | Explore all four tabs, compare forecasts and export CSV files. |
| [Aurum-Research.zip](https://github.com/Chervin-L/vibe-coding-and-making/raw/refs/heads/main/GP-Dashboard/Aurum-Research.zip) | Extract the ZIP and [start the Python app](#start-the-python-app). | Explore the same demo, enter quotes, import a local CSV, refit the forecast and save an interactive HTML copy. |

If a browser displays the HTML as text, save the file as `Aurum.html` and open the saved copy.

**Dataset note** — The examples below use the author’s personal research data. The project does not include a market dataset. To explore your own prices, import a CSV in **Local research**.

## Explore the dashboard

### Markets

Select **Compare markets** and **30D**. Each line starts at 100 on the first shared date. A reading of 103 means the price rose 3% from that starting point. Switch between **Local / gram** and **USD / troy oz** to see how currency conversion changes the comparison.

![Gold price trends in Japan, Hong Kong and mainland China](images/Local%20research%20demo/markets.png)

### Brands

Filter by region and select a product to see its price history. **Buyback** is what the dealer pays. **Retail** is what the customer pays. A dash means the quote is missing. Check whether the price is per gram or per finished item before comparing products.

![Chow Sang Sang retail and buyback prices alongside daily brand quotes](images/Local%20research%20demo/brands.png)

### Forecast

Choose 1, 5, 10 or 20 trading sessions. **Price outlook** shows the ARIMA(5,1,5) estimate and its 95% prediction interval. **Backtest** compares earlier forecasts with the observed closes on 60 dates.

Compare **ARIMA** and **Last close** under mean absolute error. The smaller number indicates a smaller average miss on those dates. Switch between **Full history** and **Last 259 closes** to see how the training window affects the result.

![International gold spot forecast, prediction interval and historical errors](images/Local%20research%20demo/forecast.png)

### Data & sources

Choose a series to see its original units, dates and observations. **Export series** saves the selected table. **Export CSV** saves all observations. The Shanghai Gold Exchange close and CCB bank quotes are separate series.

![Shanghai Gold Exchange observations with daily prices and volume](images/Local%20research%20demo/sources.png)

## Start the Python app

Extract **Aurum-Research.zip** and open a terminal in the folder containing `requirements.txt` and the `code` subfolder. Use Python 3.12. The first installation may need internet access to download Python packages.

```sh
python -m pip install -r requirements.txt
python -m streamlit run code/app.py --global.developmentMode false --server.address 127.0.0.1 --browser.gatherUsageStats false
```

On Windows, after installation you can open the `code` folder and double-click **Start Aurum.cmd** instead of running the second command. Open the local address shown in the terminal if the browser does not open automatically. Press **Ctrl+C** in the terminal to stop the app.

## Use your own prices

1. Switch from **Synthetic demo** to **Local research**. This opens an empty dashboard.
2. Choose **Add a daily observation** for international spot, SGE or CCB. For other series, select **Download empty CSV template**, fill in the rows, select the file and click **Merge CSV into session**. The example CSV is for viewing the format. Its synthetic rows stay separate from your research.
3. For a new forecast, supply at least 259 distinct completed weekday sessions of `xauusd`. Fitting can take several minutes. With fewer observations you can still explore prices. Include more than 259 sessions to compare different training windows.
4. Choose **Save observations** to continue later. Import that CSV next time. **Save offline HTML** creates a standalone copy with the current observations and results.

## CSV format

Save as UTF-8 with this header. The two example rows show fictional dealer quotes. You can try them in a blank local workspace.

```csv
series,date,time,bid,ask,open,high,low,close,volume_kg,source
tanaka,2024-03-04,09:30:00,8200,8300,,,,,,
tanaka,2024-03-05,09:30:00,8250,8340,,,,,,
```

Use `YYYY-MM-DD` and optional local time `HH:MM:SS`. Leave unused fields empty. The optional `source` field holds an HTTPS reference link. The app does not fetch prices from it. For duplicate dates in a series, the latest time wins. Imported rows replace existing rows at the same time.

| Series | Required values | Unit |
|---|---|---|
| `xauusd`, `silvertrade` | open, high, low, close | USD/troy oz. Only `xauusd` feeds the forecast |
| `tanaka` | bid, ask | JPY/g |
| `bochk`, `chowsangsang`, `chowtaifook` | bid, ask | HKD/tael |
| `sge` | open, high, low, close, volume_kg | CNY/g and kg |
| `ccb`, `china_gold` | bid, ask | CNY/g |
| `chj`, `ctf_cn`, `css_cn`, `laofengxiang`, `lukfook` | ask | CNY/g |
| `ginza`, `mikimoto` | ask | JPY/item |
| `fx_jpy`, `fx_hkd`, `fx_cny` | close | Local currency per USD |

For USD comparisons, include exchange rates dated on or before each quote and no more than seven days earlier. The dashboard uses 37.429 grams per Hong Kong tael and 31.1034768 grams per troy ounce.
