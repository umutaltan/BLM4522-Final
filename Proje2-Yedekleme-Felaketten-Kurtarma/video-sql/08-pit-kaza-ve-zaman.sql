-- Adim 4 (devam): Iyi veriyi ekle, geri donulecek ani KAYDET, sonra kazayi yap.
-- "Geri donulecek an"i elle tarih yazmak yerine bir yardimci tabloya kaydediyoruz;
-- restore adiminda oradan otomatik okuyacagiz. Boylece tarih hatasi olmaz.

-- Yardimci tabloyu master'da olustur (silme/restore'dan etkilenmesin diye burada)
USE master;
GO
IF OBJECT_ID('master.dbo.PIT_Zaman') IS NULL
    CREATE TABLE master.dbo.PIT_Zaman (Etiket SYSNAME PRIMARY KEY, An DATETIME2(3));
GO

-- Iyi durum: silinmemesi gereken bir isaret kaydi ekle
USE KargoTakipDB;
GO
INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
VALUES ('PIT01', N'PIT Test Sube - SILINMEMELI', N'Istanbul', N'Sube', GETDATE());
GO

-- Geri donmek istedigimiz ani kaydet (kayit eklendi, kaza henuz olmadi)
DELETE FROM master.dbo.PIT_Zaman WHERE Etiket = 'PIT';
INSERT INTO master.dbo.PIT_Zaman (Etiket, An) VALUES ('PIT', SYSDATETIME());
SELECT An AS GeriDonulecekAn FROM master.dbo.PIT_Zaman WHERE Etiket = 'PIT';
GO

-- Kazayi andan acikca ayirmak icin kisa bir bekleme
WAITFOR DELAY '00:00:03';
GO

-- *** KAZA *** : PIT test subesini yanlislikla siliyoruz
DELETE FROM dbo.Subeler WHERE SubeKodu = 'PIT01';
PRINT '*** Kaza simule edildi: PIT01 subesi silindi. ***';
GO
