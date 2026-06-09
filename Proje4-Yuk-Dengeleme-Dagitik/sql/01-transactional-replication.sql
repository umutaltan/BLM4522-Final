/**********************************************************************************
  PROJE 4 - Yük Dengeleme ve Dağıtık Veritabanı Yapıları
  ADIM 1: Transactional Replication (İşlemsel Çoğaltma)

  Amaç: Yazma işlemleri PUBLISHER (yayıncı) üzerinde yapılırken, okuma yükü
        SUBSCRIBER (abone) kopyaya dağıtılır -> okuma/yazma yük dengeleme.

  Bu örnekte tek SQL Server örneği üzerinde:
     Distributor : aynı sunucu (yerel dağıtıcı)
     Publisher   : KargoTakipDB
     Subscriber  : KargoTakipDB_Replica  (okuma kopyası)

  ÖN KOŞUL: SQL Server Agent çalışıyor olmalı (replication agent'ları için).
**********************************************************************************/

/*==================================================================
  1.1) DAĞITICI (Distributor) yapılandırması - yerel
==================================================================*/
USE master;
GO
-- Zaten dağıtıcı varsa bu bloğu atlayın.
IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'distribution')
BEGIN
    EXEC sp_adddistributor @distributor = @@SERVERNAME, @password = N'Distrib!2026';

    EXEC sp_adddistributiondb
         @database = N'distribution',
         @security_mode = 1;   -- Windows kimlik doğrulama

    -- Yayıncıyı dağıtıcıya tanıt
    EXEC sp_adddistpublisher
         @publisher = @@SERVERNAME,
         @distribution_db = N'distribution',
         @security_mode = 1,
         @working_directory = N'C:\SQLBackup\ReplData';
END
GO
EXEC master.dbo.xp_create_subdir N'C:\SQLBackup\ReplData';
GO

/*==================================================================
  1.2) Yayın için veritabanını etkinleştir
==================================================================*/
USE master;
GO
EXEC sp_replicationdboption
     @dbname = N'KargoTakipDB',
     @optname = N'publish',
     @value = N'true';
GO

/*==================================================================
  1.3) YAYIN (Publication) oluştur
==================================================================*/
USE KargoTakipDB;
GO
IF NOT EXISTS (SELECT 1 FROM syspublications WHERE name = N'KargoTakip_Pub')
BEGIN
    EXEC sp_addpublication
         @publication = N'KargoTakip_Pub',
         @description = N'KargoTakipDB işlemsel yayın (okuma kopyası için)',
         @sync_method = N'concurrent',
         @repl_freq = N'continuous',
         @status = N'active',
         @allow_push = N'true',
         @allow_pull = N'true',
         @independent_agent = N'true';

    -- Snapshot agent'ını ekle (ilk eşitleme için başlangıç görüntüsü)
    EXEC sp_addpublication_snapshot
         @publication = N'KargoTakip_Pub',
         @frequency_type = 1;   -- talep üzerine
END
GO

/*==================================================================
  1.4) Yayınlanacak makaleler (articles) - hangi tablolar çoğaltılacak?
==================================================================*/
USE KargoTakipDB;
GO
EXEC sp_addarticle @publication=N'KargoTakip_Pub', @article=N'Gonderiler',
     @source_object=N'Gonderiler', @type=N'logbased', @force_invalidate_snapshot=1;
EXEC sp_addarticle @publication=N'KargoTakip_Pub', @article=N'GonderiHareketleri',
     @source_object=N'GonderiHareketleri', @type=N'logbased', @force_invalidate_snapshot=1;
EXEC sp_addarticle @publication=N'KargoTakip_Pub', @article=N'Musteriler',
     @source_object=N'Musteriler', @type=N'logbased', @force_invalidate_snapshot=1;
EXEC sp_addarticle @publication=N'KargoTakip_Pub', @article=N'Subeler',
     @source_object=N'Subeler', @type=N'logbased', @force_invalidate_snapshot=1;
GO

/*==================================================================
  1.5) Snapshot agent'ını çalıştır (başlangıç görüntüsünü üret)
==================================================================*/
USE KargoTakipDB;
GO
EXEC sp_startpublication_snapshot @publication = N'KargoTakip_Pub';
GO
-- Snapshot'ın bitmesini SSMS > Replication Monitor'dan bekleyin.

/*==================================================================
  1.6) ABONELİK (Subscription) - okuma kopyası KargoTakipDB_Replica
       Push subscription: dağıtıcı veriyi aboneye iter.
==================================================================*/
USE KargoTakipDB;
GO
EXEC sp_addsubscription
     @publication = N'KargoTakip_Pub',
     @subscriber = @@SERVERNAME,
     @destination_db = N'KargoTakipDB_Replica',
     @subscription_type = N'Push',
     @sync_type = N'automatic';     -- snapshot'tan otomatik başlat

EXEC sp_addpushsubscription_agent
     @publication = N'KargoTakip_Pub',
     @subscriber = @@SERVERNAME,
     @subscriber_db = N'KargoTakipDB_Replica',
     @subscriber_security_mode = 1;
GO

/*==================================================================
  1.7) DOĞRULAMA: Publisher'da değişiklik yap, Subscriber'a yansısın
==================================================================*/
USE KargoTakipDB;
GO
INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
VALUES ('REP01', N'Replikasyon Test Şube', N'Ankara', N'Şube', GETDATE());
GO
-- Birkaç saniye sonra abone kopyada görünmeli:
-- SELECT * FROM KargoTakipDB_Replica.dbo.Subeler WHERE SubeKodu = 'REP01';

PRINT '>> Transactional replication kuruldu. Replication Monitor''dan izleyin.';
GO

/*==================================================================
  TEMİZLİK (gerekirse):
    EXEC sp_dropsubscription @publication=N'KargoTakip_Pub', @article=N'all',
         @subscriber=@@SERVERNAME, @destination_db=N'KargoTakipDB_Replica';
    EXEC sp_droppublication @publication=N'KargoTakip_Pub';
    EXEC sp_replicationdboption @dbname=N'KargoTakipDB', @optname=N'publish', @value=N'false';
==================================================================*/
