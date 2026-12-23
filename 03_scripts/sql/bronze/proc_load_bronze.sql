/*
=============================================================
Stored Procedure: Load Bronze Layer
=============================================================
Purpose:
    Loads the three source CSV files into the 'bronze' layer:
      - eurostat_food_price
      - eurostat_comext_trade
      - faostat_production
    Data is stored as it arrives (no cleaning).

WARNING:
    Each table is emptied (TRUNCATE) before it is reloaded.

Usage:
    EXEC bronze.load_bronze;
=============================================================
*/

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
	DECLARE @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME;
    BEGIN TRY
		SET @batch_start_time = GETDATE();
		PRINT '====================================================';
		PRINT 'Loading Bronze Layer'
		PRINT '====================================================';

		PRINT '----------------------------------------------------';
		PRINT 'Loading: eurostat_food_price'
		PRINT '----------------------------------------------------';

		SET @start_time = GETDATE();
		-- load data from eurostat tables
		PRINT '>> Emptying table'
		TRUNCATE TABLE  bronze.eurostat_food_price
		PRINT '>> Inserting data'
		BULK INSERT bronze.eurostat_food_price
		FROM 'C:\Users\elazz\OneDrive\Bureau\Data Analytics\Portfolio Projects\Github Projects\new_files\01_datasets\source_eurostat\eurostat_food_price.csv'
		WITH (
			FORMAT = 'CSV',
			FIRSTROW = 2,
			CODEPAGE = '65001',
			FIELDTERMINATOR = ',',
			TABLOCK
		);
		SET @end_time = GETDATE();
		PRINT '>> Time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';
		PRINT '>> ---------------';

		PRINT '--------------------------------------------------------';
		PRINT 'Loading: eurostat_comext_trade'
		PRINT '--------------------------------------------------------';

		SET @start_time = GETDATE();
		PRINT '>> Emptying table'
		TRUNCATE TABLE bronze.eurostat_comext_trade
		PRINT '>> Inserting data'
		BULK INSERT bronze.eurostat_comext_trade
		FROM 'C:\Users\elazz\OneDrive\Bureau\Data Analytics\Portfolio Projects\Github Projects\new_files\01_datasets\source_eurostat\eurostat_comext_trade.csv'
		WITH (
			FORMAT = 'CSV',
			FIRSTROW = 2,
			CODEPAGE = '65001',
			FIELDTERMINATOR = ',',
			TABLOCK
		);
		SET @end_time = GETDATE();
		PRINT '>> Time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';
		PRINT '>> ---------------';

		PRINT '----------------------------------------------------';
		PRINT 'Loading: faostat_production'
		PRINT '----------------------------------------------------';

		SET @start_time = GETDATE();
		
		-- load data from faostat tables
		PRINT '>> Emptying table'
		TRUNCATE TABLE bronze.faostat_production
		PRINT '>> Inserting data'
		BULK INSERT bronze.faostat_production
		FROM 'C:\Users\elazz\OneDrive\Bureau\Data Analytics\Portfolio Projects\Github Projects\new_files\01_datasets\source_faostat\faostat_production.csv'
		WITH (
			FORMAT = 'CSV',
			FIRSTROW = 2,
			CODEPAGE = '65001',
			FIELDTERMINATOR = ',',
			TABLOCK
		);
		SET @end_time = GETDATE();
		PRINT '>> Time: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS NVARCHAR) + ' seconds';
		PRINT '>> ---------------';

		SET @batch_end_time = GETDATE();
		PRINT '=========================================='
        PRINT 'Loading Bronze Layer is Completed';
        PRINT '   - Total Load Duration: ' + CAST(DATEDIFF(SECOND, @batch_start_time, @batch_end_time) AS NVARCHAR) + ' seconds';
        PRINT '=========================================='
	END TRY
	BEGIN CATCH
		PRINT '=========================================='
		PRINT 'ERROR: Bronze layer did not load'
		PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Number: ' + CAST (ERROR_NUMBER() AS NVARCHAR);
        PRINT 'Error Line: ' + CAST (ERROR_LINE() AS NVARCHAR);
        PRINT 'Error State: ' + CAST (ERROR_STATE() AS NVARCHAR);
        PRINT '=========================================='
	END CATCH
END
