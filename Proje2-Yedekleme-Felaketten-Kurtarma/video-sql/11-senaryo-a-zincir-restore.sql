-- Adim 5 - SENARYO A: Tum veritabani kaybi (disk/sunucu coktu)
-- Kurtarma: TAM -> FARK -> LOG zincirini sirayla geri yuklemek.
-- Ana DB'yi gercekten silmek riskli oldugundan, zinciri YENI bir DB'ye
-- (KargoTakipDB_DR) restore ederek kurtarmanin calistigini kanitliyoruz.

USE master;
GO

-- (a) Tam yedek - NORECOVERY (arkasindan fark/log gelecek)
RESTORE DATABASE KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL.bak'
WITH MOVE 'KargoTakipDB'     TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DR.mdf',
     MOVE 'KargoTakipDB_log' TO N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DR.ldf',
     NORECOVERY, REPLACE, STATS = 10;
GO

-- (b) Fark yedek - NORECOVERY
RESTORE DATABASE KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_DIFF.bak'
WITH NORECOVERY, STATS = 10;
GO

-- (c) Log yedek - RECOVERY (artik DB kullanilabilir hale gelsin)
RESTORE LOG KargoTakipDB_DR
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG.trn'
WITH RECOVERY, STATS = 10;
GO

-- Dogrulama: kurtarilan DB'deki satir sayisi
SELECT 'SENARYO A - Kurtarilan Gonderi sayisi' AS Aciklama,
       COUNT(*) AS Gonderiler
FROM KargoTakipDB_DR.dbo.Gonderiler;
GO
PRINT '>> Senaryo A: TAM+FARK+LOG zinciriyle veritabani kurtarildi.';
GO
