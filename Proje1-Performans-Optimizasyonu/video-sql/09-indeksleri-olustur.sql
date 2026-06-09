-- Adim 2.2: Dogru indekslerin olusturulmasi.
-- Her indeksi neden kurdugumuzu yorum olarak yazdim. "Cok indeks iyidir" diye
-- bir kural yok; her indeksin okuma faydasi ile yazma maliyeti tartilmali.
-- DROP IF EXISTS ile dosya tekrar calistirilabilir (hata vermez).

USE KargoTakipDB;
GO

-- Sorgu A icin: GonderiID'ye gore arama + HareketZamani sapralamasi.
-- SubeID ve HareketTipi'ni INCLUDE ederek "covering index" yapiyoruz; boylece
-- sorgu sadece bu indeksten okunur, asil tabloya key lookup gerekmez.
DROP INDEX IF EXISTS IX_Hareket_GonderiID ON dbo.GonderiHareketleri;
CREATE NONCLUSTERED INDEX IX_Hareket_GonderiID
    ON dbo.GonderiHareketleri (GonderiID, HareketZamani)
    INCLUDE (SubeID, HareketTipi);
GO

-- Sorgu B icin: TakipNo benzersiz oldugundan UNIQUE indeks. Hem hizli arama
-- saglar hem de "ayni takip no iki kez girilemez" is kuralini garanti eder.
DROP INDEX IF EXISTS UX_Gonderi_TakipNo ON dbo.Gonderiler;
CREATE UNIQUE NONCLUSTERED INDEX UX_Gonderi_TakipNo
    ON dbo.Gonderiler (TakipNo);
GO

-- Sorgu C icin: HareketTipi + tarih araligi. Bilesik (composite) indeks.
-- DMV'nin onerisiyle de uyumlu; WHERE HareketTipi=... AND HareketZamani aralik
-- sorgusunda dogrudan Index Seek saglar.
DROP INDEX IF EXISTS IX_Hareket_TipTarih ON dbo.GonderiHareketleri;
CREATE NONCLUSTERED INDEX IX_Hareket_TipTarih
    ON dbo.GonderiHareketleri (HareketTipi, HareketZamani);
GO

-- Sik join yapilan yabanci anahtarlara da indeks (join performansi icin)
DROP INDEX IF EXISTS IX_Gonderi_GonderenID ON dbo.Gonderiler;
DROP INDEX IF EXISTS IX_Gonderi_CikisSube  ON dbo.Gonderiler;
CREATE NONCLUSTERED INDEX IX_Gonderi_GonderenID ON dbo.Gonderiler (GonderenID);
CREATE NONCLUSTERED INDEX IX_Gonderi_CikisSube  ON dbo.Gonderiler (CikisSubeID);
GO

PRINT '>> Indeksler olusturuldu. Simdi ayni sorgulari tekrar olcecegiz.';
GO
