/**********************************************************************************
  PROJE 2 - ADIM 2: Yedekleme Stratejileri (Tam / Fark / Log)
  - FULL (Tam) yedek
  - DIFFERENTIAL (Fark) yedek
  - TRANSACTION LOG (Günlük) yedek
  Bu üçü birlikte "yedekleme zinciri"ni oluşturur.
**********************************************************************************/
USE master;
GO

/*------------------------------------------------------------------
  2.1) TAM (FULL) yedek
       Tüm veritabanının o anki tam kopyası. Zincirin temelidir.
------------------------------------------------------------------*/
BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH INIT,                       -- aynı dosyayı sıfırlayarak yaz
     NAME = N'KargoTakipDB-Tam Yedek',
     COMPRESSION,                -- yedeği sıkıştır (yer + IO tasarrufu)
     STATS = 10;                 -- %10'luk ilerleme bilgisi
GO

/*------------------------------------------------------------------
  2.2) Araya veri değişikliği ekle (fark yedeğin anlam kazanması için)
------------------------------------------------------------------*/
USE KargoTakipDB;
GO
UPDATE TOP (1000) dbo.Gonderiler SET Durum = N'Teslim' WHERE Durum = N'Yolda';
GO

/*------------------------------------------------------------------
  2.3) FARK (DIFFERENTIAL) yedek
       Son TAM yedekten bu yana DEĞİŞEN sayfaları yedekler.
       Tam yedekten küçük, restore'u hızlandırır.
------------------------------------------------------------------*/
USE master;
GO
BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DIFF.bak'
WITH INIT, DIFFERENTIAL,
     NAME = N'KargoTakipDB-Fark Yedek',
     COMPRESSION, STATS = 10;
GO

/*------------------------------------------------------------------
  2.4) İŞLEM GÜNLÜĞÜ (TRANSACTION LOG) yedeği
       FULL recovery'de log yedeği point-in-time restore'u mümkün kılar.
       Aynı dosyaya APPEND ederek (NOINIT) log zincirini büyütüyoruz.
------------------------------------------------------------------*/
-- Önce biraz daha işlem yapalım ki log'da kayıt olsun
USE KargoTakipDB;
GO
INSERT INTO dbo.Odemeler (GonderiID, Tutar, OdemeTipi, OdemeTarihi)
SELECT TOP (500) GonderiID, 1.00, N'Nakit', SYSDATETIME() FROM dbo.Gonderiler;
GO

USE master;
GO
BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG.trn'
WITH NOINIT,                     -- aynı dosyaya ekle (log zinciri)
     NAME = N'KargoTakipDB-Log Yedek',
     COMPRESSION, STATS = 10;
GO

/*------------------------------------------------------------------
  2.5) Yedek geçmişini görüntüle (msdb'den)
------------------------------------------------------------------*/
SELECT
    bs.database_name        AS Veritabani,
    CASE bs.type WHEN 'D' THEN 'TAM' WHEN 'I' THEN 'FARK'
                 WHEN 'L' THEN 'LOG' ELSE bs.type END AS YedekTipi,
    bs.backup_start_date    AS BaslangicZamani,
    CAST(bs.backup_size/1024.0/1024.0 AS DECIMAL(10,2)) AS BoyutMB,
    bmf.physical_device_name AS DosyaYolu
FROM msdb.dbo.backupset bs
JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name = 'KargoTakipDB'
ORDER BY bs.backup_start_date DESC;
GO
PRINT '>> Tam + Fark + Log yedekleri alındı.';
GO
