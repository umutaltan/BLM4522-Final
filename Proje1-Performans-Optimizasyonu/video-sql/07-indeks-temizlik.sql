-- Adim 2 hazirligi: "Once/sonra" karsilastirmasinin durust olmasi icin,
-- bu projede kuracagimiz indeksler veritabaninda zaten varsa kaldiriyoruz.
-- Boylece bir sonraki adimda (indeks ONCESI olcum) gercekten Table Scan gorecegiz.
-- IF EXISTS sayesinde indeks olmasa bile hata vermez, guvenle calistirilir.

USE KargoTakipDB;
GO

DROP INDEX IF EXISTS IX_Hareket_GonderiID ON dbo.GonderiHareketleri;
DROP INDEX IF EXISTS IX_Hareket_TipTarih  ON dbo.GonderiHareketleri;
DROP INDEX IF EXISTS IX_Gereksiz_Aciklama ON dbo.GonderiHareketleri;
DROP INDEX IF EXISTS UX_Gonderi_TakipNo   ON dbo.Gonderiler;
DROP INDEX IF EXISTS IX_Gonderi_GonderenID ON dbo.Gonderiler;
DROP INDEX IF EXISTS IX_Gonderi_CikisSube  ON dbo.Gonderiler;
GO

PRINT '>> Proje indeksleri temizlendi. Artik temiz bir "oncesi" durumundayiz.';
GO
