/*
	here we are making sure that the table doesnt exist yet and also
	creating the database and using a GO sparator to make sure that
	we dont use the DW without first creating it 
*/


IF NOT EXISTS  (SELECT name FROM sys.databases WHERE name = N'DepositDW')
BEGIN
	CREATE DATABASE DepositDW;
END
GO

USE DepositDW;
GO


/*
	now we create the table schemas for both staging and all others
	keeoing in mind the dadta types and data traps for the rows 
	ex. not using integers for rows that start with zero so it 
	doesnt strip the first zero away
*/


CREATE TABLE dbo.stg_sod (
    YEAR                   NVARCHAR(50),
    UNINUMBR               NVARCHAR(50),
    CERT                   NVARCHAR(50),
    NAMEFULL               NVARCHAR(255),
    NAMEBR                 NVARCHAR(255),
    CITYBR                 NVARCHAR(100),
    STALPBR                NVARCHAR(10),
    ZIPBR                  NVARCHAR(20),
    STCNTYBR               NVARCHAR(20),
    CNTYNAMB               NVARCHAR(150),
    SIMS_Latititude        NVARCHAR(50),
    SIMS_Longitude         NVARCHAR(50),
    DEPSUMBR               NVARCHAR(50),
    ASSET                  NVARCHAR(50),
    BKCLASS                NVARCHAR(50),
    BRSERTYP               NVARCHAR(50),
    BKMO                   NVARCHAR(10),
    SIMS_EstablishedDate   NVARCHAR(50)
);
GO

CREATE TABLE dbo.stg_laus (
    LAUSCode               NVARCHAR(50),
    StateFIPSCode          NVARCHAR(10),
    CountyFIPSCode         NVARCHAR(10),
    CountyNameState        NVARCHAR(150),
    [Year]                 NVARCHAR(10),
    LaborForce             NVARCHAR(50),
    Employed               NVARCHAR(50),
    Unemployed             NVARCHAR(50),
    UnemploymentRate       NVARCHAR(50)
);
GO

CREATE TABLE dbo.ETL_Rejects (
    RejectID               INT IDENTITY(1,1) PRIMARY KEY,
    PackageName            NVARCHAR(100),
    SourceTable            NVARCHAR(100),
    ErrorMessage           NVARCHAR(500),
    RowData                NVARCHAR(MAX),
    RejectedAt             DATETIME DEFAULT GETDATE()
);
GO

CREATE TABLE dbo.DimYear (
    [Year]                 INT PRIMARY KEY
);
GO

INSERT INTO dbo.DimYear ([Year])
VALUES (2021), (2022), (2023), (2024), (2025), (2026), (2027);
GO

CREATE TABLE dbo.DimCounty (
    CountyKey              INT IDENTITY(1,1) PRIMARY KEY,
    CountyFIPS             CHAR(5)       NOT NULL UNIQUE,
    CountyName             NVARCHAR(150) NOT NULL,
    [State]                CHAR(2)       NOT NULL
);
GO

CREATE TABLE dbo.DimBank (
    BankKey                INT IDENTITY(1,1) PRIMARY KEY,
    CERT                   INT           NOT NULL UNIQUE,
    BankName               NVARCHAR(255) NOT NULL,
    BankClass              NVARCHAR(50)  NULL,
    SizeBand               NVARCHAR(50)  NULL
);
GO

CREATE TABLE dbo.DimBranch (
    BranchKey              INT IDENTITY(1,1) PRIMARY KEY,
    UNINUMBR               INT           NOT NULL UNIQUE,
    BranchName             NVARCHAR(255) NOT NULL,
    City                   NVARCHAR(100) NULL,
    [State]                CHAR(2)       NULL,
    Zip                    VARCHAR(10)   NULL,
    CountyFIPS             CHAR(5)       NULL,
    Latitude               DECIMAL(9,6)  NULL,
    Longitude              DECIMAL(9,6)  NULL,
    ServiceType            NVARCHAR(50)  NULL,
    EstablishedDate        DATE          NULL
);
GO



/*
    now we create the fact tables which are exactly 3 fact tables
*/

CREATE TABLE dbo.FactBranchDeposit (
    
    BranchKey INT NOT NULL REFERENCES dbo.DimBranch(BranchKey),
    BankKey INT NOT NULL REFERENCES dbo.DimBank(BankKey),
    CountyKey INT NOT NULL REFERENCES dbo.DimCounty(CountyKey),
    [Year] INT NOT NULL REFERENCES dbo.DimYear([Year]),
    Deposits DECIMAL(18,0) NOT NULL,
    IsMainOffice BIT NOT NULL,
    IsNewBranch BIT NOT NULL DEFAULT 0,
    ClosesNextYear BIT NOT NULL DEFAULT 0,
    PRIMARY KEY (BranchKey, [Year])    

);
GO


CREATE TABLE dbo.FactCountyEconomy (
    
    CountyKey INT NOT NULL REFERENCES dbo.DimCounty(CountyKey),
    [Year] INT NOT NULL REFERENCES dbo.DimYear([Year]),
    LaborForce INT NULL,
    Unemployed INT NULL,
    UnemploymentRate DECIMAL(6,2) NULL,
    PRIMARY KEY (CountyKey, [Year])

);
GO


CREATE TABLE dbo.DepositForecast (
    BranchKey INT PRIMARY KEY REFERENCES dbo.DimBranch(BranchKey),
    Deposits2026 DECIMAL(18,0) NOT NULL,
    Forecast2027 DECIMAL(18, 0) NOT NULL,
    ChangePct DECIMAL(10, 4),
    AtRisk BIT NOT NULL
);
GO


CREATE OR ALTER PROCEDURE dbo.usp_ResetDW
AS
BEGIN
    SET NOCOUNT ON;

    --  Clears Fact & Forecast tables first (child tables)
    TRUNCATE TABLE dbo.DepositForecast;
    TRUNCATE TABLE dbo.FactBranchDeposit;
    TRUNCATE TABLE dbo.FactCountyEconomy;

    --  Clear Dimension tables (parent tables) & reset IDENTITY counters to 0
    DELETE FROM dbo.DimBranch;
    DBCC CHECKIDENT ('dbo.DimBranch', RESEED, 0);

    DELETE FROM dbo.DimBank;
    DBCC CHECKIDENT ('dbo.DimBank', RESEED, 0);

    DELETE FROM dbo.DimCounty;
    DBCC CHECKIDENT ('dbo.DimCounty', RESEED, 0);

    --  Clear Staging & Rejects tables (DimYear stays untouched)
    TRUNCATE TABLE dbo.stg_sod;
    TRUNCATE TABLE dbo.stg_laus;
    TRUNCATE TABLE dbo.ETL_Rejects;
END
GO


CREATE OR ALTER VIEW dbo.vw_BranchYear
AS

SELECT
    br.UNINUMBR,
    f.[Year],
    f.Deposits,@
    f.IsMainOffice,
    bk.SizeBand,
    br.ServiceType,
    br.EstablishedDate,
    br.[State],
    e.UnemploymentRate AS PrevYearUnemploymentRate

FROM dbo.FactBranchDeposit AS f

INNER JOIN dbo.DimBranch AS br ON f.BranchKey = br.BranchKey

INNER JOIN dbo.DimBank AS bk ON f.BankKey = bk.BankKey

LEFT JOIN dbo.FactCountyEconomy AS e ON f.CountyKey = e.CountyKey AND e.[Year] = f.[Year] - 1;

GO