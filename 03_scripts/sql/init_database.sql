/*
=============================================================
Initialize Database: FoodSupplyChainDWH
=============================================================
Purpose:
    Builds a fresh FoodSupplyChainDWH database with three
    layers: bronze (raw), silver (cleaned), gold (reporting).

WARNING:
    If FoodSupplyChainDWH already exists, this script deletes
    it with all its data. Back up anything you need first.
=============================================================
*/
USE master;
GO

--If the database existed drop it and rereate the database 'FoodSupplyChainDWH'
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'FoodSupplyChainDWH')
BEGIN
	ALTER DATABASE FoodSupplyChainDWH SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE FoodSupplyChainDWH;
END;
GO

-- Create the 'FoodSupplyChainDWH' database
CREATE DATABASE FoodSupplyChainDWH;
GO

USE FoodSupplyChainDWH;
GO

--Create Schemas
CREATE SCHEMA bronze;
GO

CREATE SCHEMA silver;
GO

CREATE SCHEMA gold;
GO