-- Adim 4: Point-in-Time Restore senaryosu (en etkileyici kisim)
-- Hikaye: Bir kayit yanlislikla silinecek; biz silinmeden HEMEN onceki ana
-- geri donecegiz. Ana veritabanini bozmamak icin geri yuklemeyi AYRI bir
-- veritabanina (KargoTakipDB_PIT) yapacagiz.
--
-- Bu dosya: PIT senaryosu icin temiz bir TAM yedekle basliyoruz.

USE master;
GO

BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak'
WITH INIT, NAME = N'PIT-Tam', STATS = 10;
GO

PRINT '>> PIT icin temiz TAM yedek alindi: PIT_FULL.bak';
GO
