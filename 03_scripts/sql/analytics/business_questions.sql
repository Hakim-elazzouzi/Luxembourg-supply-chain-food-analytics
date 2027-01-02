/*
=============================================================
Business Questions (Gold Layer)
=============================================================
Purpose:
    Answers the project questions using the 'gold' views.
    Run one query at a time. These queries only read data.

Main Questions:
-- Q1. How self-sufficient is each country, by category and year?
-- Q2. Where does Luxembourg import from, by category and year?
-- Q3. Where does Luxembourg import from, by year?
-- Q4. Where does Luxembourg export to, by category and year?
-- Q5. Where does Luxembourg export to, by year?
-- Q6. How have food prices changed, by country and category?
-- Q7. Is each country a net importer or exporter?
-- Q8. Do consumer prices move with import prices?
-- Q9. How did food prices change from farm to shop (2021 to 2025)?

Notes:
    - The latest year is partial: comparisons stop at 2025.
    - Production data ends in 2024.
    - WORLD is already the total of all partners.
=============================================================
*/

USE FoodSupplyChainDWH;
GO

-- =============================================================
-- Q1. How self-sufficient is each country, by category and year?
-- =============================================================
-- production / (production + imports - exports)
WITH trade AS (
    SELECT t.reporter_key, t.product_key, d.year,
           SUM(CASE WHEN t.flow = 'IMPORT' THEN t.quantity_tonnes ELSE 0 END) AS import_t,
           SUM(CASE WHEN t.flow = 'EXPORT' THEN t.quantity_tonnes ELSE 0 END) AS export_t
    FROM gold.fact_trade t
    JOIN gold.dim_date d    ON t.date_key = d.date_key
    JOIN gold.dim_country w ON t.partner_key = w.country_key
    WHERE w.country_code = 'WORLD' AND d.year <= 2024
    GROUP BY t.reporter_key, t.product_key, d.year
),
supply AS (
    SELECT c.country_name, p.product_group, tr.year, tr.import_t, tr.export_t,
           -- no FAOSTAT series: 0. Missing year: NULL, not zero
           CASE WHEN p.product_group IN ('Fish & Seafood', 'Bread & Bakery', 'Coffee & Tea')
                THEN 0 ELSE pr.production_tonnes END AS production_t
    FROM trade tr
    JOIN gold.dim_country c          ON tr.reporter_key = c.country_key
    JOIN gold.dim_product_category p ON tr.product_key = p.product_key
    LEFT JOIN gold.fact_production pr
        ON  pr.country_key = tr.reporter_key
        AND pr.product_key = tr.product_key
        AND pr.year = tr.year
)
SELECT country_name, product_group, year, production_t, import_t, export_t,
       CAST(100.0 * production_t
            / NULLIF(production_t + import_t - export_t, 0) AS DECIMAL(10,1)) AS self_sufficiency_pct
FROM supply
ORDER BY country_name, product_group, year;

-- =============================================================
-- Q2. Where does Luxembourg import from, by category and year?
-- =============================================================
SELECT pt.country_name AS partner, p.product_group, d.year,
       SUM(t.value_eur) AS import_value_eur
FROM gold.fact_trade t
JOIN gold.dim_country r  ON t.reporter_key = r.country_key
JOIN gold.dim_country pt ON t.partner_key = pt.country_key
JOIN gold.dim_date d     ON t.date_key = d.date_key
JOIN gold.dim_product_category p ON t.product_key = p.product_key
WHERE r.country_code = 'LU'
  AND t.flow = 'IMPORT'
  AND pt.country_code <> 'WORLD'
GROUP BY pt.country_name, p.product_group, d.year
ORDER BY d.year DESC, p.product_group, import_value_eur DESC;

-- =============================================================
-- Q3. Where does Luxembourg import from, by year?
-- =============================================================
SELECT pt.country_name AS partner, d.year,
       SUM(t.value_eur) AS import_value_eur
FROM gold.fact_trade t
JOIN gold.dim_country r  ON t.reporter_key = r.country_key
JOIN gold.dim_country pt ON t.partner_key = pt.country_key
JOIN gold.dim_date d     ON t.date_key = d.date_key
WHERE r.country_code = 'LU'
  AND t.flow = 'IMPORT'
  AND pt.country_code <> 'WORLD'
GROUP BY pt.country_name, d.year
ORDER BY d.year DESC, import_value_eur DESC;

-- =============================================================
-- Q4. Where does Luxembourg export to, by category and year?
-- =============================================================
SELECT pt.country_name AS partner, p.product_group, d.year,
       SUM(t.value_eur) AS export_value_eur
FROM gold.fact_trade t
JOIN gold.dim_country r  ON t.reporter_key = r.country_key
JOIN gold.dim_country pt ON t.partner_key = pt.country_key
JOIN gold.dim_date d     ON t.date_key = d.date_key
JOIN gold.dim_product_category p ON t.product_key = p.product_key
WHERE r.country_code = 'LU'
  AND t.flow = 'EXPORT'
  AND pt.country_code <> 'WORLD'
GROUP BY pt.country_name, p.product_group, d.year
ORDER BY d.year DESC, p.product_group, export_value_eur DESC;

-- =============================================================
-- Q5. Where does Luxembourg export to, by year?
-- =============================================================
SELECT pt.country_name AS partner, d.year,
       SUM(t.value_eur) AS export_value_eur
FROM gold.fact_trade t
JOIN gold.dim_country r  ON t.reporter_key = r.country_key
JOIN gold.dim_country pt ON t.partner_key = pt.country_key
JOIN gold.dim_date d     ON t.date_key = d.date_key
WHERE r.country_code = 'LU'
  AND t.flow = 'EXPORT'
  AND pt.country_code <> 'WORLD'
GROUP BY pt.country_name, d.year
ORDER BY d.year DESC, export_value_eur DESC;

-- =============================================================
-- Q6. How have food prices changed, by country and category?
-- =============================================================
-- 2025 = 100: shows price change, not which country is more expensive
SELECT c.country_name, p.product_group, f.index_code, d.year,
       CAST(AVG(f.index_value) AS DECIMAL(10,2)) AS avg_index
FROM gold.fact_food_price f
JOIN gold.dim_country c          ON f.country_key = c.country_key
JOIN gold.dim_product_category p ON f.product_key = p.product_key
JOIN gold.dim_date d             ON f.date_key = d.date_key
WHERE d.year <= 2025
GROUP BY c.country_name, p.product_group, f.index_code, d.year
ORDER BY c.country_name, p.product_group, f.index_code, d.year;

-- =============================================================
-- Q7. Is each country a net importer or exporter?
-- =============================================================
-- positive = net importer, negative = net exporter
SELECT c.country_name, p.product_group, d.year,
       SUM(CASE WHEN t.flow = 'IMPORT' THEN t.value_eur ELSE 0 END) AS imports_eur,
       SUM(CASE WHEN t.flow = 'EXPORT' THEN t.value_eur ELSE 0 END) AS exports_eur,
       SUM(CASE WHEN t.flow = 'IMPORT' THEN t.value_eur ELSE -t.value_eur END) AS net_balance_eur
FROM gold.fact_trade t
JOIN gold.dim_country c          ON t.reporter_key = c.country_key
JOIN gold.dim_country w          ON t.partner_key = w.country_key
JOIN gold.dim_product_category p ON t.product_key = p.product_key
JOIN gold.dim_date d             ON t.date_key = d.date_key
WHERE w.country_code = 'WORLD'
GROUP BY c.country_name, p.product_group, d.year
ORDER BY c.country_name, p.product_group, d.year;

-- =============================================================
-- Q8. Do consumer prices move with import prices?
-- =============================================================
-- Only France and Germany have import price data (association, not cause)
WITH yearly AS (
    SELECT c.country_name, p.product_group, d.year,
           AVG(CASE WHEN f.index_code = 'IPI'  THEN f.index_value END) AS ipi,
           AVG(CASE WHEN f.index_code = 'HICP' THEN f.index_value END) AS hicp
    FROM gold.fact_food_price f
    JOIN gold.dim_country c          ON f.country_key = c.country_key
    JOIN gold.dim_product_category p ON f.product_key = p.product_key
    JOIN gold.dim_date d             ON f.date_key = d.date_key
    WHERE d.year <= 2025 AND c.country_code <> 'EU27'
    GROUP BY c.country_name, p.product_group, d.year
),
lagged AS (
    SELECT *,
           LAG(year) OVER (PARTITION BY country_name, product_group ORDER BY year) AS prev_year,
           LAG(ipi)  OVER (PARTITION BY country_name, product_group ORDER BY year) AS prev_ipi,
           LAG(hicp) OVER (PARTITION BY country_name, product_group ORDER BY year) AS prev_hicp
    FROM yearly
)
SELECT country_name, product_group, year,
       CAST(100.0 * (ipi  / NULLIF(prev_ipi, 0)  - 1) AS DECIMAL(10,2)) AS import_price_change_pct,
       CAST(100.0 * (hicp / NULLIF(prev_hicp, 0) - 1) AS DECIMAL(10,2)) AS consumer_price_change_pct
FROM lagged
WHERE prev_year = year - 1
  AND ipi IS NOT NULL AND prev_ipi IS NOT NULL
  AND hicp IS NOT NULL AND prev_hicp IS NOT NULL
ORDER BY country_name, product_group, year;

-- =============================================================
-- Q9. How did food prices change from farm to shop (2021 to 2025)?
-- =============================================================
-- ACPI (farm), PPI (producer), IPI (import), HICP (shop)
-- NULL = no data for that country
WITH yearly AS (
    SELECT c.country_name, f.index_code, d.year, AVG(f.index_value) AS idx
    FROM gold.fact_food_price f
    JOIN gold.dim_country c          ON f.country_key = c.country_key
    JOIN gold.dim_product_category p ON f.product_key = p.product_key
    JOIN gold.dim_date d             ON f.date_key = d.date_key
    WHERE p.product_group = 'All Food' AND d.year IN (2021, 2025)
    GROUP BY c.country_name, f.index_code, d.year
),
change AS (
    SELECT country_name, index_code,
           CAST(100.0 * (MAX(CASE WHEN year = 2025 THEN idx END)
                / NULLIF(MAX(CASE WHEN year = 2021 THEN idx END), 0) - 1)
                AS DECIMAL(10,1)) AS change_pct
    FROM yearly
    GROUP BY country_name, index_code
)
SELECT country_name,
       MAX(CASE WHEN index_code = 'ACPI' THEN change_pct END) AS farm_acpi_pct,
       MAX(CASE WHEN index_code = 'PPI'  THEN change_pct END) AS producer_ppi_pct,
       MAX(CASE WHEN index_code = 'IPI'  THEN change_pct END) AS import_ipi_pct,
       MAX(CASE WHEN index_code = 'HICP' THEN change_pct END) AS shop_hicp_pct
FROM change
GROUP BY country_name
ORDER BY country_name;
GO
