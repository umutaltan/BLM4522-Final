-- Proje 2 - Adim 1: Hazirlik (yedek klasoru + recovery model)
-- Point-in-time restore yapabilmek icin once iki sey lazim:
--   1) Yedekleri koyacagimiz bir klasor
--   2) Veritabaninin FULL recovery model'de olmasi (yoksa log yedegi alinamaz)

USE master;
GO

-- Yedek klasorunu olustur (yoksa olusturur, varsa dokunmaz)
EXEC master.dbo.xp_create_subdir N'C:\SQLBackup';
EXEC master.dbo.xp_create_subdir N'C:\SQLBackup\KargoTakipDB';
GO

-- Mevcut recovery model nedir?
SELECT name AS Veritabani, recovery_model_desc AS RecoveryModel
FROM sys.databases
WHERE name = 'KargoTakipDB';
GO

-- FULL recovery model'e al (log zinciri ve point-in-time icin sart)
ALTER DATABASE KargoTakipDB SET RECOVERY FULL;
GO

-- Kontrol: artik FULL gormeliyiz
SELECT name AS Veritabani, recovery_model_desc AS RecoveryModel
FROM sys.databases
WHERE name = 'KargoTakipDB';
GO

PRINT '>> Yedek klasoru hazir ve recovery model FULL.';
GO
