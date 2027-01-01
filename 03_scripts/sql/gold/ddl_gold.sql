/*
=============================================================
DDL Script: Create Gold Views
=============================================================
Purpose:
    Creates the views of the 'gold' layer, which form a star
    schema built from the 'silver' layer:
      Dimensions: gold.dim_country
                  gold.dim_product_category
                  gold.dim_date
      Facts:      gold.fact_food_price
                  gold.fact_trade
                  gold.fact_production

WARNING:
    Existing views with these names are dropped and
    recreated.

Usage:
    Query the views directly. No load step is needed.
=============================================================
*/

USE FoodSupplyChainDWH;
GO

-- =============================================================================
-- Create Dimension: gold.dim_country
-- =============================================================================

IF OBJECT_ID ('gold.dim_country', 'V')  IS NOT NULL
	DROP VIEW gold.dim_country;
GO

CREATE VIEW gold.dim_country AS
SELECT country_key, country_code, country_name, country_role
FROM(VALUES 
	(1, 'LU',	'Luxembourg',					'Focus'),
	(2, 'BE',	'Belgium',						'Neighbor'),
	(3, 'FR',	'France',						'Neighbor'),
	(4, 'DE',	'Germany',						'Neighbor'),
	(5, 'EU27',	'European Union average',		'Reference'),
	(6, 'WORLD','All countries of the world',	'Trade partner only')
) AS c (country_key, country_code, country_name, country_role);
GO

-- =============================================================================
-- Create Dimension: gold.dim_product_category
-- =============================================================================

IF OBJECT_ID ('gold.dim_product_category', 'V')  IS NOT NULL
	DROP VIEW gold.dim_product_category;
GO

CREATE VIEW gold.dim_product_category AS
SELECT product_key, product_group
FROM(VALUES 
	(1,  'Meat'),
    (2,  'Fish & Seafood'),
    (3,  'Dairy & Eggs'),
    (4,  'Oils & Fats'),
    (5,  'Fruit & Nuts'),
    (6,  'Vegetables'),
    (7,  'Cereals'),
    (8,  'Bread & Bakery'),
    (9,  'Coffee & Tea'),
    (10, 'All Food')
) AS  p (product_key, product_group);
GO

-- =============================================================================
-- Create Dimension: gold.dim_date
-- =============================================================================

IF OBJECT_ID ('gold.dim_date', 'V')  IS NOT NULL
	DROP VIEW gold.dim_date;
GO

CREATE VIEW gold.dim_date AS
WITH months AS (
	SELECT date_key,
		   DATEFROMPARTS(date_key / 100, date_key % 100, 1) AS month_start
	FROM (
		SELECT date_key FROM silver.eurostat_food_price
		UNION
		SELECT date_key FROM silver.eurostat_comext_trade
	) d
) 
SELECT 
	date_key,
	YEAR(month_start)						AS year,
	MONTH(month_start)						AS month,
	FORMAT(month_start, 'MMMM', 'en-US')	AS month_name,
	DATEPART(QUARTER, month_start)			AS quarter
FROM months;
GO

-- =============================================================================
-- Create Fact Table: gold.fact_food_price
-- =============================================================================

IF OBJECT_ID ('gold.fact_food_price', 'V')  IS NOT NULL
	DROP VIEW gold.fact_food_price;
GO

CREATE VIEW gold.fact_food_price AS
SELECT
	s.date_key,
	c.country_key,
	p.product_key,
	s.index_code,
	CAST(AVG(s.obs_value) AS DECIMAL(10,2)) AS index_value
FROM silver.eurostat_food_price s
LEFT JOIN gold.dim_country c
	ON	s.country_code = c.country_code
LEFT JOIN gold.dim_product_category p
	ON	s.product_group = p.product_group
GROUP BY s.date_key, c.country_key, p.product_key, s.index_code;
GO

-- =============================================================================
-- Create Fact Table: gold.fact_trade
-- =============================================================================

IF OBJECT_ID ('gold.fact_trade', 'V')  IS NOT NULL
	DROP VIEW gold.fact_trade;
GO

CREATE VIEW gold.fact_trade AS
SELECT
	s.date_key,
	r.country_key AS reporter_key,
	pt.country_key AS partner_key,
	p.product_key,
	s.flow,
	SUM(s.value_eur)		AS value_eur,
	SUM(s.quantity_tonnes)	AS quantity_tonnes
FROM silver.eurostat_comext_trade s
LEFT JOIN gold.dim_country r
	ON	s.reporter_code = r.country_code
LEFT JOIN gold.dim_country pt
	ON	s.partner_code = pt.country_code
LEFT JOIN gold.dim_product_category p
	ON	s.product_group = p.product_group
GROUP BY s.date_key, r.country_key, pt.country_key, p.product_key, s.flow;
GO
-- =============================================================================
-- Create Fact Table: gold.fact_production
-- =============================================================================
IF OBJECT_ID ('gold.fact_production', 'V')  IS NOT NULL
	DROP VIEW gold.fact_production;
GO

CREATE VIEW gold.fact_production AS
SELECT
    s.year,
    c.country_key,
    p.product_key,
    SUM(s.production_tonnes) AS production_tonnes,
    SUM(CASE WHEN s.production_method = 'Converted'
             THEN s.production_tonnes ELSE 0 END) AS converted_tonnes
FROM silver.faostat_production s
LEFT JOIN gold.dim_country c
    ON s.country_code = c.country_code
LEFT JOIN gold.dim_product_category p
    ON s.product_group = p.product_group
GROUP BY s.year, c.country_key, p.product_key;

GO
