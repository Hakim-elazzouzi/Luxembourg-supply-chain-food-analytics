# Luxembourg & Neighbors: Food Price and Import Dependency Analytics

An end-to-end analytics project on how dependent Luxembourg is on food imports from Belgium, France and Germany, and whether that dependency shows up in food prices. It goes from public APIs to a SQL Server warehouse (Bronze, Silver, Gold) and a five-page Power BI report.

![Overview](05_power_bi/report_pages/01_overview.png)

## Main question

> How dependent is Luxembourg on food imports from Belgium, France and Germany, and does that dependency show up in consumer food prices compared with the rest of the EU?

## Key findings

| # | Finding |
|---|---|
| 1 | The three neighbors supplied **79.9%** of Luxembourg's food imports in 2025: France 43.3%, Belgium 37.9%, Germany 18.9%. |
| 2 | France supplied **71.5%** of the dairy and eggs imported from the neighbors in 2025. Yet Luxembourg is a net exporter of dairy and produced about **254%** of its apparent consumption in 2024. |
| 3 | Overall, Luxembourg is a **net food importer**: EUR 1,770.6M imported and EUR 1,061.9M exported in 2025. |
| 4 | Outside dairy, self-sufficiency is low (2024): cereals 53%, meat 51%, vegetables 21%, fruit and nuts 18%. |
| 5 | Food prices rose **76.0%** in Luxembourg from 2005 to 2025, less than the EU-27 (83.7%). |
| 6 | In France and Germany, a 1 point rise in import price change goes with about **0.41** points in consumer price change (r = 0.60, n = 153). |
| 7 | Self-sufficiency shows **no clear link** with consumer price changes. |

These are associations, not proof of cause.

## Business questions

Answered in SQL on the Gold views: [`business_questions.sql`](03_scripts/sql/analytics/business_questions.sql).

1. How self-sufficient is each country, by category and year?
2. Where does Luxembourg import from, by category and year?
3. Where does Luxembourg import from, by year?
4. Where does Luxembourg export to, by category and year?
5. Where does Luxembourg export to, by year?
6. How have food prices changed, by country and category?
7. Is each country a net importer or exporter?
8. Do consumer prices move with import prices?
9. How did food prices change from farm to shop?

### Farm to shop: food price change, 2021 to 2025

| Country | Farm (ACPI) | Producer (PPI) | Import (IPI) | Shop (HICP) |
|---|---|---|---|---|
| France | +17% | +31% | +32% | +23% |
| Germany | +32% | +35% | +43% | +33% |
| EU-27 | +29% | +31% | +34% | +33% |
| Belgium | +27% | +37% | no data | +31% |
| Luxembourg | +44% | no data | no data | +24% |

Each index covers a different basket, so this compares changes and does not show cause.

## Architecture

![Data architecture](02_docs/data_architecture.png)

| Layer | Content | Objects |
|---|---|---|
| Bronze | Source files as received | 3 tables |
| Silver | Cleaned and standardized | 3 tables |
| Gold | Star schema for reporting | 6 views |

| Data flow | Data integration |
|---|---|
| ![Data flow](02_docs/data_flow.png) | ![Data integration](02_docs/data_integration.png) |

## Data model

![Data model](02_docs/data_model.png)

Every column and rule is described in the [data catalog](02_docs/data_catalog.md).

## Data sources

| Source | Dataset | Content | Bronze rows | Period |
|---|---|---|---|---|
| Eurostat Food Price Monitoring Tool | `prc_fpmt_m` | Monthly price indices, 2025 = 100 | 38,168 | 2005-01 to 2026-11 |
| Eurostat Comext | `ds-045409` | Monthly trade in euros and 100 kg | 167,026 | 2005-01 to 2026-09 |
| FAOSTAT | Crops and livestock products (QCL) | Yearly production | 597 | 2005 to 2024 |

How to get the files: [`01_datasets/README.md`](01_datasets/README.md).

## Main transformations

- **Standardization:** three classification systems (COICOP, HS chapters, FAOSTAT items) mapped to one list of product groups.
- **Trade:** euros and quantity arrive on separate rows and become one row, with quantity in tonnes.
- **No double counting:** `WORLD` is already the total of all partners.
- **Missing values:** 490 confidential price values are excluded, not filled.
- **Eggs counted once:** see below.

### Egg conversion

FAOSTAT reports hen eggs in tonnes and in thousands of eggs. Tonnes are used wherever they exist. Where only a count exists, it is converted with the country's own factor:

$$factor = \frac{1}{n}\sum_{y=1}^{n}\frac{tonnes_y}{thousand\ eggs_y}$$

$$tonnes = thousand\ eggs \times factor$$

where *n* is the number of years reporting both units (2005-2017).

| Country | Factor (t per 1,000 eggs) | Egg weight | Converted years |
|---|---|---|---|
| Belgium | 0.06260 | about 62.6 g | 2018-2024 |
| France | 0.06069 | about 60.7 g | 2018-2023 |

Example, Belgium 2018: 1,722,753 × 0.06260 = 107,844 tonnes. The 66 duplicate count rows are dropped (597 rows become 531).

## Power BI report

Five pages: Overview, Imports, Self-sufficiency, Price vs dependency, About. See the [report folder](05_power_bi/) and its [DAX measures](05_power_bi/dax_measures.md). The `.pbix` file is available on request.

## Three methods, one dataset

The same source data is prepared in three ways, to show the same problem solved with different tools.

| # | Method | What it does | Folder | Status |
|---|---|---|---|---|
| 1 | **Power Query** | Cleans and keys the three files, then loads a SQL star schema | [`03_scripts/power_query`](03_scripts/power_query) | Done (first version) |
| 2 | **SQL data warehouse** | Bronze, Silver and Gold layers; the current source of the report | [`03_scripts/sql`](03_scripts/sql) | Done |
| 3 | **Python** | Extracts the data from the APIs; cleaning will follow | [`03_scripts/python`](03_scripts/python) | Coming (extraction done) |

## How to run the warehouse (method 2)

1. Get the source files into `01_datasets/` (Python scripts or manual download).
2. In SQL Server, run `init_database.sql`.
3. Run `ddl_bronze.sql` and `proc_load_bronze.sql` (set your file paths), then `EXEC bronze.load_bronze;`
4. Run `ddl_silver.sql` and `proc_load_silver.sql`, then `EXEC silver.load_silver;`
5. Run `ddl_gold.sql`.
6. Check each layer with the scripts in [`04_tests`](04_tests).

## Limitations

- Price indices are 2025 = 100: they show price change, not which country is more expensive.
- There is no import price index for Luxembourg or Belgium, and no producer price index for Luxembourg.
- Imports by partner show where goods were shipped from, not necessarily where they were produced.
- Production ends in 2024. The 2026 trade and price data is partial.
- Egg conversion is an estimate, and France's 2024 dairy is milk only.

Full list, and the problems solved along the way: [data limitations](02_docs/data_limitations.md).

## Repository structure

```
01_datasets/     source files (not uploaded) and download guide
02_docs/         diagrams, data catalog, limitations
03_scripts/      power_query/, python/, sql/
04_tests/        quality checks for Bronze, Silver, Gold
05_power_bi/     report pages and DAX measures
```

## Tools

SQL Server (T-SQL), Python, Power Query, Power BI (DAX), draw.io.

## Author

**Hakim El Azzouzi**

## License and data attribution

Code and documentation: [MIT License](LICENSE). The datasets belong to Eurostat and FAO, whose terms of use apply.
