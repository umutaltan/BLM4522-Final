/**********************************************************************************
  PROJE 2 - ADIM 3: Zamanlayıcılarla Otomatik Yedekleme (SQL Server Agent)
  Yedekleme işlerini belirli aralıklarla otomatik hale getirme.

  NOT: SQL Server Agent çalışıyor olmalı (SQL Express'te Agent yoktur;
       Developer/Standard kullanın). Çalıştığını kontrol için:
       SELECT servicename, status_desc FROM sys.dm_server_services;
**********************************************************************************/
USE msdb;
GO

/*------------------------------------------------------------------
  3.1) Varsa eski işi temizle
------------------------------------------------------------------*/
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'KargoTakipDB - Otomatik Yedek')
    EXEC sp_delete_job @job_name = N'KargoTakipDB - Otomatik Yedek';
GO

/*------------------------------------------------------------------
  3.2) İşi (job) oluştur
------------------------------------------------------------------*/
EXEC sp_add_job
     @job_name = N'KargoTakipDB - Otomatik Yedek',
     @description = N'KargoTakipDB için otomatik tam ve log yedekleme',
     @enabled = 1;
GO

/*------------------------------------------------------------------
  3.3) Adım 1: Günlük TAM yedek (tarih damgalı dosya adı)
------------------------------------------------------------------*/
EXEC sp_add_jobstep
     @job_name = N'KargoTakipDB - Otomatik Yedek',
     @step_name = N'Tam Yedek Al',
     @subsystem = N'TSQL',
     @command = N'
DECLARE @yol NVARCHAR(260) =
    N''C:\SQLBackup\KargoTakipDB\KargoTakipDB_FULL_'' +
    FORMAT(GETDATE(), ''yyyyMMdd_HHmmss'') + N''.bak'';
BACKUP DATABASE KargoTakipDB TO DISK = @yol
WITH INIT, COMPRESSION, NAME = N''Otomatik Tam Yedek'', STATS = 10;',
     @on_success_action = 3,    -- başarılıysa sonraki adıma geç
     @retry_attempts = 2,
     @retry_interval = 1;
GO

/*------------------------------------------------------------------
  3.4) Adım 2: LOG yedek
------------------------------------------------------------------*/
EXEC sp_add_jobstep
     @job_name = N'KargoTakipDB - Otomatik Yedek',
     @step_name = N'Log Yedek Al',
     @subsystem = N'TSQL',
     @command = N'
DECLARE @yol NVARCHAR(260) =
    N''C:\SQLBackup\KargoTakipDB\KargoTakipDB_LOG_'' +
    FORMAT(GETDATE(), ''yyyyMMdd_HHmmss'') + N''.trn'';
BACKUP LOG KargoTakipDB TO DISK = @yol
WITH COMPRESSION, NAME = N''Otomatik Log Yedek'', STATS = 10;',
     @on_success_action = 1;    -- başarılı -> işi bitir
GO

/*------------------------------------------------------------------
  3.5) Zamanlama (schedule) - her gün 02:00'de TAM,
       ayrıca log için ayrı bir saatlik zamanlama da eklenebilir.
------------------------------------------------------------------*/
EXEC sp_add_schedule
     @schedule_name = N'HerGun_0200',
     @freq_type = 4,            -- günlük
     @freq_interval = 1,
     @active_start_time = 020000;  -- 02:00:00
GO
EXEC sp_attach_schedule
     @job_name = N'KargoTakipDB - Otomatik Yedek',
     @schedule_name = N'HerGun_0200';
GO

-- İşi yerel sunucuya bağla (çalıştırılabilir hale getir)
EXEC sp_add_jobserver @job_name = N'KargoTakipDB - Otomatik Yedek';
GO

/*------------------------------------------------------------------
  3.6) İşi hemen elle çalıştırıp test et
------------------------------------------------------------------*/
EXEC sp_start_job @job_name = N'KargoTakipDB - Otomatik Yedek';
GO

-- Çalışma geçmişini kontrol et
SELECT TOP 10
    j.name AS IsAdi,
    h.step_name AS Adim,
    CASE h.run_status WHEN 1 THEN 'Başarılı' WHEN 0 THEN 'Başarısız'
         WHEN 3 THEN 'İptal' ELSE 'Diğer' END AS Sonuc,
    msdb.dbo.agent_datetime(h.run_date, h.run_time) AS CalismaZamani,
    h.message AS Mesaj
FROM msdb.dbo.sysjobhistory h
JOIN msdb.dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name = N'KargoTakipDB - Otomatik Yedek'
ORDER BY h.run_date DESC, h.run_time DESC;
GO
PRINT '>> Otomatik yedekleme işi (SQL Server Agent) oluşturuldu ve test edildi.';
GO
