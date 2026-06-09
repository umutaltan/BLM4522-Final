-- Adim 6.4: Otomatik restore testi
-- Yedegi gecici bir DB'ye geri yukleyip satir sayisini ve butunlugunu dogrular,
-- sonra gecici DB'yi siler. Bu prosedur duzenli (orn. haftalik) calistirilarak
-- "yedek gercekten geri yuklenebiliyor" surekli kanitlanir.

USE master;
GO

CREATE OR ALTER PROCEDURE dbo.usp_YedekRestoreTest
    @YedekYolu NVARCHAR(260)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @testDB SYSNAME = N'_RestoreTest_Gecici';

    -- Varsa eski test DB'sini temizle
    IF DB_ID(@testDB) IS NOT NULL
        EXEC('ALTER DATABASE [' + @testDB + '] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [' + @testDB + ']');

    -- Once yedegi dogrula
    RESTORE VERIFYONLY FROM DISK = @YedekYolu WITH CHECKSUM;

    -- Gecici DB'ye geri yukle
    DECLARE @mdf NVARCHAR(260) = N'C:\SQLBackup\KargoTakipDB\' + @testDB + N'.mdf';
    DECLARE @ldf NVARCHAR(260) = N'C:\SQLBackup\KargoTakipDB\' + @testDB + N'.ldf';

    RESTORE DATABASE @testDB FROM DISK = @YedekYolu
    WITH MOVE 'KargoTakipDB'     TO @mdf,
         MOVE 'KargoTakipDB_log' TO @ldf,
         RECOVERY, REPLACE;

    -- Dogrulama: temel tablonun satir sayisi
    DECLARE @sql NVARCHAR(MAX) =
        N'SELECT ''Restore Testi OK'' AS Sonuc, COUNT(*) AS GonderiSayisi FROM [' + @testDB + N'].dbo.Gonderiler;';
    EXEC sp_executesql @sql;

    -- Butunluk kontrolu
    DBCC CHECKDB (@testDB) WITH NO_INFOMSGS;

    -- Temizlik
    EXEC('ALTER DATABASE [' + @testDB + '] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [' + @testDB + ']');
    PRINT '>> Yedek restore testi BASARILI: ' + @YedekYolu;
END
GO

-- Testi calistir
EXEC dbo.usp_YedekRestoreTest @YedekYolu = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak';
GO
PRINT '>> Otomatik restore testi tamamlandi.';
GO
