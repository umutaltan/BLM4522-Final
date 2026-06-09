/**********************************************************************
  Dosya 02 - OKUNABILIR IKINCIL KOPYA OLUSTUR (warm standby)
  Birincilden tam yedek alip KargoTakipDB_Replica'ya STANDBY ile
  geri yukluyoruz. STANDBY = kopya SALT-OKUNUR ama OKUNABILIR olur.
  (Always On'daki "readable secondary" mantiginin tek instance karsiligi.)
**********************************************************************/
USE master;
GO

-- 1) Birincilden tam yedek (kopyanin tohumu / seed)
BACKUP DATABASE KargoTakipDB
TO DISK = 'C:\SQLBackup\Proje4\REPL_FULL.bak'
WITH INIT, FORMAT, NAME = 'KargoTakipDB Tam (replica seed)';
GO

-- 2) Varsa eski kopyayi dusur (tekrar calistirilabilir olsun)
IF DB_ID('KargoTakipDB_Replica') IS NOT NULL
BEGIN
    ALTER DATABASE KargoTakipDB_Replica SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KargoTakipDB_Replica;
END
GO

-- 3) Tam yedegi STANDBY ile geri yukle -> OKUNABILIR ikincil kopya
RESTORE DATABASE KargoTakipDB_Replica
FROM DISK = 'C:\SQLBackup\Proje4\REPL_FULL.bak'
WITH MOVE 'KargoTakipDB'     TO 'C:\SQLBackup\Proje4\KargoTakipDB_Replica.mdf',
     MOVE 'KargoTakipDB_log' TO 'C:\SQLBackup\Proje4\KargoTakipDB_Replica_log.ldf',
     STANDBY = 'C:\SQLBackup\Proje4\Replica_undo.bak';
GO

-- Kopya hazir mi? (is_in_standby = 1 beklenir)
SELECT name, state_desc, is_in_standby
FROM sys.databases
WHERE name = 'KargoTakipDB_Replica';

-- Birincil ve kopya sube sayilari su an esit olmali
SELECT 'BIRINCIL' AS Sunucu, COUNT(*) AS SubeSayisi FROM KargoTakipDB.dbo.Subeler
UNION ALL
SELECT 'KOPYA',             COUNT(*)               FROM KargoTakipDB_Replica.dbo.Subeler;
GO
