/**********************************************************************************
  PROJE 4 - ADIM 2: Always On Availability Groups (Yüksek Erişilebilirlik)

  Always On AG, bir veritabanının birden çok kopyasını (replica) senkron/asenkron
  tutar. Birincil (primary) yazma alır; ikincil (secondary) replikalar hem
  yedeklilik (failover) hem de OKUMA YÜKÜ DAĞITIMI (readable secondary) sağlar.

  ÖN KOŞULLAR (rapora yazılacak):
    - En az 2 SQL Server örneği (örn. SQLNODE1, SQLNODE2)
    - SQL Server üzerinde Always On özelliği etkin (SQL Server Configuration Manager)
    - Domain Windows Server Failover Cluster (WSFC) VEYA
      kümesiz (clusterless) read-scale AG için CLUSTER_TYPE = NONE
    - Örnekler arası iletişim için endpoint (5022 portu)

  Bu script, iki örnekli senaryonun T-SQL adımlarını gösterir.
  Tek makinede iki named instance kurarak (SQLNODE1 / SQLNODE2) denenebilir.
**********************************************************************************/

/*==================================================================
  2.0) Her iki örnekte de Always On etkinleştirilmeli
       (SQL Server Configuration Manager > Always On High Availability,
        ardından servis yeniden başlatma). Etkin mi kontrol:
==================================================================*/
SELECT SERVERPROPERTY('IsHadrEnabled') AS AlwaysOn_Etkin;  -- 1 olmalı
GO

/*==================================================================
  2.1) [BİRİNCİL ve İKİNCİL örnekte] Endpoint oluştur (replikalar konuşsun)
==================================================================*/
CREATE ENDPOINT Hadr_endpoint
    STATE = STARTED
    AS TCP (LISTENER_PORT = 5022)
    FOR DATABASE_MIRRORING (ROLE = ALL, ENCRYPTION = REQUIRED ALGORITHM AES);
GO

/*==================================================================
  2.2) AG için veritabanını hazırla (FULL recovery + tam+log yedek)
       AG'ye katılacak DB'nin önce yedeği alınıp ikincil örneğe
       NORECOVERY ile yüklenmesi gerekir.
==================================================================*/
ALTER DATABASE KargoTakipDB SET RECOVERY FULL;
GO
BACKUP DATABASE KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\AG_seed_FULL.bak' WITH INIT, COMPRESSION;
BACKUP LOG KargoTakipDB
TO DISK = N'C:\SQLBackup\KargoTakipDB\AG_seed_LOG.trn' WITH INIT, COMPRESSION;
GO
-- [İKİNCİL örnekte] NORECOVERY ile geri yükle:
/*
RESTORE DATABASE KargoTakipDB FROM DISK = N'...\AG_seed_FULL.bak' WITH NORECOVERY;
RESTORE LOG      KargoTakipDB FROM DISK = N'...\AG_seed_LOG.trn'  WITH NORECOVERY;
*/

/*==================================================================
  2.3) [BİRİNCİL örnekte] Availability Group oluştur
       Kümesiz (read-scale) örnek: CLUSTER_TYPE = NONE
==================================================================*/
CREATE AVAILABILITY GROUP KargoTakip_AG
WITH (CLUSTER_TYPE = NONE)          -- WSFC varsa bu satırı kaldırın
FOR DATABASE KargoTakipDB
REPLICA ON
  N'SQLNODE1' WITH (
     ENDPOINT_URL = N'TCP://SQLNODE1.local:5022',
     AVAILABILITY_MODE = SYNCHRONOUS_COMMIT,   -- senkron: veri kaybı yok
     FAILOVER_MODE = MANUAL,
     SECONDARY_ROLE (ALLOW_CONNECTIONS = ALL)  -- okunabilir ikincil
  ),
  N'SQLNODE2' WITH (
     ENDPOINT_URL = N'TCP://SQLNODE2.local:5022',
     AVAILABILITY_MODE = SYNCHRONOUS_COMMIT,
     FAILOVER_MODE = MANUAL,
     SECONDARY_ROLE (ALLOW_CONNECTIONS = ALL)
  );
GO

/*==================================================================
  2.4) [İKİNCİL örnekte] AG'ye katıl ve veritabanını ekle
==================================================================*/
/*
ALTER AVAILABILITY GROUP KargoTakip_AG JOIN WITH (CLUSTER_TYPE = NONE);
ALTER DATABASE KargoTakipDB SET HADR AVAILABILITY GROUP = KargoTakip_AG;
*/

/*==================================================================
  2.5) LISTENER (tek bağlantı noktası) - uygulama bununla bağlanır
       Okuma isteklerini ReadOnly intent ile ikincil replikaya yönlendirme
       için read-only routing yapılandırılır.
==================================================================*/
/*
ALTER AVAILABILITY GROUP KargoTakip_AG
ADD LISTENER N'KargoTakipLst' (WITH IP ((N'192.168.1.50', N'255.255.255.0')), PORT = 1433);
*/

/*==================================================================
  2.6) DURUM İZLEME - AG sağlığı ve senkronizasyon
==================================================================*/
SELECT ag.name AS AG, ar.replica_server_name AS Replica,
       hars.role_desc AS Rol, hars.synchronization_health_desc AS Saglik,
       drs.synchronization_state_desc AS SenkronDurum
FROM sys.availability_groups ag
JOIN sys.availability_replicas ar ON ag.group_id = ar.group_id
JOIN sys.dm_hadr_availability_replica_states hars ON ar.replica_id = hars.replica_id
LEFT JOIN sys.dm_hadr_database_replica_states drs ON ar.replica_id = drs.replica_id;
GO
PRINT '>> Always On AG yapılandırma adımları (2 örnekli senaryo) tamamlandı.';
GO
