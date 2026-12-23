# Raw data (not stored in this repository)

The raw files are too large to include (the trade file is about 45 MB). Get them with **one** of these two options and keep them in this folder.

| Save as | Dataset | Rows | Period |
|---|---|---|---|
| `eurostat_food_price_raw.csv` | Eurostat `prc_fpmt_m` | 38,168 | 2005-01 to 2026-11 |
| `eurostat_comext_trade_raw.csv` | Eurostat Comext `ds-045409` | 167,026 | 2005-01 to 2026-09 |
| `faostat_production_raw.csv` | FAOSTAT QCL | 597 | 2005 to 2024 |

Row counts describe the manual download used in this project. A later download can return more rows or revised values.

- **Option A: Python scripts** (automatic)
- **Option B: Manual download** (choose the filters in the browser)

---

# Option A: Python scripts

The scripts are in [`03_scripts/python/extract`](../../03_scripts/python/extract). Run all commands from the repository root.

**1. Install the packages**

```bash
pip install requests pandas python-dotenv
```

**2. Add your FAOSTAT login** (only needed for production data)

Create a free account on [FAOSTAT](https://www.fao.org/faostat/) with your email. Then copy `03_scripts/python/.env.example` to `.env` in the same folder and replace the example values:

```
FAOSTAT_USER=your_faostat_email@example.com
FAOSTAT_PASSWORD=your_password
```

`.env` is ignored by Git. Never commit your real password.

**3. Run the scripts**

```bash
python 03_scripts/python/extract/eurostat_extract_food_prices.py
python 03_scripts/python/extract/eurostat_extract_food_trade.py
python 03_scripts/python/extract/faostat_extract_production_api.py
```

The Eurostat scripts need no login. They download from 2005-01 up to the latest month available.

---

# Option B: Manual download

Use the filters below and save each file with the exact name in the table above.

## 1. Food prices

Source: [Eurostat Data Browser](https://ec.europa.eu/eurostat/databrowser/), dataset `prc_fpmt_m`. Format: SDMX-CSV (flat, one row per observation).

| Filter | Selection |
|---|---|
| Time frequency | Monthly |
| Unit of measure | Index, 2025=100 |
| Index (4) | Agricultural commodity price index; Harmonised index of consumer prices; Import price index; Producer price index |
| Geopolitical entity (5) | Belgium; Germany; France; Luxembourg; European Union - 27 countries (from 2020) |
| Time | From 2005-01 |

Food categories (13): Food; Cereals (ND); Bread; Other bakery products; Macaroni, noodles, couscous and similar pasta products (ND); Meat, fresh, chilled or frozen (ND); Fish and other seafood (ND); Milk, other dairy products and eggs (ND); Oils and fats (ND); Fruits and nuts (ND); Vegetables, tubers, plantains, cooking bananas and pulses (ND); Coffee and coffee substitutes (ND); Tea, maté and other plant-derived products for infusion (ND).

## 2. Trade

Source: Eurostat Comext, "EU trade since 1988 by HS2-4-6 and CN8" (`ds-045409`). Format: SDMX-CSV (flat).

| Filter | Selection |
|---|---|
| Time frequency | Monthly only |
| Reporter (4) | Belgium; Germany; France; Luxembourg |
| Partner (5) | Belgium; Germany; France; Luxembourg; All countries of the world |
| Product (10 HS chapters) | 02, 03, 04, 07, 08, 09, 10, 11, 15, 19 |
| Flow | Import; Export |
| Indicators | VALUE_IN_EUROS; QUANTITY_IN_100KG |
| Time | From 2005-01 |

| Chapter | Content |
|---|---|
| 02 | Meat |
| 03 | Fish and seafood |
| 04 | Dairy, eggs, honey |
| 07 | Vegetables |
| 08 | Fruit and nuts |
| 09 | Coffee, tea, maté and spices |
| 10 | Cereals |
| 11 | Milling products |
| 15 | Fats and oils |
| 19 | Preparations of cereals |

- Do not mix monthly and annual data: it creates duplicate rows.
- Leave out `SUPPLEMENTARY_QUANTITY`: its unit differs between chapters.
- The export limit is 750,000 cells, so narrow the selection before downloading.

## 3. Production

Source: [FAOSTAT](https://www.fao.org/faostat/), Crops and livestock products (QCL).

| Filter | Selection |
|---|---|
| Countries | Belgium; France; Germany; Luxembourg |
| Element | Production |
| Years | 2005 to 2024 |
| Items Aggregated tab | Cereals, primary; Fruit Primary; Vegetables Primary; Meat, Total; Oilcrops, Oil Equivalent |
| Items tab | Raw milk of cattle; Hen eggs in shell, fresh |

- Tick the "+ (Total)" line, not the "> (List)" line.
- Hen eggs come in two units (tonnes and thousands of eggs). The load step handles this so eggs are counted once.
- Oilcrops data ends in 2017.

## Check after downloading

Check the row count and the first and last period of each file against the first table.
