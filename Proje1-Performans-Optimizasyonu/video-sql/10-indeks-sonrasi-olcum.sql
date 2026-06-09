-- Adim 2.3: INDEKS SONRASI olcum (kanitin "sonrasi" tarafi)
-- 08 numarali dosyadaki AYNI uc sorguyu birebir tekrar calistiriyoruz.
-- Ctrl+M yine acik olsun. Beklenen: logical reads binlerce sayfadan birkac
-- sayfaya duser ve plan Scan yerine Index Seek'e gecer.

USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

-- Sorgu A
SELECT HareketID, SubeID, HareketTipi, HareketZamani
FROM dbo.GonderiHareketleri
WHERE GonderiID = 123456
ORDER BY HareketZamani;
GO

-- Sorgu B
SELECT GonderiID, Durum, Ucret, OlusturmaTarihi
FROM dbo.Gonderiler
WHERE TakipNo = 'KRG000123456';
GO

-- Sorgu C
SELECT COUNT(*) AS TeslimSayisi
FROM dbo.GonderiHareketleri
WHERE HareketTipi = N'Teslim Edildi'
  AND HareketZamani >= '2025-01-01' AND HareketZamani < '2025-04-01';
GO

SET STATISTICS IO, TIME OFF;
GO

-- >> Asil kanit burada: 08 ile 10'un Messages cikti larini yan yana koyun.
--    reads degerindeki dususu ve Index Seek'e gecisi ekran goruntusuyle gosterin.
