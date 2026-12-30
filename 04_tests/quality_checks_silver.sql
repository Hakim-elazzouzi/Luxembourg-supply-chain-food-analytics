/*
=============================================================
Quality Checks: Silver Layer
=============================================================
Purpose:
    Proves that Silver is clean and complete: no duplicates,
    no unmapped codes, correct row counts and conversions.

Usage:
    Run after: EXEC silver.load_silver;
    If a result differs from the expectation, investigate.

Note: row counts are for the data of 30/12/2026.
=============================================================
*/

USE FoodSupplyChainDWH;
GO

-- =============================================================
-- Table: silver.eurostat_food_price
-- =============================================================

-- Row count
-- Expectation: 37678
SELECT COUNT(*) AS row_count FROM silver.eurostat_food_price;

-- Duplicates in the key columns
-- Expectation: no results
SELECT country_code, coicop18, index_code, date_key, COUNT(*) AS cnt
FROM silver.eurostat_food_price
GROUP BY country_code, coicop18, index_code, date_key
HAVING COUNT(*) > 1;

-- Empty or unmapped columns
-- Expectation: no results
SELECT *
FROM silver.eurostat_food_price
WHERE obs_value IS NULL
   OR last_update IS NULL
   OR date_key IS NULL
   OR date_key % 100 NOT BETWEEN 1 AND 12
   OR 'n/a' IN (country_code, product_group, index_code);

-- -- Data Standardization & Consistency (check each mapping by eye)
-- Expectation: 5, 13 and 4 rows
SELECT DISTINCT geo, country_code FROM silver.eurostat_food_price;
SELECT DISTINCT coicop18, product_group FROM silver.eurostat_food_price;
SELECT DISTINCT indx, index_code FROM silver.eurostat_food_price;

-- =============================================================
-- Table: silver.eurostat_comext_trade
-- =============================================================

-- Row count
-- Expectation: 83513
SELECT COUNT(*) AS row_count FROM silver.eurostat_comext_trade;

-- Duplicates in the key columns
-- Expectation: no results
SELECT reporter_code, partner_code, product, flow, date_key, COUNT(*) AS cnt
FROM silver.eurostat_comext_trade
GROUP BY reporter_code, partner_code, product, flow, date_key
HAVING COUNT(*) > 1;

-- Empty, unmapped or negative values
-- Expectation: no results
SELECT *
FROM silver.eurostat_comext_trade
WHERE value_eur IS NULL OR value_eur < 0
   OR quantity_tonnes IS NULL OR quantity_tonnes < 0
   OR last_update IS NULL
   OR date_key IS NULL
   OR 'n/a' IN (reporter_code, partner_code, product_group);

-- -- Data Standardization & Consistency
-- Expectation: 4, 5 and 10 rows
SELECT DISTINCT reporter, reporter_code FROM silver.eurostat_comext_trade;
SELECT DISTINCT partner, partner_code FROM silver.eurostat_comext_trade;
SELECT DISTINCT product, product_group FROM silver.eurostat_comext_trade;

-- Totals match Bronze (nothing lost or added by the merge)
-- Expectation: both differences are 0
SELECT
    (SELECT SUM(value_eur) FROM silver.eurostat_comext_trade)
  - (SELECT SUM(obs_value) FROM bronze.eurostat_comext_trade
     WHERE indicators = 'VALUE_IN_EUROS')            AS diff_eur,
    (SELECT SUM(quantity_tonnes) FROM silver.eurostat_comext_trade)
  - (SELECT SUM(obs_value) / 10.0 FROM bronze.eurostat_comext_trade
     WHERE indicators = 'QUANTITY_IN_100KG')         AS diff_tonnes;

-- =============================================================
-- Table: silver.faostat_production
-- =============================================================

-- Row count and converted rows
-- Expectation: 531 and 13
SELECT COUNT(*) AS row_count,
       SUM(CASE WHEN production_method = 'Converted'
                THEN 1 ELSE 0 END) AS converted_rows
FROM silver.faostat_production;

-- Duplicates (eggs must be counted once)
-- Expectation: no results
SELECT country_code, item, year, COUNT(*) AS cnt
FROM silver.faostat_production
GROUP BY country_code, item, year
HAVING COUNT(*) > 1;

-- Empty or unmapped columns
-- Expectation: no results
SELECT *
FROM silver.faostat_production
WHERE production_tonnes IS NULL OR production_tonnes <= 0
   OR conversion_factor IS NULL
   OR 'n/a' IN (country_code, product_group);
-- Data Standardization & Consistency
-- Data Standardization & Consistency
SELECT DISTINCT area, country_code FROM silver.faostat_production;
SELECT DISTINCT item, product_group FROM silver.faostat_production;
SELECT DISTINCT conversion_factor, production_method FROM silver.faostat_production;

-- Conversion consistency
-- Expectation: no results
SELECT *
FROM silver.faostat_production
WHERE ABS(production_tonnes - value * conversion_factor) > 0.01
   OR (unit = 't' AND conversion_factor <> 1);

-- Egg factors used
-- Expectation: Belgium 0.06260, France 0.06069
SELECT DISTINCT area, conversion_factor
FROM silver.faostat_production
WHERE production_method = 'Converted';
GO
