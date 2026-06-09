-- Adim 3.4: Window fonksiyonu ile "son hareketin tum detayi".
-- Sadece son hareketin zamanini degil, o satirin tipini ve subesini de istiyorsak
-- ROW_NUMBER() ile her gonderinin hareketlerini zamana gore siralayip ilkini aliriz.
-- Bu, ayni isi gruplamayla yapmaya calismaktan cok daha temiz bir cozumdur.

USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

WITH SonHareket AS (
    SELECT h.GonderiID, h.HareketTipi, h.HareketZamani, h.SubeID,
           ROW_NUMBER() OVER (PARTITION BY h.GonderiID
                              ORDER BY h.HareketZamani DESC) AS sira
    FROM dbo.GonderiHareketleri h
)
SELECT TOP 1000 GonderiID, HareketTipi, HareketZamani, SubeID
FROM SonHareket
WHERE sira = 1            -- her gonderiden sadece en guncel hareket
ORDER BY GonderiID;
GO

SET STATISTICS IO, TIME OFF;
GO
