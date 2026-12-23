/*
=============================================================
DDL Script: Create Bronze Tables
=============================================================
Purpose:
    Creates the three tables of the 'bronze' layer, which
    hold the source files as they arrive (no cleaning):
      - eurostat_food_price   (monthly price indices)
      - eurostat_comext_trade (monthly imports and exports)
      - faostat_production    (yearly food production)

WARNING:
    Existing tables with these names are dropped and
    recreated. Reload them with: EXEC bronze.load_bronze;
=============================================================
*/
USE FoodSupplyChainDWH;
GO

IF OBJECT_ID ('bronze.eurostat_food_price','U') IS NOT NULL
	DROP TABLE bronze.eurostat_food_price;
CREATE TABLE bronze.eurostat_food_price (
    dataflow     NVARCHAR(50),
    last_update  NVARCHAR(50),
    freq         NVARCHAR(20),
    coicop18     NVARCHAR(200),
    indx         NVARCHAR(100),
    unit         NVARCHAR(50),
    geo          NVARCHAR(100),
    time_period  NVARCHAR(20),
    obs_value    DECIMAL(10,2),
    obs_flag     NVARCHAR(10),
    conf_status  NVARCHAR(10)
);
GO

IF OBJECT_ID ('bronze.eurostat_comext_trade', 'U') IS NOT NULL
    DROP TABLE bronze.eurostat_comext_trade;
CREATE TABLE bronze.eurostat_comext_trade (
    dataflow     NVARCHAR(50),
    last_update  NVARCHAR(50),
    freq         NVARCHAR(20),
    reporter     NVARCHAR(200),
    partner      NVARCHAR(200),
    product      NVARCHAR(200),
    flow         NVARCHAR(50),
    indicators   NVARCHAR(50),
    time_period  NVARCHAR(20),
    obs_value    DECIMAL(18,2)
);
GO

IF OBJECT_ID('bronze.faostat_production', 'U') IS NOT NULL
    DROP TABLE bronze.faostat_production;
GO

CREATE TABLE bronze.faostat_production (
    domain_code       NVARCHAR(10),
    domain            NVARCHAR(100),
    area_code         INT,
    area              NVARCHAR(50),
    element_code      INT,
    element           NVARCHAR(50),
    item_code         INT,
    item              NVARCHAR(100),
    year_code         INT,
    year              INT,
    unit              NVARCHAR(20),
    value             DECIMAL(18,2),
    flag              NVARCHAR(10),
    flag_description  NVARCHAR(100),
    note              NVARCHAR(100)
);
GO
