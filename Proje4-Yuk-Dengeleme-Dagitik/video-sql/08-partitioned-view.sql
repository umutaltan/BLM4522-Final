/**********************************************************************
  Dosya 08 - PARTITIONED VIEW + SORGU YONLENDIRME
  Iki shard'i tek bir view altinda birlestiriyoruz. Kullanici
  sharding'i gormez, tek tablo gibi sorgular. Tek bir bolge
  istenince optimizer CHECK constraint sayesinde SADECE ilgili
  shard'a gider (partition elimination = sorgu yonlendirme).
  -> Once Ctrl+M ile "Include Actual Execution Plan" acik olsun.
**********************************************************************/
USE KargoTakipDB_Dagitik;
GO

CREATE OR ALTER VIEW dbo.vw_Gonderiler_Tum
AS
    SELECT Bolge, GonderiID, TakipNo, Sehir, Ucret FROM dbo.Gonderiler_B1
    UNION ALL
    SELECT Bolge, GonderiID, TakipNo, Sehir, Ucret FROM dbo.Gonderiler_B2;
GO

-- Tum dagitik veri TEK view'den (kullanici iki tablo oldugunu bilmez):
SELECT Bolge, COUNT(*) AS Satir, SUM(Ucret) AS ToplamUcret
FROM dbo.vw_Gonderiler_Tum
GROUP BY Bolge;
GO

-- SORGU YONLENDIRME KANITI:
-- Sadece B1 istenince yalnizca Gonderiler_B1 okunur (B2'ye hic dokunulmaz).
-- Messages sekmesinde 'Gonderiler_B2' icin satir gormeyeceksin.
SET STATISTICS IO ON;
PRINT '--- Yalnizca B1 sorgusu: sadece Gonderiler_B1 okunmali ---';
SELECT COUNT(*) AS B1Satir, AVG(Ucret) AS B1OrtUcret
FROM dbo.vw_Gonderiler_Tum
WHERE Bolge = 'B1';
SET STATISTICS IO OFF;
GO
