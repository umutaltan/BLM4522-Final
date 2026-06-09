/**********************************************************************************
  PROJE 2 - Veritabanı Yedekleme ve Felaketten Kurtarma
  ADIM 1: Recovery Model ayarı ve yedek klasörünün hazırlanması

  ÖN KOŞUL: Point-in-time restore (log yedeği) için recovery model FULL olmalı.
**********************************************************************************/
USE master;
GO

/*------------------------------------------------------------------
  1.1) Yedek klasörünü oluştur (C:\SQLBackup\KargoTakipDB)
       xp_create_subdir, klasör yoksa oluşturur.
------------------------------------------------------------------*/
EXEC master.dbo.xp_create_subdir N'C:\SQLBackup';
EXEC master.dbo.xp_create_subdir N'C:\SQLBackup\KargoTakipDB';
GO

/*------------------------------------------------------------------
  1.2) Mevcut recovery model'i kontrol et
------------------------------------------------------------------*/
SELECT name AS Veritabani, recovery_model_desc AS RecoveryModel
FROM sys.databases
WHERE name = 'KargoTakipDB';
GO

/*------------------------------------------------------------------
  1.3) FULL recovery model'e geç (log zinciri için şart)
------------------------------------------------------------------*/
ALTER DATABASE KargoTakipDB SET RECOVERY FULL;
GO

-- Recovery model türleri (rapor için kısa açıklama):
--  SIMPLE : log otomatik kesilir, log yedeği ALINAMAZ -> point-in-time YOK.
--  FULL   : tüm işlemler loglanır, log yedeği alınır -> point-in-time VAR.
--  BULK_LOGGED: toplu işlemleri minimal loglar; özel senaryolar için.

SELECT name, recovery_model_desc FROM sys.databases WHERE name = 'KargoTakipDB';
GO
PRINT '>> Recovery model FULL ve yedek klasörü hazır.';
GO
