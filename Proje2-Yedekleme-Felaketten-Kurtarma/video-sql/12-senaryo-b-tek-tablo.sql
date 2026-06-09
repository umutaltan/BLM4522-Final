-- Adim 5 - SENARYO B: Yanlislikla silinen tek bir kayit
-- Tum veritabanini geri yuklemek yerine, yedekten acilmis kopyadan (KargoTakipDB_DR)
-- sadece o kaydi geri kopyalamak cok daha hizli ve az kesintilidir.
--
-- NOT: Tarifeler/Subeler gibi tablolara baska tablolar foreign key ile bagli;
-- onlardan satir silmek FK hatasi verir. Bu yuzden hicbir tablonun referans
-- vermedigi "Calisanlar" tablosundan bir kaydi ornek aliyoruz (FK-guvenli).

USE KargoTakipDB;
GO

-- Once silinecek kaydin var oldugunu gorelim
SELECT 'Silmeden once' AS Durum, CalisanID, Ad, Soyad, Gorev
FROM dbo.Calisanlar WHERE CalisanID = 1;
GO

-- *** KAZA *** : 1 numarali calisani yanlislikla siliyoruz
DELETE FROM dbo.Calisanlar WHERE CalisanID = 1;
PRINT 'Kaza: CalisanID = 1 silindi.';
GO

-- Kurtarma: KargoTakipDB_DR kopyasindan ayni kaydi geri al.
-- CalisanID IDENTITY oldugu icin orijinal ID'yi korumak adina IDENTITY_INSERT aciyoruz.
SET IDENTITY_INSERT dbo.Calisanlar ON;
INSERT INTO dbo.Calisanlar (CalisanID, Ad, Soyad, Gorev, SubeID, IseGirisTar, Maas)
SELECT dr.CalisanID, dr.Ad, dr.Soyad, dr.Gorev, dr.SubeID, dr.IseGirisTar, dr.Maas
FROM KargoTakipDB_DR.dbo.Calisanlar dr
WHERE dr.CalisanID = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.Calisanlar c WHERE c.CalisanID = dr.CalisanID);
SET IDENTITY_INSERT dbo.Calisanlar OFF;
GO

-- Dogrulama: kayit geri geldi mi?
SELECT 'SENARYO B - Geri getirilen calisan' AS Aciklama, CalisanID, Ad, Soyad, Gorev
FROM dbo.Calisanlar WHERE CalisanID = 1;
GO
PRINT '>> Senaryo B: tek kayit yedek kopyadan geri getirildi.';
GO

/*============================================================================
  SENARYO C (yontem gosterimi): Veritabani bozuldu (SUSPECT)
  Gercek bir bozulmayi simule etmek riskli oldugundan sadece YONTEMI aciklariz:

  1) Once "tail-log" (kuyruk logu) yedegini al - hasarli DB'de bile son islemleri
     kurtarmak icin:
       BACKUP LOG KargoTakipDB
       TO DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_TAIL.trn'
       WITH NORECOVERY, NO_TRUNCATE;
  2) Sonra TAM -> FARK -> LOG -> TAIL zincirini NORECOVERY ile yukleyip
     en son TAIL'i RECOVERY ile kapatirsiniz.
  Boylece son yedekten bu yana yapilan islemler de kaybedilmemis olur.
============================================================================*/
