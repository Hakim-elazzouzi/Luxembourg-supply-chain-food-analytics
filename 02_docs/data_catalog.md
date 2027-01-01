# Data Catalog: Gold Layer

The Gold layer is a star schema of views in `FoodSupplyChainDWH`: three dimensions and three facts.

## General rules

- Facts hold keys and measures. Names come from the dimensions.
- `WORLD` is the total of all partners. Never add it to individual partners.
- Never join two facts directly. First aggregate both to the same level.
- Price indices are averaged, never summed. 2025 = 100 for every country, so they show price change, not price level.
- Production is yearly; price and trade are monthly.

---

## gold.dim_country

One row per country or area (6 rows).

| Column | Type | Description | Example |
|---|---|---|---|
| country_key | INT | Unique key | 1 |
| country_code | VARCHAR | Short code: LU, BE, FR, DE, EU27, WORLD | LU |
| country_name | VARCHAR | Full name | Luxembourg |
| country_role | VARCHAR | Focus, Neighbor, Reference or Trade partner only | Focus |

Rules: `EU27` appears only in price data. `WORLD` appears only as a trade partner.

## gold.dim_product_category

One row per product group (10 rows).

| Column | Type | Description | Example |
|---|---|---|---|
| product_key | INT | Unique key | 3 |
| product_group | VARCHAR | Common group shared by the three sources | Dairy & Eggs |

| Group | Price (COICOP) | Trade (HS chapters) | Production (FAOSTAT) |
|---|---|---|---|
| Meat | Meat | 02 | Meat, Total |
| Fish & Seafood | Fish and other seafood | 03 | none |
| Dairy & Eggs | Milk, dairy products and eggs | 04 | Raw milk of cattle, Hen eggs |
| Oils & Fats | Oils and fats | 15 | Oilcrops, Oil Equivalent |
| Fruit & Nuts | Fruits and nuts | 08 | Fruit Primary |
| Vegetables | Vegetables and pulses | 07 | Vegetables Primary |
| Cereals | Cereals | 10 | Cereals, primary |
| Bread & Bakery | Bread, other bakery, pasta | 11, 19 | none |
| Coffee & Tea | Coffee, tea | 09 | none |
| All Food | Food | none | none |

Rules: HS 11 includes flour, malt and starch. HS 09 also includes spices. HS 04 also includes honey.

## gold.dim_date

One row per month found in price or trade data.

| Column | Type | Description | Example |
|---|---|---|---|
| date_key | INT | Unique key, YYYYMM | 202503 |
| year | INT | Calendar year | 2025 |
| month | INT | Month number, 1 to 12 | 3 |
| month_name | NVARCHAR | English month name | March |
| quarter | INT | Quarter, 1 to 4 | 1 |

Rule: the latest year is partial. Do not compare it with full years.

---

## gold.fact_food_price

One row per month, country, product group and index type.

| Column | Type | Description | Example |
|---|---|---|---|
| date_key | INT | Links to dim_date | 200501 |
| country_key | INT | Links to dim_country | 1 |
| product_key | INT | Links to dim_product_category | 1 |
| index_code | NVARCHAR | ACPI (farm), PPI (producer), IPI (import), HICP (consumer) | HICP |
| index_value | DECIMAL | Price index, 2025 = 100 | 71.60 |

Rules:
- Always filter to one `index_code`.
- Bread & Bakery and Coffee & Tea are a simple average of their sub-indices, not an official Eurostat index.
- Confidential values (some French and German import and producer prices) are excluded.
- Not every country has all four index types.

## gold.fact_trade

One row per month, reporter, partner, product group and flow.

| Column | Type | Description | Example |
|---|---|---|---|
| date_key | INT | Links to dim_date | 200808 |
| reporter_key | INT | Country that declares the trade (dim_country) | 3 |
| partner_key | INT | Country traded with (dim_country) | 2 |
| product_key | INT | Links to dim_product_category | 2 |
| flow | NVARCHAR | IMPORT or EXPORT, seen from the reporter | EXPORT |
| value_eur | DECIMAL | Value in euros | 7076221.00 |
| quantity_tonnes | DECIMAL | Quantity in tonnes (100 kg units / 10) | 1075.200 |

Rules:
- Imports show where goods were shipped from, not necessarily where they were produced.
- Two reporters may declare different values for the same trade.

## gold.fact_production

One row per year, country and product group.

| Column | Type | Description | Example |
|---|---|---|---|
| year | INT | Production year | 2005 |
| country_key | INT | Links to dim_country | 1 |
| product_key | INT | Links to dim_product_category | 3 |
| production_tonnes | DECIMAL | Total production in tonnes | 271134.97 |
| converted_tonnes | DECIMAL | Part of the total estimated from egg counts | 0.00 |

Rules:
- Eggs are counted once: tonnes are used where they exist, otherwise the count is converted.
- factor = average of (tonnes / thousand eggs) over the years with both units. Belgium 0.06260 (2018-2024), France 0.06069 (2018-2023).
- France has no egg data for 2024, so its Dairy & Eggs is milk only.
- Groups without a FAOSTAT series have no rows. Oils & Fats ends in 2017: a missing year is not zero.
