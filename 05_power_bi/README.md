# Power BI Report

Interactive report on Luxembourg's food imports, self-sufficiency and food prices, compared with Belgium, France, Germany and the EU-27. It is built on the `gold` views of the SQL Server warehouse.

## Files

| File | Content |
|---|---|
| [`dax_measures.md`](dax_measures.md) | All measures, with their meaning and limits |
| `report_pages/` | Screenshots of the five pages |

The report file (`.pbix`) and its theme are not published. They are available on request.

## Pages

### 1. Overview
How have food prices and trade changed compared with the neighbors?

![Overview](report_pages/01_overview.PNG)

### 2. Imports
Which neighbor does Luxembourg depend on, and for what?

![Imports](report_pages/02_imports.PNG)

### 3. Self-sufficiency
How much can each country cover from its own production?

![Self-sufficiency](report_pages/03_self_sufficiency.PNG)

### 4. Price vs dependency
Do dependency and import prices go together with consumer prices?

![Price vs dependency](report_pages/04_price_vs_dependency.PNG)

### 5. About
Sources and limitations.

![About](report_pages/05_about.PNG)

## Data model

Three fact views (price, trade, production) and three dimension views (country, product, date). A `Dim_Year` table created in Power BI lets one year filter apply to all three facts.

## Good to know

- Price indices use 2025 = 100: they compare price change, not price levels.
- The price transmission test covers France and Germany only.
- Production data ends in 2024, and the latest trade and price year is partial.
