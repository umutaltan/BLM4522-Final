/**********************************************************************
  PROJE 4 - Yuk Dengeleme ve Dagitik Veritabani
  Dosya 01 - HAZIRLIK
  Ortam: TEK SQL Server Express instance (tek makine)

  Bu projede iki sey gosterilir:
   (A) Okunabilir ikincil kopya + manuel failover  -> dosya 01..06
       (Express'te Always On / Replication-Publisher YOK; ayni mantik
        manuel log shipping = warm standby ile tek instance'ta kurulur.)
   (B) Dagitik veri (sharding) + partitioned view   -> dosya 07..08

  NOT: Yollar C:\SQLBackup\Proje4 altinda. Mantiksal dosya adlari
       'KargoTakipDB' ve 'KargoTakipDB_log' kabul edildi (varsayilan).
**********************************************************************/
USE master;
GO

-- Yedek/kopya klasoru
EXEC xp_create_subdir 'C:\SQLBackup\Proje4';
GO

-- Okunabilir ikincil (standby) ve log zinciri icin FULL recovery sart
IF (SELECT recovery_model_desc FROM sys.databases WHERE name = 'KargoTakipDB') <> 'FULL'
    ALTER DATABASE KargoTakipDB SET RECOVERY FULL;
GO

SELECT name AS Veritabani, recovery_model_desc AS RecoveryModel
FROM sys.databases
WHERE name = 'KargoTakipDB';

-- Su anki sube sayisi (kopya ile karsilastirmak icin referans)
SELECT COUNT(*) AS BirincilSubeSayisi FROM KargoTakipDB.dbo.Subeler;
GO
