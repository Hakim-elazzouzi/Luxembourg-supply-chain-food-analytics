/*
=============================================================
Quality Checks: Gold Layer
=============================================================
Purpose:
    Proves that Gold is clean and complete: unique dimension
    keys, no missing keys in the facts, and one row per key.

Usage:
    Run after: ddl_gold.sql
    If a result differs from the expectation, investigate.

Note: row counts are for the data of 31/12/2026.
=============================================================
*/

USE FoodSupplyChainDWH;
GO

-- ====================================================================
-- Checking dimensions: unique keys
-- Expectation: no results
-- ====================================================================
SELECT country_key FROM gold.dim_country
GROUP BY country_key HAVING COUNT(*) > 1;

SELECT product_key FROM gold.dim_product_category
GROUP BY product_key HAVING COUNT(*) > 1;

SELECT date_key FROM gold.dim_date
GROUP BY date_key HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.fact_food_price'
-- Expectation: missing_keys = 0
-- ====================================================================
SELECT COUNT(*) AS row_count,
       SUM(CASE WHEN d.date_key IS NULL OR f.country_key IS NULL
                  OR f.product_key IS NULL
                THEN 1 ELSE 0 END) AS missing_keys
FROM gold.fact_food_price f
LEFT JOIN gold.dim_date d ON f.date_key = d.date_key;

-- One row per key
-- Expectation: no results
SELECT date_key, country_key, product_key, index_code
FROM gold.fact_food_price
GROUP BY date_key, country_key, product_key, index_code
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.fact_trade'
-- Expectation: row_count = 75161, missing_keys = 0
-- ====================================================================
SELECT COUNT(*) AS row_count,
       SUM(CASE WHEN d.date_key IS NULL OR f.reporter_key IS NULL
                  OR f.partner_key IS NULL OR f.product_key IS NULL
                THEN 1 ELSE 0 END) AS missing_keys
FROM gold.fact_trade f
LEFT JOIN gold.dim_date d ON f.date_key = d.date_key;

-- One row per key
-- Expectation: no results
SELECT date_key, reporter_key, partner_key, product_key, flow
FROM gold.fact_trade
GROUP BY date_key, reporter_key, partner_key, product_key, flow
HAVING COUNT(*) > 1;

-- ====================================================================
-- Checking 'gold.fact_production'
-- Expectation: row_count = 452, missing_keys = 0
-- ====================================================================
SELECT COUNT(*) AS row_count,
       SUM(CASE WHEN country_key IS NULL OR product_key IS NULL
                THEN 1 ELSE 0 END) AS missing_keys
FROM gold.fact_production;

-- One row per key
-- Expectation: no results
SELECT year, country_key, product_key
FROM gold.fact_production
GROUP BY year, country_key, product_key
HAVING COUNT(*) > 1;
GO
