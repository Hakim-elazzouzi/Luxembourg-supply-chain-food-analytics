/*
=============================================================
Quality Checks: Bronze Layer
=============================================================
Purpose:
    Checks the raw data to decide what Silver must clean.
    These queries only read data.

Results for eurostat_food_price (29/12/2026):
    geo         : 5 countries/areas, to map to country codes
    coicop18    : 13 categories, to map to product groups
    indx        : 4 index types, to map to short codes
    time_period : text (YYYY-MM), to turn into date_key
    last_update : text (dd/mm/yy), to turn into a date
    obs_value   : 490 NULLs, all confidential (C), excluded
                  in Silver. No zero or negative values.
    Keys        : no duplicates, no unwanted spaces.
Results for eurostat_comext_trade (30/12/2026):
    reporter, partner, product : long labels, to map to codes
    indicators  : euros and 100 kg on separate rows, to merge
                  into one row per trade
    obs_value   : 3 zero quantities (kept), no NULLs or negatives
    Keys        : no duplicates, no trades with one measure

Results for faostat_production (30/12/2026):
    area, item  : to map to codes and product groups
    unit        : eggs in t and 1000 No, Silver counts them once
    value       : no NULL, zero or negative values
    Keys        : no duplicates

Note: update these results after each new data download.
=============================================================
*/

USE FoodSupplyChainDWH;
GO

-- =============================================================
-- Table: bronze.eurostat_food_price
-- =============================================================

-- Duplicates in the key columns
-- Expectation: no results
SELECT geo, coicop18, indx, time_period, COUNT(*) AS count_duplicates
FROM bronze.eurostat_food_price
GROUP BY geo, coicop18, indx, time_period
HAVING COUNT(*) > 1;

-- Missing values
-- Expectation: 490
SELECT COUNT(*) AS missing_values
FROM bronze.eurostat_food_price
WHERE obs_value IS NULL;
-- Check for Missing, Zero, and negative values
-- Expectation: 490 Missing values
SELECT
    SUM(CASE WHEN obs_value IS NULL THEN 1 ELSE 0 END) AS missing_values,
    SUM(CASE WHEN obs_value <= 0 THEN 1 ELSE 0 END)    AS zero_or_negative
FROM bronze.eurostat_food_price;

-- Where are the missing values, and why?
SELECT geo, indx, obs_flag, conf_status,
       COUNT(*) AS missing_values,
       MIN(time_period) AS first_month,
       MAX(time_period) AS last_month
FROM bronze.eurostat_food_price
WHERE obs_value IS NULL
GROUP BY geo, indx, obs_flag, conf_status
ORDER BY missing_values DESC;

-- Unwanted spaces (DATALENGTH also catches trailing spaces)
-- Expectation: no results
SELECT geo, coicop18, indx
FROM bronze.eurostat_food_price
WHERE DATALENGTH(geo)      <> DATALENGTH(TRIM(geo))
   OR DATALENGTH(coicop18) <> DATALENGTH(TRIM(coicop18))
   OR DATALENGTH(indx)     <> DATALENGTH(TRIM(indx));

-- Zero or negative values
-- Expectation: no results
SELECT *
FROM bronze.eurostat_food_price
WHERE obs_value <= 0;

-- -- Data Standardization & Consistency
SELECT DISTINCT geo FROM bronze.eurostat_food_price ORDER BY geo;
SELECT DISTINCT coicop18 FROM bronze.eurostat_food_price ORDER BY coicop18;
SELECT DISTINCT indx FROM bronze.eurostat_food_price ORDER BY indx;
SELECT DISTINCT unit FROM bronze.eurostat_food_price;
GO

-- =============================================================
-- Table: bronze.eurostat_comext_trade
-- =============================================================

-- Duplicates in the key columns
-- Expectation: No results
SELECT
    reporter, partner, product, flow,
    indicators, time_period,
    COUNT(*) AS count_duplicates
FROM bronze.eurostat_comext_trade
GROUP BY reporter, partner, product, flow,
    indicators, time_period
HAVING COUNT(*) > 1

-- Check for Missing values
-- Expectation: No Results
SELECT COUNT(*) AS missing_values
FROM bronze.eurostat_comext_trade
WHERE obs_value IS NULL;
-- Check for Missing, Zero, and negative values
-- Expectation: 3 zero values 
SELECT
    SUM(CASE WHEN obs_value IS NULL THEN 1 ELSE 0 END) AS missing_values,
    SUM(CASE WHEN obs_value = 0 THEN 1 ELSE 0 END)     AS zero_values,
    SUM(CASE WHEN obs_value < 0 THEN 1 ELSE 0 END)     AS negative_values
FROM bronze.eurostat_comext_trade;

-- Where are the zero values, and why?
SELECT 
       reporter, partner, product, flow,
       indicators, time_period, obs_value,
       COUNT(*) AS zero_values,
       MIN(time_period) AS first_month,
       MAX(time_period) AS last_month
FROM bronze.eurostat_comext_trade
WHERE obs_value = 0
GROUP BY reporter, partner, product, flow,
    indicators, time_period, obs_value
ORDER BY zero_values DESC;

-- -- Data Standardization & Consistency
-- Expectation : reporter (4), partner (5), product (10) , flow (2)  and indicators (2)
SELECT DISTINCT reporter   FROM bronze.eurostat_comext_trade;
SELECT DISTINCT partner    FROM bronze.eurostat_comext_trade;
SELECT DISTINCT product    FROM bronze.eurostat_comext_trade;
SELECT DISTINCT flow       FROM bronze.eurostat_comext_trade;
SELECT DISTINCT indicators FROM bronze.eurostat_comext_trade;

-- Check Trades Measures
-- Expectation : A complete trade has 2 rows, one for euros and one for kilograms
SELECT COUNT(*) AS one_measure_only
FROM (
    SELECT reporter, partner, product, flow, time_period
    FROM bronze.eurostat_comext_trade
    GROUP BY reporter, partner, product, flow, time_period
    HAVING COUNT(*) = 1
) t;

-- =============================================================
-- Table: bronze.faostat_production
-- =============================================================

-- Duplicates in the key columns
-- Expectation: No results

SELECT area, item, year, unit, COUNT(*) AS cnt
FROM bronze.faostat_production
GROUP BY area, item, year, unit
HAVING COUNT(*) > 1;

-- Missing values
-- Expectation: No Results
SELECT COUNT(*) AS missing_values
FROM bronze.faostat_production
WHERE value IS NULL;
-- Check for Missing, Zero, and negative values
-- Expectation: No Results
SELECT
    SUM(CASE WHEN value IS NULL THEN 1 ELSE 0 END) AS missing_values,
    SUM(CASE WHEN value = 0 THEN 1 ELSE 0 END)     AS zero_values,
    SUM(CASE WHEN value < 0 THEN 1 ELSE 0 END)     AS negative_values
FROM bronze.faostat_production;

-- Data Standardization & Consistency
-- Expectation : area (4), item (7), and unit (2)
SELECT DISTINCT area FROM bronze.faostat_production;
SELECT DISTINCT item FROM bronze.faostat_production;
SELECT DISTINCT unit FROM bronze.faostat_production;

-- Check Egg rows by country and unit
SELECT area, unit, COUNT(*) AS row_count,
       MIN(year) AS first_year, MAX(year) AS last_year
FROM bronze.faostat_production
WHERE item LIKE 'Hen eggs%'
GROUP BY area, unit
ORDER BY area, unit;
