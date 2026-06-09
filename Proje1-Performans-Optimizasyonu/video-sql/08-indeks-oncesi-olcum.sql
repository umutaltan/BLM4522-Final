-- Adim 2.1: INDEKS ONCESI olcum (kanitin "oncesi" tarafi)
-- Uc tipik sorguyu indekssiz calistiriyoruz. Amac: logical reads ve elapsed time
-- degerlerini not etmek. Indekssiz halde bu sorgular koca tabloyu bastan sona
-- tarar (Table / Clustered Index Scan).
--
-- ONEMLI: Calistirmadan once SSMS'te Ctrl+M (Include Actual Execution Plan) acik olsun.
-- Sonuc gelince "Messages" sekmesinde reads, "Execution plan" sekmesinde Scan gorulecek.

USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

-- Sorgu A: Belirli bir gonderinin tum hareketleri (uygulamada cok sik calisir)
SELECT HareketID, SubeID, HareketTipi, HareketZamani
FROM dbo.GonderiHareketleri
WHERE GonderiID = 123456
ORDER BY HareketZamani;
GO

-- Sorgu B: Takip numarasindan gonderi bulma
SELECT GonderiID, Durum, Ucret, OlusturmaTarihi
FROM dbo.Gonderiler
WHERE TakipNo = 'KRG000123456';
GO

-- Sorgu C: Tarih araliginda teslim edilen gonderi sayisi (raporlama)
SELECT COUNT(*) AS TeslimSayisi
FROM dbo.GonderiHareketleri
WHERE HareketTipi = N'Teslim Edildi'
  AND HareketZamani >= '2025-01-01' AND HareketZamani < '2025-04-01';
GO

SET STATISTICS IO, TIME OFF;
GO

-- >> Bu uc sorgunun "logical reads" degerlerini aklinizda tutun (binlerce sayfa).
--    Ekran goruntusu: Messages (yuksek reads) + Execution plan (Scan + Missing Index uyarisi).
