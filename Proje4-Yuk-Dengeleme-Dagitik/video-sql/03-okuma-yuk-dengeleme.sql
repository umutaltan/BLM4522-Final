/**********************************************************************
  Dosya 03 - OKUMA YUKUNU KOPYAYA DAGITMAK (load balancing)
  Raporlama/analiz sorgulari KOPYADAN calisir; boylece birincil
  sunucu yazma isine odaklanir. Kopya salt-okunur oldugu icin
  uzerine yazma denemesi BEKLENEN bir hata verir.
**********************************************************************/
USE KargoTakipDB_Replica;
GO

-- AGIR RAPOR SORGUSU -> kopyadan (birincil yorulmaz)
SELECT s.Sehir,
       COUNT(*)        AS GonderiSayisi,
       SUM(g.Ucret)    AS ToplamUcret,
       AVG(g.Ucret)    AS OrtUcret
FROM dbo.Gonderiler g
JOIN dbo.Subeler   s ON s.SubeID = g.CikisSubeID
GROUP BY s.Sehir
ORDER BY GonderiSayisi DESC;
GO

-- KOPYA SALT-OKUNUR: yazma denemesi hata vermeli (BEKLENEN)
BEGIN TRY
    INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
    VALUES ('XXX', N'Olmamali', N'İzmir', N'Şube', '2026-06-08');
    SELECT 'HATA: kopyaya yazilabildi (beklenmiyordu)' AS Sonuc;
END TRY
BEGIN CATCH
    SELECT 'Beklenen hata (kopya salt-okunur): ' + ERROR_MESSAGE() AS Sonuc;
END CATCH
GO
