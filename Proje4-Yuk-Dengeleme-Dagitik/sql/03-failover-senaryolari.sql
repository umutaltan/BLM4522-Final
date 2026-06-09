/**********************************************************************************
  PROJE 4 - ADIM 3: Failover Senaryoları (Yük devretme)
  Birincil sunucu çökerse hizmetin ikincil replikaya devredilmesi.

  İki tür failover:
    - PLANLI (planned): bakım için, veri kaybı olmadan rol değişimi.
    - PLANSIZ (forced): birincil aniden gidince, ikincil zorla devralır
      (asenkron modda veri kaybı riski vardır).
**********************************************************************************/

/*==================================================================
  3.1) PLANLI MANUEL FAILOVER (senkron commit, veri kaybı yok)
       [Devralacak İKİNCİL replikada çalıştırılır]
==================================================================*/
-- ALTER AVAILABILITY GROUP KargoTakip_AG FAILOVER;
-- Açıklama: senkron replikada veri tamamen eşittir; rol sorunsuz değişir.

/*==================================================================
  3.2) ZORLA (FORCED) FAILOVER - birincil aniden gitti
       [Ayakta kalan İKİNCİL replikada çalıştırılır]
==================================================================*/
-- ALTER AVAILABILITY GROUP KargoTakip_AG FORCE_FAILOVER_ALLOW_DATA_LOSS;
-- UYARI: Veri kaybı olabilir. Yalnızca birincil gerçekten erişilemezse kullanılır.

/*==================================================================
  3.3) Failover'ı GÖZLEMLEME - hangi replika şu an birincil?
==================================================================*/
SELECT
    ag.name                         AS AG,
    ar.replica_server_name          AS Replica,
    hars.role_desc                  AS GuncelRol,           -- PRIMARY / SECONDARY
    hars.operational_state_desc     AS Durum,
    hars.synchronization_health_desc AS Saglik
FROM sys.availability_groups ag
JOIN sys.availability_replicas ar ON ag.group_id = ar.group_id
JOIN sys.dm_hadr_availability_replica_states hars ON ar.replica_id = hars.replica_id;
GO

/*==================================================================
  3.4) Failover GEÇMİŞİ / olayları (AG için kümesiz senaryoda)
       WSFC varsa Failover Cluster Manager ve Always On Dashboard kullanılır.
==================================================================*/
-- AG sağlık olayları:
SELECT TOP 50 *
FROM sys.dm_hadr_availability_group_states;
GO

/*==================================================================
  3.5) TEK MAKİNEDE DEMO EDİLEBİLİR ALTERNATİF: Log Shipping ile failover
       Always On için 2 örnek zorsa, log shipping ile sıcak yedek (warm standby)
       ve manuel failover (role-switch) gösterilebilir.
       Adımlar (özet):
         1. Birincil: BACKUP LOG ... -> paylaşılan klasör
         2. İkincil:  RESTORE LOG ... WITH STANDBY (okunabilir!) veya NORECOVERY
         3. Failover: ikincilde son logu uygulayıp RESTORE ... WITH RECOVERY
         4. Uygulamayı yeni birincile yönlendir
==================================================================*/
-- Örnek standby restore (okunabilir ikincil):
/*
RESTORE LOG KargoTakipDB_Standby
FROM DISK = N'C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG.trn'
WITH STANDBY = N'C:\SQLBackup\KargoTakipDB\standby_undo.bak';
-- Failover anında:
RESTORE DATABASE KargoTakipDB_Standby WITH RECOVERY;
*/

PRINT '>> Failover senaryoları (planlı/zorla) ve log shipping alternatifi gösterildi.';
GO
