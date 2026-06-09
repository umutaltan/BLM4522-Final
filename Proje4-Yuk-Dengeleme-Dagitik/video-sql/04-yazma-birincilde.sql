/**********************************************************************
  Dosya 04 - YAZMA HER ZAMAN BIRINCILDE
  Birincil veritabanina yeni bir sube ekliyoruz (REP01).
  Bu degisiklik kopyaya HENUZ tasinmadi -> kopya bir adim geride
  (asenkron kopyalarin dogasi). Senkronizasyonu dosya 05 yapar.
**********************************************************************/
USE KargoTakipDB;
GO

INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
VALUES ('REP01', N'Replikasyon Test Şubesi', N'İstanbul', N'Şube', '2026-06-08');
GO

-- Birincilde REP01 VAR:
SELECT 'BIRINCIL' AS Sunucu, SubeID, SubeKodu, SubeAdi
FROM KargoTakipDB.dbo.Subeler
WHERE SubeKodu = 'REP01';

-- Kopyada HENUZ YOK (0 satir beklenir):
SELECT 'KOPYA' AS Sunucu, SubeID, SubeKodu, SubeAdi
FROM KargoTakipDB_Replica.dbo.Subeler
WHERE SubeKodu = 'REP01';
GO
