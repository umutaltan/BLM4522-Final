-- Adim 3: Otomatik yedekleme (Express Edition icin)
-- ONEMLI: SQL Server Express'te SQL Server Agent YOKTUR, dolayisiyla Agent Job
-- olusturamayiz. Express'te standart cozum sudur:
--   1) Yedek isini yapan bir stored procedure yazariz (asagida).
--   2) Bunu Windows Gorev Zamanlayici (Task Scheduler) + sqlcmd ile zamanlariz
--      (bkz. ayni klasordeki "otomatik-yedek-gorev.cmd" dosyasi).
--
-- Boylece Agent olmadan da "her gun otomatik yedek" hedefine ulasiriz.

USE master;
GO

CREATE OR ALTER PROCEDURE dbo.usp_OtomatikYedek
AS
BEGIN
    SET NOCOUNT ON;

    -- Dosya adlarina tarih-saat damgasi koyuyoruz ki ustune yazmasin
    DECLARE @damga NVARCHAR(20) = FORMAT(GETDATE(), 'yyyyMMdd_HHmmss');

    DECLARE @tamYol NVARCHAR(260) =
        N'C:\SQLBackup\KargoTakipDB\OTO_FULL_' + @damga + N'.bak';
    DECLARE @logYol NVARCHAR(260) =
        N'C:\SQLBackup\KargoTakipDB\OTO_LOG_'  + @damga + N'.trn';

    -- 1) Tam yedek
    BACKUP DATABASE KargoTakipDB TO DISK = @tamYol
    WITH INIT, NAME = N'Otomatik Tam Yedek', STATS = 10;

    -- 2) Log yedek
    BACKUP LOG KargoTakipDB TO DISK = @logYol
    WITH INIT, NAME = N'Otomatik Log Yedek', STATS = 10;

    PRINT '>> Otomatik yedek tamamlandi: ' + @damga;
END
GO

-- Proseduru elle calistirip test edelim (Agent'in "job calistir" karsiligi)
EXEC dbo.usp_OtomatikYedek;
GO

-- Olusan otomatik yedekleri yedek gecmisinde gorelim
SELECT TOP 5
    bs.backup_start_date AS Zaman,
    CASE bs.type WHEN 'D' THEN 'TAM' WHEN 'L' THEN 'LOG' ELSE bs.type END AS Tip,
    bmf.physical_device_name AS Dosya
FROM msdb.dbo.backupset bs
JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name = 'KargoTakipDB' AND bs.name LIKE 'Otomatik%'
ORDER BY bs.backup_start_date DESC;
GO
