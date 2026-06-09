-- Adim 2.3: ISLEM GUNLUGU (TRANSACTION LOG) yedegi
-- FULL recovery'de log yedegi, point-in-time restore'u mumkun kilan parcadir.
-- Once log'da kayit olussun diye birkac islem yapiyoruz, sonra log'u yedekliyoruz.

USE KargoTakipDB;
GO

-- Log'da hareket olussun diye 500 odeme ekleyelim
INSERT INTO dbo.Odemeler (GonderiID, Tutar, OdemeTipi, OdemeTarihi)
SELECT TOP (500) GonderiID, 1.00, N'Nakit', SYSDATETIME() FROM dbo.Gonderiler;
GO

USE master;
GO
BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG.trn'
WITH INIT,
     NAME = N'KargoTakipDB-Log Yedek',
     STATS = 10;
GO

PRINT '>> LOG yedek alindi: KargoTakipDB_LOG.trn';
GO
