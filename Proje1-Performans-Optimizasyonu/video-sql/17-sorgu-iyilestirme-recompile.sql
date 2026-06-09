-- Adim 3.5: Parametre sniffing ve OPTION (RECOMPILE).
-- SQL Server bir sorgu planini ilk calistirmadaki parametreye gore onbellege alir.
-- Bazen bu plan, farkli dagilima sahip baska bir parametre icin kotu olabilir.
-- OPTION (RECOMPILE) o calistirma icin guncel, parametreye ozel plan urettirir.

USE KargoTakipDB;
GO

DECLARE @durum NVARCHAR(20) = N'İade';

SELECT COUNT(*) FROM dbo.Gonderiler
WHERE Durum = @durum
OPTION (RECOMPILE);   -- her seferinde bu degere uygun plan derlenir
GO
