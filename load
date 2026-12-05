USE DepositDW;
GO
-- Execute SQL Task 1
SET NOCOUNT ON;
TRUNCATE TABLE dbo.FactBranchDeposit;
DELETE FROM dbo.ETL_Rejects WHERE PackageName = N'Load_Facts';

WITH s AS (
    SELECT TRY_CAST(TRIM(UNINUMBR) AS INT) AS UNINUMBR,
           TRY_CAST(TRIM(CERT) AS INT) AS CERT,
           CAST(RIGHT('00000' + TRIM(STCNTYBR), 5) AS CHAR(5)) AS CountyFIPS,
           TRY_CAST(TRIM([YEAR]) AS INT) AS Yr,
           TRY_CAST(REPLACE(TRIM(DEPSUMBR), ',', '') AS DECIMAL(18,0)) * 1000 AS Deposits,
           CASE WHEN TRIM(BKMO) = '1' THEN 1 ELSE 0 END AS IsMainOffice
    FROM dbo.stg_sod
),
j AS (
    SELECT br.BranchKey, bk.BankKey, c.CountyKey, y.[Year], s.Deposits, s.IsMainOffice,
           s.UNINUMBR, s.CERT, s.CountyFIPS, s.Yr
    FROM s
    LEFT JOIN dbo.DimBranch br ON br.UNINUMBR = s.UNINUMBR
    LEFT JOIN dbo.DimBank bk ON bk.CERT = s.CERT
    LEFT JOIN dbo.DimCounty c ON c.CountyFIPS = s.CountyFIPS
    LEFT JOIN dbo.DimYear y ON y.[Year] = s.Yr
)
SELECT * INTO #j FROM j;

INSERT INTO dbo.ETL_Rejects (PackageName, SourceTable, ErrorMessage, RowData)
SELECT N'Load_Facts', N'stg_sod', N'Lookup or conversion failed',
       CONCAT('UNINUMBR=', UNINUMBR, '; CERT=', CERT, '; FIPS=', CountyFIPS, '; Year=', Yr, '; Deposits=', Deposits)
FROM #j
WHERE BranchKey IS NULL OR BankKey IS NULL OR CountyKey IS NULL OR [Year] IS NULL OR Deposits IS NULL;

INSERT INTO dbo.FactBranchDeposit (BranchKey, BankKey, CountyKey, [Year], Deposits, IsMainOffice)
SELECT BranchKey, BankKey, CountyKey, [Year], Deposits, IsMainOffice
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY BranchKey, [Year] ORDER BY Deposits DESC) AS rn
      FROM #j
      WHERE BranchKey IS NOT NULL AND BankKey IS NOT NULL AND CountyKey IS NOT NULL
        AND [Year] IS NOT NULL AND Deposits IS NOT NULL) d
WHERE rn = 1;
GO

-- Execute SQL Task 2
TRUNCATE TABLE dbo.FactCountyEconomy;

WITH s AS (
    SELECT CAST(RIGHT('00' + TRIM(StateFIPSCode), 2) + RIGHT('000' + TRIM(CountyFIPSCode), 3) AS CHAR(5)) AS CountyFIPS,
           TRY_CAST(TRY_CAST(TRIM([Year]) AS FLOAT) AS INT) AS Yr,
           TRY_CAST(TRY_CAST(REPLACE(TRIM(LaborForce), ',', '') AS FLOAT) AS INT) AS LaborForce,
           TRY_CAST(TRY_CAST(REPLACE(TRIM(Unemployed), ',', '') AS FLOAT) AS INT) AS Unemployed,
           TRY_CAST(TRIM(UnemploymentRate) AS DECIMAL(6,2)) AS UnemploymentRate
    FROM dbo.stg_laus
    WHERE TRIM(LAUSCode) LIKE 'CN%'
)
INSERT INTO dbo.FactCountyEconomy (CountyKey, [Year], LaborForce, Unemployed, UnemploymentRate)
SELECT c.CountyKey, y.[Year], MAX(s.LaborForce), MAX(s.Unemployed), MAX(s.UnemploymentRate)
FROM s
INNER JOIN dbo.DimCounty c ON c.CountyFIPS = s.CountyFIPS
INNER JOIN dbo.DimYear y ON y.[Year] = s.Yr
GROUP BY c.CountyKey, y.[Year];
GO

-- Execute SQL Task 3
DECLARE @MinYear INT, @MaxYear INT;
SELECT @MinYear = MIN([Year]), @MaxYear = MAX([Year]) FROM dbo.FactBranchDeposit;

UPDATE f SET
    IsNewBranch = CASE WHEN f.[Year] > @MinYear AND NOT EXISTS
        (SELECT 1 FROM dbo.FactBranchDeposit p WHERE p.BranchKey = f.BranchKey AND p.[Year] = f.[Year] - 1)
        THEN 1 ELSE 0 END,
    ClosesNextYear = CASE WHEN f.[Year] < @MaxYear AND NOT EXISTS
        (SELECT 1 FROM dbo.FactBranchDeposit n WHERE n.BranchKey = f.BranchKey AND n.[Year] = f.[Year] + 1)
        THEN 1 ELSE 0 END
FROM dbo.FactBranchDeposit f;
GO
