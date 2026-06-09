-- Adim 4 (devam): Kazadan SONRA log yedegi al.
-- Bu log, hem "guvenli ani" hem de "kazayi" icerir. Restore'da STOPAT ile
-- guvenli ana kadar uygulayip kazadan hemen oncesine donecegiz.

USE master;
GO

BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\PIT_LOG.trn'
WITH INIT, NAME = N'PIT-Log', STATS = 10;
GO

PRINT '>> Kazayi iceren LOG yedegi alindi: PIT_LOG.trn';
GO
