/**********************************************************************
  Dosya 05 - DEGISIKLIGI KOPYAYA TASI (senkronizasyon)
  Birincilden LOG yedegi alip kopyaya STANDBY ile uyguluyoruz.
  Bu, replikasyonun "degisiklikleri abonelere tasi" adiminin
  manuel karsiligidir. Kopya hala OKUNABILIR kalir.
**********************************************************************/
USE master;
GO

-- 1) Birincilden LOG yedegi (REP01 degisikligini icerir)
BACKUP LOG KargoTakipDB
TO DISK = 'C:\SQLBackup\Proje4\REPL_LOG1.trn'
WITH INIT, NAME = 'KargoTakipDB Log (senkron)';
GO

-- 2) Kopyadaki acik baglantilari kes (STANDBY okunabilir oldugu icin
--    biri onu okuyorsa RESTORE exclusive erisim alamaz).
--    SINGLE_USER moduna alip tum diger oturumlari geri al.
ALTER DATABASE KargoTakipDB_Replica SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

-- 3) Log'u kopyaya STANDBY ile uygula -> kopya guncellenir, okunabilir kalir
RESTORE LOG KargoTakipDB_Replica
FROM DISK = 'C:\SQLBackup\Proje4\REPL_LOG1.trn'
WITH STANDBY = 'C:\SQLBackup\Proje4\Replica_undo.bak';
GO

-- 4) Kopyayi tekrar cok kullaniciliya al (okumalar devam edebilsin)
ALTER DATABASE KargoTakipDB_Replica SET MULTI_USER;
GO

-- 5) Artik REP01 KOPYADA da gorunur (senkron tamam):
SELECT 'KOPYA (senkron sonrasi)' AS Sunucu, SubeID, SubeKodu, SubeAdi
FROM KargoTakipDB_Replica.dbo.Subeler
WHERE SubeKodu = 'REP01';
GO
