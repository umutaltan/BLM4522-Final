-- Adim 2.5: Indeks parcalanmasi (fragmentation) ve bakim.
-- Zamanla yapilan INSERT/UPDATE/DELETE indeksleri parcalar; bu da okuma
-- performansini dusurur. Once olcuyoruz, sonra duruma gore bakim yapiyoruz.

USE KargoTakipDB;
GO

-- Parcalanma oranini olc (kucuk indeksler yaniltici oldugu icin >100 sayfa filtresi)
SELECT
    OBJECT_NAME(ps.object_id)                             AS Tablo,
    i.name                                                AS Indeks,
    ps.index_type_desc                                    AS Tip,
    CAST(ps.avg_fragmentation_in_percent AS DECIMAL(5,2)) AS ParcalanmaYuzde,
    ps.page_count                                         AS SayfaSayisi
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ps
JOIN sys.indexes i ON i.object_id = ps.object_id AND i.index_id = ps.index_id
WHERE ps.page_count > 100
ORDER BY ps.avg_fragmentation_in_percent DESC;
GO

-- Genel kabul goren kural:
--   %5 - %30 arasi  -> REORGANIZE (hafif, online)
--   %30 ustu        -> REBUILD    (agir ama tamamen yeniler)
ALTER INDEX IX_Hareket_GonderiID ON dbo.GonderiHareketleri REBUILD;
ALTER INDEX ALL ON dbo.Gonderiler REORGANIZE;
GO

-- Son olarak istatistikleri tazeleyelim ki optimizer dogru plan secsin
UPDATE STATISTICS dbo.GonderiHareketleri WITH FULLSCAN;
UPDATE STATISTICS dbo.Gonderiler         WITH FULLSCAN;
GO

PRINT '>> Parcalanma olculdu, bakim yapildi, istatistikler guncellendi.';
GO
