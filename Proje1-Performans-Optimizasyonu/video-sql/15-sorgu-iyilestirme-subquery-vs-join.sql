-- Adim 3.3: Iliskili alt sorgu (correlated subquery) yerine JOIN + GROUP BY.
-- Soru: "her gonderinin son hareket zamani nedir?"
-- Alt sorgulu sürümde, alt sorgu mantiksal olarak her satir icin yeniden
-- degerlendirilir. JOIN + GROUP BY surumu ise veriyi tek geciste toplar; plani
-- daha kararli ve okunmasi daha kolaydir.
--
-- Ctrl+M acik olsun. Iki sorguyu birlikte calistirip plan maliyetlerini
-- (Query cost relative to batch) karsilastiracagiz.

USE KargoTakipDB;
GO

-- KOTU: correlated subquery
SELECT TOP 1000 g.GonderiID, g.TakipNo,
   (SELECT MAX(h.HareketZamani)
    FROM dbo.GonderiHareketleri h
    WHERE h.GonderiID = g.GonderiID) AS SonHareket
FROM dbo.Gonderiler g
ORDER BY g.GonderiID;
GO

-- IYI: tek geciste JOIN + GROUP BY
SELECT TOP 1000 g.GonderiID, g.TakipNo, x.SonHareket
FROM dbo.Gonderiler g
JOIN (
    SELECT GonderiID, MAX(HareketZamani) AS SonHareket
    FROM dbo.GonderiHareketleri
    GROUP BY GonderiID
) x ON x.GonderiID = g.GonderiID
ORDER BY g.GonderiID;
GO
