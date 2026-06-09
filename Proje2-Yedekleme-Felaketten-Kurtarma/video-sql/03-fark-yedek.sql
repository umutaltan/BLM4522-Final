-- Adim 2.2: FARK (DIFFERENTIAL) yedek
-- Once veride bir degisiklik yapiyoruz ki fark yedegin yakalayacagi bir sey olsun.
-- Fark yedek, son TAM yedekten bu yana DEGISEN sayfalari tutar; tam yedekten
-- kucuktur ve geri yuklemeyi hizlandirir.

USE KargoTakipDB;
GO

-- Araya veri degisikligi: 1000 gonderiyi "Teslim" yapalim
UPDATE TOP (1000) dbo.Gonderiler SET Durum = N'Teslim' WHERE Durum = N'Yolda';
GO

USE master;
GO
BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DIFF.bak'
WITH INIT, DIFFERENTIAL,
     NAME = N'KargoTakipDB-Fark Yedek',
     STATS = 10;
GO

PRINT '>> FARK yedek alindi: KargoTakipDB_DIFF.bak';
GO
