-- Adim 2.4: Aldigimiz yedekleri tek listede gorelim.
-- SQL Server her yedegi msdb veritabaninda kaydeder; oradan raporluyoruz.
-- Boylece TAM / FARK / LOG kayitlarini ve boyut farklarini gorebiliriz.

USE master;
GO

SELECT
    bs.database_name        AS Veritabani,
    CASE bs.type WHEN 'D' THEN 'TAM'
                 WHEN 'I' THEN 'FARK'
                 WHEN 'L' THEN 'LOG'
                 ELSE bs.type END                            AS YedekTipi,
    bs.backup_start_date                                     AS BaslangicZamani,
    CAST(bs.backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2))  AS BoyutMB,
    bmf.physical_device_name                                 AS DosyaYolu
FROM msdb.dbo.backupset bs
JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name = 'KargoTakipDB'
ORDER BY bs.backup_start_date DESC;
GO

-- Tipik strateji: haftada 1 TAM + her gun FARK + her saat LOG.
-- Bu kombinasyon dusuk veri kaybi (RPO) ile makul depolama maliyetini dengeler.
