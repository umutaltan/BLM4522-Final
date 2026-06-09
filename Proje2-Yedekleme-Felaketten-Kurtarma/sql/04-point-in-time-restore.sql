/**********************************************************************************
  PROJE 2 - ADIM 4: Point-in-Time Restore (Belirli Ana Geri Dönüş)
  Senaryo: Saat X'te yanlışlıkla veri silindi. Silinmeden HEMEN ÖNCEKİ
           ana geri dönmek istiyoruz. FULL recovery + log yedeği sayesinde
           mümkündür.

  Veri kaybını önlemek için ANA veritabanını bozmadan, yedekleri
  "KargoTakipDB_PIT" adıyla AYRI bir veritabanına geri yüklüyoruz.
**********************************************************************************/
USE KargoTakipDB;
GO

/*------------------------------------------------------------------
  4.1) Temiz bir başlangıç: TAM yedek al
------------------------------------------------------------------*/
USE master;
GO
BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak'
WITH INIT, COMPRESSION, NAME = N'PIT-Tam', STATS = 10;
GO

/*------------------------------------------------------------------
  4.2) "İyi" veri ekle, sonra zamanı not et, sonra "kaza" yap
------------------------------------------------------------------*/
USE KargoTakipDB;
GO
-- İyi durum: bir işaret kaydı ekleyelim
INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
VALUES ('PIT01', N'PIT Test Şube - SİLİNMEMELİ', N'İstanbul', N'Şube', GETDATE());
GO

-- Geri dönmek istediğimiz anı kaydet
DECLARE @guvenliAn DATETIME = SYSDATETIME();
SELECT @guvenliAn AS GeriDonulecekAn;   -- >> RAPORA: bu değeri not edin
WAITFOR DELAY '00:00:03';
GO

-- *** KAZA *** : tüm şubeleri yanlışlıkla "sildik"
DELETE FROM dbo.Subeler WHERE SubeKodu = 'PIT01';
PRINT '*** Kaza simüle edildi: PIT test şubesi silindi. ***';
GO

/*------------------------------------------------------------------
  4.3) Kazadan SONRA log yedeği al (kazayı da içeren log)
       Bu sayede STOPAT ile kazadan önceki ana dönebiliriz.
------------------------------------------------------------------*/
USE master;
GO
BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\PIT_LOG.trn'
WITH INIT, COMPRESSION, NAME = N'PIT-Log', STATS = 10;
GO

/*------------------------------------------------------------------
  4.4) PIT geri yükleme - AYRI veritabanına
       Dosya yollarını kendi SQL Server DATA klasörünüze göre düzenleyin.
       Varsayılan örnek: C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\DATA\
------------------------------------------------------------------*/
-- Mantıksal dosya adlarını öğrenmek için:
RESTORE FILELISTONLY FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak';
GO
-- Çıktıdaki LogicalName'leri (genelde 'KargoTakipDB' ve 'KargoTakipDB_log')
-- aşağıdaki MOVE ifadelerinde kullanın.

-- (a) Tam yedeği NORECOVERY ile yükle (log uygulanabilsin diye)
RESTORE DATABASE KargoTakipDB_PIT
FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak'
WITH MOVE 'KargoTakipDB'     TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_PIT.mdf',
     MOVE 'KargoTakipDB_log' TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_PIT.ldf',
     NORECOVERY, REPLACE, STATS = 10;
GO

-- (b) Log yedeğini STOPAT ile kazadan ÖNCEKİ ana kadar uygula
--     '@guvenliAn' yerine 4.2'de not ettiğiniz tarih/saati yazın:
RESTORE LOG KargoTakipDB_PIT
FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_LOG.trn'
WITH STOPAT = '2026-06-06T12:00:00',   -- <<< NOT ETTİĞİNİZ "GeriDonulecekAn"
     RECOVERY, STATS = 10;
GO

/*------------------------------------------------------------------
  4.5) Doğrulama: PIT veritabanında silinen kayıt geri gelmiş olmalı
------------------------------------------------------------------*/
SELECT SubeKodu, SubeAdi FROM KargoTakipDB_PIT.dbo.Subeler WHERE SubeKodu = 'PIT01';
-- >> 1 satır dönerse point-in-time restore BAŞARILI.
GO
PRINT '>> Point-in-time restore tamamlandı. Silinen kayıt geri getirildi.';
GO
