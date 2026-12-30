/*
=============================================================
Stored Procedure: Load Silver Layer
=============================================================
Purpose:
    Cleans and standardizes the 'bronze' data and loads it
    into the 'silver' layer:
      - eurostat_food_price
          Removes empty values, adds country, product and
          index codes and a date key.
      - eurostat_comext_trade
          Merges euros and quantity into one row per trade,
          converts 100 kg to tonnes, adds codes and a date key.
      - faostat_production
          Adds country and product codes, converts egg counts
          to tonnes where no tonnage exists, so eggs are
          counted once.

Egg conversion:
    factor (per country) =
        AVG( tonnes(year) / thousand_eggs(year) )
        over the years that report both units (2005-2017
        for Belgium and France)

    production_tonnes = thousand_eggs * factor

    Factors used (data of 30/12/2026):
        Belgium : 0.06260  (about 62.6 g per egg)
        France  : 0.06069  (about 60.7 g per egg)

    Converted rows: Belgium 2018-2024, France 2018-2023.
    These values are estimates. The factors are calculated
    at each load, so they can change with new data.

WARNING:
    Each table is emptied (TRUNCATE) before it is reloaded.

Usage:
    EXEC silver.load_silver;
=============================================================
*/


USE FoodSupplyChainDWH;
GO

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
	DECLARE @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME;
    BEGIN TRY
		SET @batch_start_time = GETDATE();
		PRINT '====================================================';
		PRINT 'Loading silver Layer'
		PRINT '====================================================';

		PRINT '----------------------------------------------------';
		PRINT 'Loading: silver.eurostat_food_price'
		PRINT '----------------------------------------------------';

		SET @start_time = GETDATE();
		-- load data from eurostat tables
		PRINT '>> Emptying table'
		TRUNCATE TABLE silver.eurostat_food_price;
		PRINT '>> Inserting data Into: silver.eurostat_food_price'
		INSERT INTO silver.eurostat_food_price (
			dataflow, last_update, freq, coicop18,
			indx, unit, geo, time_period, obs_value,
			obs_flag, conf_status, country_code, product_group,
			index_code, date_key
		)
		SELECT
			dataflow,
			TRY_CONVERT(DATETIME2(0), last_update, 3),
			freq, coicop18, indx, unit, geo, time_period,
			obs_value, obs_flag, conf_status, 
	
			CASE 
				WHEN geo = 'Belgium'           THEN 'BE'
				WHEN geo = 'France'            THEN 'FR'
				WHEN geo = 'Germany'           THEN 'DE'
				WHEN geo = 'Luxembourg'        THEN 'LU'
				WHEN geo LIKE 'European Union%' THEN 'EU27'
				ELSE 'n/a'
			END,


			CASE
				WHEN coicop18 = 'Food'					THEN 'All Food'
				WHEN coicop18 LIKE 'Meat%'				THEN 'Meat'
				WHEN coicop18 LIKE 'Fish%'				THEN 'Fish & Seafood'
				WHEN coicop18 LIKE 'Milk%'				THEN 'Dairy & Eggs'
				WHEN coicop18 LIKE 'Oils%'				THEN 'Oils & Fats'
				WHEN coicop18 LIKE 'Fruits%'			THEN 'Fruit & Nuts'
				WHEN coicop18 LIKE 'Vegetables%'		THEN 'Vegetables'
				WHEN coicop18 = 'Cereals (ND)'          THEN 'Cereals'
				WHEN coicop18 = 'Bread'
				  OR coicop18 = 'Other bakery products'
				  OR coicop18 LIKE 'Macaroni%'			THEN 'Bread & Bakery'
				WHEN coicop18 LIKE 'Coffee%'
				  OR coicop18 LIKE 'Tea,%'				THEN 'Coffee & Tea'
				ELSE 'n/a'
			END,

			CASE 
				WHEN indx LIKE 'Agricultural%'				THEN 'ACPI'
				WHEN indx LIKE 'Producer%'					THEN 'PPI'
				WHEN indx LIKE 'Import%'					THEN 'IPI'
				WHEN indx LIKE 'Harmonised%'				THEN 'HICP'
				ELSE 'n/a'
			END,

			CAST(REPLACE(time_period, '-', '') AS INT)
		FROM bronze.eurostat_food_price
		WHERE obs_value IS NOT NULL;
		SET @end_time = GETDATE();
        PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
        PRINT '>> -------------';

		PRINT '--------------------------------------------------------';
		PRINT 'Loading: silver.eurostat_comext_trade'
		PRINT '--------------------------------------------------------';

		SET @start_time = GETDATE();
		PRINT '>> Emptying table'
		TRUNCATE TABLE silver.eurostat_comext_trade;
		PRINT '>> Inserting data Into: silver.eurostat_comext_trade'
		INSERT INTO silver.eurostat_comext_trade (
			dataflow, last_update, freq, reporter, partner,
			product, flow, time_period, value_eur, quantity_tonnes,
			reporter_code, partner_code, product_group, date_key
		)
		-- One trade arrives as 2 rows (euros and kg).
		-- GROUP BY merges them into 1 row.
		-- Why MAX: GROUP BY needs one value per group.
		--   dataflow, last_update, freq: same on both rows, MAX picks one.
		--   value and quantity: CASE keeps the matching row and gives
		--   NULL for the other; MAX ignores NULL and returns the
		--   original number. Nothing is added up.
		SELECT 
			-- Same value on both rows: MAX just picks one
			MAX(dataflow),
			MAX(TRY_CONVERT(DATETIME2(0), last_update, 3)),
			MAX(freq),
			reporter, partner, product, flow, time_period,
			-- CASE picks the row for each measure, MAX skips the NULL
			MAX(CASE 
					WHEN indicators = 'VALUE_IN_EUROS' THEN obs_value
				END),
			-- Convert 100 kg units to tonnes
			MAX(CASE
					WHEN indicators = 'QUANTITY_IN_100KG' THEN obs_value
				END) / 10.0,
			CASE
				WHEN reporter LIKE 'Belgium%'    THEN 'BE'
				WHEN reporter LIKE 'France%'     THEN 'FR'
				WHEN reporter LIKE 'Germany%'    THEN 'DE'
				WHEN reporter LIKE 'Luxembourg%' THEN 'LU'
				ELSE 'n/a'
			END,

			CASE
				WHEN partner LIKE 'Belgium%'       THEN 'BE'
				WHEN partner LIKE 'France%'        THEN 'FR'
				WHEN partner LIKE 'Germany%'       THEN 'DE'
				WHEN partner LIKE 'Luxembourg%'    THEN 'LU'
				WHEN partner LIKE 'All countries%' THEN 'WORLD'
				ELSE 'n/a'
			END,

			CASE
				WHEN product = 'CEREALS'            THEN 'Cereals'
				WHEN product LIKE 'MEAT%'           THEN 'Meat'
				WHEN product LIKE 'FISH%'           THEN 'Fish & Seafood'
				WHEN product LIKE 'DAIRY%'          THEN 'Dairy & Eggs'
				WHEN product LIKE 'ANIMAL OR VEG%'  THEN 'Oils & Fats'
				WHEN product LIKE 'EDIBLE FRUIT%'   THEN 'Fruit & Nuts'
				WHEN product LIKE 'EDIBLE VEG%'     THEN 'Vegetables'
				WHEN product LIKE 'PRODUCTS OF THE MILLING%'
				  OR product LIKE 'PREPARATIONS OF CEREALS%' THEN 'Bread & Bakery'
				WHEN product LIKE 'COFFEE%'         THEN 'Coffee & Tea'
				ELSE 'n/a'
			END,

			CAST(REPLACE(time_period, '-', '') AS INT)
		FROM bronze.eurostat_comext_trade
		GROUP BY reporter, partner, product, flow, time_period;
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
		PRINT '>> -------------';

		PRINT '----------------------------------------------------';
		PRINT 'Loading: silver.faostat_production'
		PRINT '----------------------------------------------------';

		SET @start_time = GETDATE();
		PRINT '>> Emptying table'
		TRUNCATE TABLE silver.faostat_production;
		PRINT '>> Inserting data Into: silver.faostat_production';

		-- Egg ratio per country: tonnes per 1000 eggs,
		-- from the years that report both units
		WITH egg_factor AS (
			SELECT t.area,
				   CAST(AVG(t.value / NULLIF(n.value, 0))
						AS DECIMAL(10,5)) AS factor
			FROM bronze.faostat_production t
			JOIN bronze.faostat_production n
			  ON t.area = n.area AND t.item = n.item AND t.year = n.year
			WHERE t.item LIKE 'Hen eggs%'
			  AND t.unit = 't'
			  AND n.unit = '1000 No'
			GROUP BY t.area
		)
		INSERT INTO silver.faostat_production (
			domain_code, domain, area_code, area, element_code, element,
			item_code, item, year_code, year, unit, value, flag,
			flag_description, note, country_code, product_group,
			conversion_factor, production_tonnes, production_method
		)
		SELECT
			p.domain_code, p.domain, p.area_code, p.area,
			p.element_code, p.element, p.item_code, p.item,
			p.year_code, p.year, p.unit, p.value, p.flag,
			p.flag_description, p.note,

			CASE p.area
				WHEN 'Belgium'    THEN 'BE'
				WHEN 'France'     THEN 'FR'
				WHEN 'Germany'    THEN 'DE'
				WHEN 'Luxembourg' THEN 'LU'
				ELSE 'n/a'
			END,

			CASE
				WHEN p.item LIKE 'Meat%'       THEN 'Meat'
				WHEN p.item LIKE 'Hen eggs%'
				  OR p.item LIKE 'Raw milk%'   THEN 'Dairy & Eggs'
				WHEN p.item LIKE 'Oilcrops%'   THEN 'Oils & Fats'
				WHEN p.item LIKE 'Fruit%'      THEN 'Fruit & Nuts'
				WHEN p.item LIKE 'Vegetables%' THEN 'Vegetables'
				WHEN p.item LIKE 'Cereals%'    THEN 'Cereals'
				ELSE 'n/a'
			END,

			CASE WHEN p.unit = 't' THEN 1 ELSE e.factor END,
			p.value * CASE WHEN p.unit = 't' THEN 1 ELSE e.factor END,
			CASE WHEN p.unit = 't' THEN 'Reported' ELSE 'Converted' END
		FROM bronze.faostat_production p
		LEFT JOIN egg_factor e
			ON p.area = e.area
		-- Keep all tonnes rows, and egg counts only when
		-- no tonnes row exists (so eggs are counted once)
		WHERE p.unit = 't'
		   OR NOT EXISTS (
				SELECT 1
				FROM bronze.faostat_production x
				WHERE x.area = p.area AND x.item = p.item
				  AND x.year = p.year AND x.unit = 't'
		   );
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(SECOND, @start_time, @end_time) AS NVARCHAR) + ' seconds';
		PRINT '>> -------------';

		SET @batch_end_time = GETDATE();
		PRINT 'Silver Layer loaded in ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) + ' seconds';
	END TRY
	BEGIN CATCH
		PRINT '=========================================='
		PRINT 'ERROR: Silver layer did not load'
		PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: ' + CAST (ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error Line: ' + CAST (ERROR_LINE() AS NVARCHAR);
        PRINT 'Error State: ' + CAST (ERROR_STATE() AS NVARCHAR);
        PRINT '=========================================='
	END CATCH
END
