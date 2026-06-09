-- Adim 6.1-6.2: Yedek dogrulama (geri yuklemeden)
-- Altin kural: test edilmemis yedek = yedek yok sayilir.
-- VERIFYONLY yedegin okunabilir ve tutarli oldugunu, geri yuklemeden kontrol eder.

USE master;
GO

-- Yedek gecerli mi? "The backup set ... is valid." mesajini bekliyoruz.
RESTORE VERIFYONLY
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH CHECKSUM;
GO

-- Yedegin baslik bilgisi (ne zaman, hangi tip, hangi surum)
RESTORE HEADERONLY
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
GO

-- Yedegin icindeki dosyalar (mantiksal/fiziksel adlar)
RESTORE FILELISTONLY
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
GO
