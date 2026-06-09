-- Adim 2.4: Gereksiz / kullanilmayan indekslerin tespiti ve temizligi.
-- Hic okunmayan ama her INSERT/UPDATE'te guncellenmesi gereken indeks, hem disk
-- israfi hem de yazma performansini dusuren bir yuktur. Tespit edip kaldiririz.

USE KargoTakipDB;
GO

-- (a) Indekslerin kullanim istatistigi: okuma az + yazma cok olan = gereksiz aday
SELECT
    OBJECT_NAME(i.object_id)                         AS Tablo,
    i.name                                           AS Indeks,
    us.user_seeks + us.user_scans + us.user_lookups  AS ToplamOkuma,
    us.user_updates                                  AS ToplamYazma
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats us
       ON us.object_id = i.object_id
      AND us.index_id  = i.index_id
      AND us.database_id = DB_ID()
WHERE i.type_desc = 'NONCLUSTERED'
  AND OBJECTPROPERTY(i.object_id, 'IsUserTable') = 1
ORDER BY ToplamOkuma ASC, ToplamYazma DESC;
GO

-- (b) Demo: bilerek bir ise yaramaz indeks kuruyoruz (Aciklama kolonu uzerinde).
--     Hicbir sorgumuz bu kolonla filtrelemiyor, yani hic okunmayacak.
DROP INDEX IF EXISTS IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri;
CREATE NONCLUSTERED INDEX IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri (Aciklama);
GO

-- ... ve gereksiz oldugu icin hemen kaldiriyoruz:
DROP INDEX IF EXISTS IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri;
GO

PRINT '>> Gereksiz indeks tespit edilip kaldirildi.';
GO
