/**********************************************************************************
  PROJE 2 - ADIM 6: Test Yedekleme Senaryoları (Yedek Doğrulama)
  "Yedek almak yetmez; geri yüklenebildiğini KANITLAMAK gerekir."
  - RESTORE VERIFYONLY ile yedeğin okunabilirliği
  - CHECKSUM ile bütünlük
  - Otomatik "restore test" prosedürü
**********************************************************************************/
USE master;
GO

/*------------------------------------------------------------------
  6.1) Yedeğin geçerliliğini doğrula (geri yüklemeden)
------------------------------------------------------------------*/
RESTORE VERIFYONLY
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH CHECKSUM;
GO
-- "The backup set ... is valid." mesajı bekleniyor.

/*------------------------------------------------------------------
  6.2) Yedek dosyasının içeriğini ve başlık bilgisini incele
------------------------------------------------------------------*/
RESTORE HEADERONLY  FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
RESTORE FILELISTONLY FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
GO

/*------------------------------------------------------------------
  6.3) Veritabanı bütünlük kontrolü (corruption testi)
------------------------------------------------------------------*/
USE KargoTakipDB;
GO
DBCC CHECKDB ('KargoTakipDB') WITH NO_INFOMSGS, ALL_ERRORMSGS;
GO
-- Hata dönmemesi sağlıklı veritabanı demektir. Yedeği alınan DB sağlıklı olmalı.

/*------------------------------------------------------------------
  6.4) OTOMATİK RESTORE TESTİ
       Yedeği geçici bir DB'ye geri yükleyip satır sayısını doğrular,
       sonra geçici DB'yi siler. Düzenli (örn. haftalık) çalıştırılmalı.
------------------------------------------------------------------*/
USE master;
GO
CREATE OR ALTER PROCEDURE dbo.usp_YedekRestoreTest
    @YedekYolu NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @testDB SYSNAME = N'_RestoreTest_Gecici';

    IF DB_ID(@testDB) IS NOT NULL
        EXEC('ALTER DATABASE [' + @testDB + '] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [' + @testDB + ']');

    -- Önce yedeği doğrula
    RESTORE VERIFYONLY FROM DISK = @YedekYolu WITH CHECKSUM;

    -- Geçici DB'ye geri yükle
    DECLARE @mdf NVARCHAR(260) = N'C:\SQLBackup\KargoTakipDB\' + @testDB + N'.mdf';
    DECLARE @ldf NVARCHAR(260) = N'C:\SQLBackup\KargoTakipDB\' + @testDB + N'.ldf';

    RESTORE DATABASE @testDB FROM DISK = @YedekYolu
    WITH MOVE 'KargoTakipDB'     TO @mdf,
         MOVE 'KargoTakipDB_log' TO @ldf,
         RECOVERY, REPLACE;

    -- Doğrulama: temel tablonun satır sayısı
    DECLARE @sql NVARCHAR(MAX) =
        N'SELECT ''Restore Testi OK'' AS Sonuc, COUNT(*) AS GonderiSayisi FROM [' + @testDB + N'].dbo.Gonderiler;';
    EXEC sp_executesql @sql;

    -- Bütünlük kontrolü
    DBCC CHECKDB (@testDB) WITH NO_INFOMSGS;

    -- Temizlik
    EXEC('ALTER DATABASE [' + @testDB + '] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [' + @testDB + ']');
    PRINT '>> Yedek restore testi BAŞARILI: ' + @YedekYolu;
END
GO

-- Testi çalıştır
EXEC dbo.usp_YedekRestoreTest @YedekYolu = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
GO
PRINT '>> Yedek doğrulama ve otomatik restore testi tamamlandı.';
GO
