/**********************************************************************************
  PROJE 1 - ADIM 3: Sorgu İyileştirme (Query Tuning)
  Uzun süren sorguları analiz edip yeniden yazma teknikleri.
  Her örnekte: KÖTÜ sürüm -> neden yavaş -> İYİ sürüm.
**********************************************************************************/
USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

/*==================================================================
  ÖRNEK 1: Kolon üzerinde fonksiyon kullanımı (non-SARGable)
==================================================================*/
-- KÖTÜ: YEAR(OlusturmaTarihi) kolonu sararak indeksi kullanılamaz hale getirir
SELECT COUNT(*) FROM dbo.Gonderiler
WHERE YEAR(OlusturmaTarihi) = 2025;
GO
-- İYİ: Aralık (range) sorgusu -> indeks seek mümkün
SELECT COUNT(*) FROM dbo.Gonderiler
WHERE OlusturmaTarihi >= '2025-01-01' AND OlusturmaTarihi < '2026-01-01';
GO

/*==================================================================
  ÖRNEK 2: SELECT * yerine sadece gerekli kolonlar
==================================================================*/
-- KÖTÜ: tüm kolonlar -> daha fazla IO, covering index avantajı kaybolur
SELECT * FROM dbo.GonderiHareketleri WHERE GonderiID = 200000;
GO
-- İYİ: yalnız ihtiyaç duyulan kolonlar (IX_Hareket_GonderiID covering olur)
SELECT HareketTipi, HareketZamani FROM dbo.GonderiHareketleri WHERE GonderiID = 200000;
GO

/*==================================================================
  ÖRNEK 3: Alt sorgu (correlated subquery) yerine JOIN/Window fonksiyonu
  "Her gönderinin son hareketi" sorusu.
==================================================================*/
-- KÖTÜ: her satır için tekrar tekrar alt sorgu çalışır
SELECT TOP 1000 g.GonderiID, g.TakipNo,
   (SELECT MAX(h.HareketZamani) FROM dbo.GonderiHareketleri h WHERE h.GonderiID = g.GonderiID) AS SonHareket
FROM dbo.Gonderiler g
ORDER BY g.GonderiID;
GO
-- İYİ: tek geçişte JOIN + GROUP BY
SELECT TOP 1000 g.GonderiID, g.TakipNo, x.SonHareket
FROM dbo.Gonderiler g
JOIN (
    SELECT GonderiID, MAX(HareketZamani) AS SonHareket
    FROM dbo.GonderiHareketleri
    GROUP BY GonderiID
) x ON x.GonderiID = g.GonderiID
ORDER BY g.GonderiID;
GO

/*==================================================================
  ÖRNEK 4: Window fonksiyonu ile "en son hareket satırının detayı"
==================================================================*/
WITH SonHareket AS (
    SELECT h.*,
           ROW_NUMBER() OVER (PARTITION BY h.GonderiID ORDER BY h.HareketZamani DESC) AS sira
    FROM dbo.GonderiHareketleri h
)
SELECT TOP 1000 GonderiID, HareketTipi, HareketZamani, SubeID
FROM SonHareket
WHERE sira = 1
ORDER BY GonderiID;
GO

/*==================================================================
  ÖRNEK 5: Çalıştırma planını inceleme yöntemleri
==================================================================*/
SET STATISTICS IO, TIME OFF;
GO
-- Tahmini plan (çalıştırmadan):  SSMS -> Ctrl+L
-- Gerçek plan (çalıştırarak):    SSMS -> Ctrl+M, sonra sorguyu çalıştır

-- Metinsel plan çıktısı almak için:
SET SHOWPLAN_XML ON;
GO
SELECT g.TakipNo, h.HareketTipi, h.HareketZamani
FROM dbo.Gonderiler g
JOIN dbo.GonderiHareketleri h ON h.GonderiID = g.GonderiID
WHERE g.TakipNo = 'KRG000200000';
GO
SET SHOWPLAN_XML OFF;
GO

/*==================================================================
  ÖRNEK 6: Parametre/değişken ile plan kararlılığı ve OPTION ipuçları
==================================================================*/
DECLARE @durum NVARCHAR(20) = N'İade';
SELECT COUNT(*) FROM dbo.Gonderiler WHERE Durum = @durum
OPTION (RECOMPILE);   -- parametre sniffing sorunlarında güncel plan üretir
GO

PRINT '>> Sorgu iyileştirme örnekleri tamamlandı. Planları SSMS''te karşılaştırın.';
GO
