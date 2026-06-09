-- Adim 4 (devam): Point-in-time geri yukleme - AYRI veritabanina.
-- Once TAM yedegi NORECOVERY ile yukluyoruz, sonra log'u STOPAT ile guvenli ana
-- kadar uyguluyoruz. STOPAT degerini 08'de kaydettigimiz tablodan otomatik
-- okuyoruz (elle tarih yazmiyoruz).

USE master;
GO

-- (Bilgi) Yedekteki mantiksal dosya adlarini gormek isterseniz:
RESTORE FILELISTONLY FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak';
GO

-- DIKKAT: Asagidaki uc ifade TEK BATCH'tir (aralarinda GO yoktur), cunku
-- @an degiskeni RESTORE LOG'da kullanilacak ve GO degiskeni siler.
DECLARE @an DATETIME2(3) =
    (SELECT An FROM master.dbo.PIT_Zaman WHERE Etiket = 'PIT');

-- (a) Tam yedegi NORECOVERY ile ayri DB'ye yukle (log uygulanabilsin diye)
RESTORE DATABASE KargoTakipDB_PIT
FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_FULL.bak'
WITH MOVE 'KargoTakipDB'     TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_PIT.mdf',
     MOVE 'KargoTakipDB_log' TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_PIT.ldf',
     NORECOVERY, REPLACE, STATS = 10;

-- (b) Log yedegini guvenli ana (kazadan once) kadar uygula
RESTORE LOG KargoTakipDB_PIT
FROM DISK = N'C:\SQLBackup\KargoTakipDB\PIT_LOG.trn'
WITH STOPAT = @an, RECOVERY, STATS = 10;
GO

-- Dogrulama: silinen kayit PIT veritabaninda GERI GELMIS olmali
SELECT SubeKodu, SubeAdi
FROM KargoTakipDB_PIT.dbo.Subeler
WHERE SubeKodu = 'PIT01';
GO
-- >> 1 satir donduyse point-in-time restore BASARILI.
PRINT '>> Point-in-time restore tamamlandi; silinen kayit geri getirildi.';
GO
