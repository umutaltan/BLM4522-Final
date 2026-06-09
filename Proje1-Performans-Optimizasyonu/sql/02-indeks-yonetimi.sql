/**********************************************************************************
  PROJE 1 - ADIM 2: İndeks Yönetimi
  - Doğru indekslerin eklenmesi
  - Eksik / gereksiz (duplicate, kullanılmayan) indekslerin tespiti
  - İndeks parçalanması (fragmentation) ve bakım (REBUILD/REORGANIZE)
**********************************************************************************/
USE KargoTakipDB;
GO

/*------------------------------------------------------------------
  2.1) İYİLEŞTİRME ÖNCESİ ölçüm
       Aşağıdaki tipik sorguyu indeksSİZ çalıştırıp IO/süreyi not edin.
------------------------------------------------------------------*/
SET STATISTICS IO, TIME ON;

-- Sorgu A: Belirli bir gönderinin tüm hareketleri (uygulamada çok sık çalışır)
SELECT HareketID, SubeID, HareketTipi, HareketZamani
FROM dbo.GonderiHareketleri
WHERE GonderiID = 123456
ORDER BY HareketZamani;

-- Sorgu B: Takip numarasından gönderi bulma
SELECT GonderiID, Durum, Ucret, OlusturmaTarihi
FROM dbo.Gonderiler
WHERE TakipNo = 'KRG000123456';

-- Sorgu C: Tarih aralığında teslim edilen gönderiler (raporlama)
SELECT COUNT(*) AS TeslimSayisi
FROM dbo.GonderiHareketleri
WHERE HareketTipi = N'Teslim Edildi'
  AND HareketZamani >= '2025-01-01' AND HareketZamani < '2025-04-01';

SET STATISTICS IO, TIME OFF;
GO
-- >> RAPORA: Bu üç sorgunun "logical reads" ve "elapsed time" değerlerini kaydedin.
--    İndekssiz halde GonderiHareketleri/Gonderiler üzerinde TABLE SCAN görülür.

/*------------------------------------------------------------------
  2.2) DOĞRU İNDEKSLERİN OLUŞTURULMASI
------------------------------------------------------------------*/

-- Sorgu A için: GonderiID'ye göre arama + HareketZamani sıralaması.
-- HareketTipi/SubeID INCLUDE ederek "covering index" yapıyoruz (key lookup'ı önler).
CREATE NONCLUSTERED INDEX IX_Hareket_GonderiID
    ON dbo.GonderiHareketleri (GonderiID, HareketZamani)
    INCLUDE (SubeID, HareketTipi);
GO

-- Sorgu B için: TakipNo'ya göre tekil arama. (TakipNo iş açısından benzersiz)
CREATE UNIQUE NONCLUSTERED INDEX UX_Gonderi_TakipNo
    ON dbo.Gonderiler (TakipNo);
GO

-- Sorgu C için: HareketTipi + tarih aralığı. Bileşik (composite) indeks.
-- DMV'nin "HareketTipi" önerisiyle uyumludur. WHERE HareketTipi = ... AND
-- HareketZamani BETWEEN ... sorgusunda doğrudan Index Seek sağlar.
CREATE NONCLUSTERED INDEX IX_Hareket_TipTarih
    ON dbo.GonderiHareketleri (HareketTipi, HareketZamani);
GO

-- (NOT: Alternatif olarak yalnızca "Teslim Edildi" satırlarını tutan bir
--  filtrelenmiş indeks de kurulabilir; ancak bileşik indeks bu sorguda
--  optimizer tarafından daha güvenilir şekilde seçilmektedir.)

-- Sık kullanılan yabancı anahtarlara da indeks (join performansı)
CREATE NONCLUSTERED INDEX IX_Gonderi_GonderenID ON dbo.Gonderiler (GonderenID);
CREATE NONCLUSTERED INDEX IX_Gonderi_CikisSube  ON dbo.Gonderiler (CikisSubeID);
GO

/*------------------------------------------------------------------
  2.3) İYİLEŞTİRME SONRASI ölçüm - aynı sorguları tekrar çalıştır
------------------------------------------------------------------*/
SET STATISTICS IO, TIME ON;

SELECT HareketID, SubeID, HareketTipi, HareketZamani
FROM dbo.GonderiHareketleri
WHERE GonderiID = 123456
ORDER BY HareketZamani;

SELECT GonderiID, Durum, Ucret, OlusturmaTarihi
FROM dbo.Gonderiler
WHERE TakipNo = 'KRG000123456';

SELECT COUNT(*) AS TeslimSayisi
FROM dbo.GonderiHareketleri
WHERE HareketTipi = N'Teslim Edildi'
  AND HareketZamani >= '2025-01-01' AND HareketZamani < '2025-04-01';

SET STATISTICS IO, TIME OFF;
GO
-- >> RAPORA: Logical reads'in nasıl düştüğünü (örn. binlerce -> birkaç sayfa)
--    ve Index Seek'e geçişi ekran görüntüsüyle karşılaştırın.

/*------------------------------------------------------------------
  2.4) GEREKSİZ / KULLANILMAYAN İNDEKSLERİN TESPİTİ
------------------------------------------------------------------*/
-- (a) Hiç okunmayan ama yazma maliyeti olan indeksler
SELECT
    OBJECT_NAME(i.object_id)  AS Tablo,
    i.name                    AS Indeks,
    us.user_seeks + us.user_scans + us.user_lookups AS ToplamOkuma,
    us.user_updates           AS ToplamYazma
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats us
       ON us.object_id = i.object_id AND us.index_id = i.index_id AND us.database_id = DB_ID()
WHERE i.type_desc = 'NONCLUSTERED'
  AND OBJECTPROPERTY(i.object_id,'IsUserTable') = 1
ORDER BY ToplamOkuma ASC, ToplamYazma DESC;
-- >> Okuması 0, yazması yüksek olan indeks "gereksiz" adayıdır -> DROP düşünülür.

-- (b) Örnek: Bilinçli olarak gereksiz bir indeks oluşturup tespit/temizleme gösterimi
CREATE NONCLUSTERED INDEX IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri (Aciklama);
GO
-- ... bu indeks hiçbir sorguda kullanılmaz; raporda tespit edip kaldırıyoruz:
DROP INDEX IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri;
GO

/*------------------------------------------------------------------
  2.5) İNDEKS PARÇALANMASI (FRAGMENTATION) ve BAKIM
------------------------------------------------------------------*/
-- Parçalanma oranını ölç
SELECT
    OBJECT_NAME(ps.object_id)            AS Tablo,
    i.name                               AS Indeks,
    ps.index_type_desc                   AS Tip,
    CAST(ps.avg_fragmentation_in_percent AS DECIMAL(5,2)) AS ParcalanmaYuzde,
    ps.page_count                        AS SayfaSayisi
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ps
JOIN sys.indexes i ON i.object_id = ps.object_id AND i.index_id = ps.index_id
WHERE ps.page_count > 100        -- küçük indeksleri ele
ORDER BY ps.avg_fragmentation_in_percent DESC;
GO

-- Bakım kuralı: %5-30 arası REORGANIZE, %30 üzeri REBUILD
-- Örnek manuel bakım:
ALTER INDEX IX_Hareket_GonderiID ON dbo.GonderiHareketleri REBUILD;
ALTER INDEX ALL ON dbo.Gonderiler REORGANIZE;
GO

-- İstatistikleri güncelle (optimizer için güncel veri dağılımı)
UPDATE STATISTICS dbo.GonderiHareketleri WITH FULLSCAN;
UPDATE STATISTICS dbo.Gonderiler         WITH FULLSCAN;
GO
PRINT '>> İndeks yönetimi ve bakım adımları tamamlandı.';
GO
