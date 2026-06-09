-- Adim 3.2: SELECT * yerine sadece gerekli kolonlar.
-- Tum kolonlari cekmek hem gereksiz IO yaratir hem de covering index avantajini
-- yok eder. Sadece ihtiyac duydugumuz kolonlari istersek indeks sorguyu tek
-- basina karsilayabilir.

USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

-- KOTU: butun kolonlar -> daha fazla okuma, key lookup
SELECT * FROM dbo.GonderiHareketleri WHERE GonderiID = 200000;
GO

-- IYI: yalniz gereken iki kolon -> IX_Hareket_GonderiID bunu tek basina karsilar
SELECT HareketTipi, HareketZamani
FROM dbo.GonderiHareketleri
WHERE GonderiID = 200000;
GO

SET STATISTICS IO, TIME OFF;
GO
