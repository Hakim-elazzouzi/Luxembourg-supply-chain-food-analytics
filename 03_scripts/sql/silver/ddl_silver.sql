/*
=============================================================
DDL Script: Create Silver Tables
=============================================================
Purpose:
    Creates the three tables of the 'silver' layer, which
    hold the cleaned and standardized data from 'bronze':
      - eurostat_food_price   (monthly price indices)
      - eurostat_comext_trade (monthly imports and exports)
      - faostat_production    (yearly food production)

WARNING:
    Existing tables with these names are dropped and
    recreated. Reload them with: EXEC silver.load_silver;
=============================================================
*/
USE FoodSupplyChainDWH;
GO

IF OBJECT_ID ('silver.eurostat_food_price','U') IS NOT NULL
	DROP TABLE silver.eurostat_food_price;
CREATE TABLE silver.eurostat_food_price (
    dataflow         NVARCHAR(50),
    last_update      NVARCHAR(50),
    freq             NVARCHAR(20),
    coicop18         NVARCHAR(200),
    indx             NVARCHAR(100),
    unit             NVARCHAR(50),
    geo              NVARCHAR(100),
    time_period      NVARCHAR(20),
    obs_value        DECIMAL(10,2),
    obs_flag         NVARCHAR(10),
    conf_status      NVARCHAR(10),
    country_code     NVARCHAR(50),
    product_group    NVARCHAR(50),
    index_code       NVARCHAR(10),      
    date_key         INT,               
    dwh_create_date  DATETIME2 DEFAULT GETDATE()
);
GO

IF OBJECT_ID ('silver.eurostat_comext_trade', 'U') IS NOT NULL
    DROP TABLE silver.eurostat_comext_trade;
CREATE TABLE silver.eurostat_comext_trade (
    dataflow         NVARCHAR(50),
    last_update      NVARCHAR(50),
    freq             NVARCHAR(20),
    reporter         NVARCHAR(200),
    partner          NVARCHAR(200),
    product          NVARCHAR(200),
    flow             NVARCHAR(50),
    indicators       NVARCHAR(50),
    time_period      NVARCHAR(20),
    value_eur        DECIMAL(18,2),    -- from VALUE_IN_EUROS
    quantity_tonnes  DECIMAL(18,3),    -- from QUANTITY_IN_100KG / 10
    reporter_code    NVARCHAR(10),
    partner_code     NVARCHAR(10),
    product_group    NVARCHAR(50),
    date_key         INT,
    dwh_create_date  DATETIME2 DEFAULT GETDATE()
);
GO

IF OBJECT_ID('silver.faostat_production', 'U') IS NOT NULL
    DROP TABLE silver.faostat_production;
GO

CREATE TABLE silver.faostat_production (
    domain_code        NVARCHAR(10),
    domain             NVARCHAR(100),
    area_code          INT,
    area               NVARCHAR(50),
    element_code       INT,
    element            NVARCHAR(50),
    item_code          INT,
    item               NVARCHAR(100),
    year_code          INT,
    year               INT,
    unit               NVARCHAR(20),
    value              DECIMAL(18,2),
    flag               NVARCHAR(10),
    flag_description   NVARCHAR(100),
    note               NVARCHAR(100),
    country_code       NVARCHAR(10),
    product_group      NVARCHAR(50),
    conversion_factor  DECIMAL(10,5),  -- 1, or egg ratio
    production_tonnes  DECIMAL(18,2),
    production_method  NVARCHAR(10),   -- Reported / Converted
    dwh_create_date    DATETIME2 DEFAULT GETDATE()
);
GO
