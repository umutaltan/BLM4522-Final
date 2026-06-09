/**********************************************************************************
  PROJE 2 - ADIM 5: Felaketten Kurtarma Senaryoları
  Üç farklı felaket türü ve kurtarma yöntemi:
    A) Tüm veritabanının kaybı  -> FULL + DIFF + LOG zinciriyle restore
    B) Yanlışlıkla silinen tablo -> tek tablo geri yükleme (ayrı DB'den kopya)
    C) Veritabanı SUSPECT/zarar  -> tail-log backup + restore
**********************************************************************************/

/*==================================================================
  SENARYO A: Veritabanı tamamen kayboldu (disk/sunucu çöktü)
  Kurtarma: TAM -> FARK -> LOG zinciri sırasıyla geri yüklenir.
==================================================================*/
USE master;
GO
-- (Simülasyon) ana DB'yi çevrimdışı yapıp dosyaların kaybını taklit etmiyoruz;
-- bunun yerine zinciri YENİ bir DB'ye restore ederek kurtarmayı kanıtlıyoruz.

RESTORE DATABASE KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH MOVE 'KargoTakipDB'     TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DR.mdf',
     MOVE 'KargoTakipDB_log' TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DR.ldf',
     NORECOVERY, REPLACE, STATS = 10;
GO
-- Fark yedeği uygula
RESTORE DATABASE KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DIFF.bak'
WITH NORECOVERY, STATS = 10;
GO
-- Log yedeği uygula ve veritabanını kullanılabilir yap
RESTORE LOG KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG.trn'
WITH RECOVERY, STATS = 10;
GO

SELECT 'SENARYO A - Kurtarılan satır sayısı' AS Aciklama, COUNT(*) AS Gonderiler
FROM KargoTakipDB_DR.dbo.Gonderiler;
GO

/*==================================================================
  SENARYO B: Yanlışlıkla DROP/DELETE edilen tek bir tablo
  Tüm DB'yi geri yüklemek yerine, yedeği geçici DB'ye açıp
  sadece o tablonun verisini geri kopyalarız (daha hızlı, daha az kesinti).
==================================================================*/
USE KargoTakipDB;
GO
-- Kaza: Tarifeler tablosundaki bir satır silindi
DELETE FROM dbo.Tarifeler WHERE TarifeAdi = N'Ekonomik';
PRINT 'Kaza: Ekonomik tarifesi silindi.';
GO

-- Kurtarma: KargoTakipDB_DR (yedekten açılmış kopya) içinden geri al
SET IDENTITY_INSERT dbo.Tarifeler ON;
INSERT INTO dbo.Tarifeler (TarifeID, TarifeAdi, DesiBasiUcret, BaslangicUcret)
SELECT dr.TarifeID, dr.TarifeAdi, dr.DesiBasiUcret, dr.BaslangicUcret
FROM KargoTakipDB_DR.dbo.Tarifeler dr
WHERE dr.TarifeAdi = N'Ekonomik'
  AND NOT EXISTS (SELECT 1 FROM dbo.Tarifeler t WHERE t.TarifeID = dr.TarifeID);
SET IDENTITY_INSERT dbo.Tarifeler OFF;
GO
SELECT 'SENARYO B - Geri getirilen tarife' AS Aciklama, * FROM dbo.Tarifeler WHERE TarifeAdi = N'Ekonomik';
GO

/*==================================================================
  SENARYO C: Veritabanı bozuldu (SUSPECT). Son işlemleri kurtarma.
  "Tail-log backup": henüz yedeklenmemiş log kuyruğunu kurtarmaktır.
  Böylece son yedekten bu yana yapılan işlemler kaybedilmez.
==================================================================*/
-- (Gerçek bir bozulma simüle etmek risklidir; burada YÖNTEMİ gösteriyoruz.)
-- 1) Önce kuyruk logunu yedekle (DB erişilebiliyorsa):
/*
BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_TAIL.trn'
WITH NORECOVERY, NO_TRUNCATE;   -- NO_TRUNCATE: hasarlı DB'de bile log alır
*/
-- 2) Sonra TAM -> DIFF -> LOG -> TAIL zincirini NORECOVERY ile yükleyip
--    en son TAIL'i RECOVERY ile kapatırsınız.

/*------------------------------------------------------------------
  Temizlik (isteğe bağlı): senaryo veritabanlarını kaldır
------------------------------------------------------------------*/
-- DROP DATABASE KargoTakipDB_DR;
-- DROP DATABASE KargoTakipDB_PIT;
GO
PRINT '>> Felaket senaryoları (A/B/C) gösterildi.';
GO
