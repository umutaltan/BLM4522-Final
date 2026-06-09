-- Adim 2.1: TAM (FULL) yedek
-- Veritabaninin o anki butun kopyasi. Yedekleme zincirinin temeli budur;
-- tek basina geri yuklenebilir.
-- NOT: Express Edition backup compression desteklemez, o yuzden COMPRESSION yok.

USE master;
GO

BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH INIT,                       -- ayni dosyayi sifirlayarak yaz
     NAME = N'KargoTakipDB-Tam Yedek',
     STATS = 10;                 -- %10'luk ilerleme bilgisi
GO

PRINT '>> TAM yedek alindi: KargoTakipDB_FULL.bak';
GO
