-- Proje 1 - Adim 1: Izleme (once olc)
-- Optimizasyona baslamadan once "hangi tablo buyuk?" diye bakiyoruz.
-- Cunku enerjiyi en cok satira sahip tabloya harcamak mantikli.

USE KargoTakipDB;
GO

-- Her tablonun satir sayisi ve diskte kapladigi yer (MB cinsinden).
SELECT
    t.name                                                AS Tablo,
    p.rows                                                AS SatirSayisi,
    CAST(SUM(a.total_pages) * 8 / 1024.0 AS DECIMAL(10,2)) AS ToplamMB
FROM sys.tables t
JOIN sys.indexes i        ON t.object_id = i.object_id
JOIN sys.partitions p     ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.allocation_units a ON p.partition_id = a.container_id
WHERE i.index_id IN (0, 1)        -- 0 = heap, 1 = clustered (asil veri)
GROUP BY t.name, p.rows
ORDER BY ToplamMB DESC;

-- Beklenen: GonderiHareketleri ~1.2M satir / ~150 MB ile acik ara en buyuk tablo.
-- Bu yuzden indeks ve sorgu denemelerimizin cogu bu tablo uzerinde olacak.
