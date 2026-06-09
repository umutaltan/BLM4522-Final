/**********************************************************************************
  PROJE 1 - Veritabanı Performans Optimizasyonu ve İzleme
  ADIM 1: İzleme / Baseline (DMV + Extended Events)

  Bu script, optimizasyona BAŞLAMADAN önce sistemin mevcut durumunu ölçer.
  Önce ölç -> sonra iyileştir -> tekrar ölç (kanıtlı iyileştirme) mantığı.
**********************************************************************************/
USE KargoTakipDB;
GO
SET STATISTICS IO, TIME OFF;
GO

/*------------------------------------------------------------------
  1.1) En pahalı sorgular (toplam CPU'ya göre) - DMV
       sys.dm_exec_query_stats + plan/sql metni
------------------------------------------------------------------*/
SELECT TOP 15
    qs.execution_count                                   AS CalismaSayisi,
    qs.total_worker_time / 1000                          AS ToplamCPU_ms,
    (qs.total_worker_time / qs.execution_count) / 1000   AS OrtCPU_ms,
    qs.total_logical_reads                               AS ToplamMantiksalOkuma,
    qs.total_logical_reads / qs.execution_count          AS OrtMantiksalOkuma,
    qs.total_elapsed_time / 1000                         AS ToplamSure_ms,
    SUBSTRING(st.text, (qs.statement_start_offset/2)+1,
        ((CASE qs.statement_end_offset WHEN -1 THEN DATALENGTH(st.text)
              ELSE qs.statement_end_offset END - qs.statement_start_offset)/2)+1) AS SorguMetni
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) st
ORDER BY qs.total_worker_time DESC;
GO

/*------------------------------------------------------------------
  1.2) Bekleme istatistikleri (wait stats) - darboğaz tipi nedir?
------------------------------------------------------------------*/
SELECT TOP 15
    wait_type,
    waiting_tasks_count                       AS BeklemeSayisi,
    wait_time_ms / 1000.0                      AS ToplamBekleme_sn,
    (wait_time_ms - signal_wait_time_ms)/1000.0 AS KaynakBekleme_sn,
    signal_wait_time_ms / 1000.0               AS CPU_Bekleme_sn
FROM sys.dm_os_wait_stats
WHERE wait_type NOT IN  -- gürültü olan sistem beklemelerini ele
   ('CLR_SEMAPHORE','LAZYWRITER_SLEEP','RESOURCE_QUEUE','SLEEP_TASK',
    'SLEEP_SYSTEMTASK','SQLTRACE_BUFFER_FLUSH','WAITFOR','BROKER_TASK_STOP',
    'XE_TIMER_EVENT','XE_DISPATCHER_WAIT','DIRTY_PAGE_POLL','HADR_FILESTREAM_IOMGR_IOCOMPLETION')
ORDER BY wait_time_ms DESC;
GO

/*------------------------------------------------------------------
  1.3) Eksik indeks önerileri (SQL Server'ın kendi tavsiyeleri)
       Bu DMV'ler optimizasyon adımına yön verir.
------------------------------------------------------------------*/
SELECT TOP 15
    ROUND(migs.avg_total_user_cost * migs.avg_user_impact * (migs.user_seeks + migs.user_scans) / 100.0, 0) AS TahminiFayda,
    migs.user_seeks + migs.user_scans AS ToplamKullanim,
    mid.statement AS Tablo,
    mid.equality_columns AS EsitlikKolonlari,
    mid.inequality_columns AS AralikKolonlari,
    mid.included_columns AS IncludeKolonlari
FROM sys.dm_db_missing_index_groups mig
JOIN sys.dm_db_missing_index_group_stats migs ON migs.group_handle = mig.index_group_handle
JOIN sys.dm_db_missing_index_details mid ON mig.index_handle = mid.index_handle
WHERE mid.database_id = DB_ID()
ORDER BY TahminiFayda DESC;
GO

/*------------------------------------------------------------------
  1.4) Tablo boyutları ve satır sayıları - "büyük tablo" tespiti
------------------------------------------------------------------*/
SELECT
    t.name                                   AS Tablo,
    p.rows                                   AS SatirSayisi,
    CAST(SUM(a.total_pages) * 8 / 1024.0 AS DECIMAL(10,2)) AS ToplamMB,
    CAST(SUM(a.used_pages)  * 8 / 1024.0 AS DECIMAL(10,2)) AS KullanilanMB
FROM sys.tables t
JOIN sys.indexes i      ON t.object_id = i.object_id
JOIN sys.partitions p   ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.allocation_units a ON p.partition_id = a.container_id
WHERE i.index_id IN (0,1)   -- heap veya clustered
GROUP BY t.name, p.rows
ORDER BY ToplamMB DESC;
GO

/*------------------------------------------------------------------
  1.5) EXTENDED EVENTS oturumu (SQL Profiler'ın modern karşılığı)
       500 ms'den uzun süren sorguları yakalar.
       (SQL Profiler GUI'sini de videoda gösterebilirsiniz; ancak
        Microsoft yeni sürümlerde Extended Events öneriyor.)
------------------------------------------------------------------*/
IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = 'YavasSorguIzleme')
    DROP EVENT SESSION YavasSorguIzleme ON SERVER;
GO
CREATE EVENT SESSION YavasSorguIzleme ON SERVER
ADD EVENT sqlserver.sql_statement_completed
(
    ACTION (sqlserver.sql_text, sqlserver.database_name, sqlserver.client_app_name)
    WHERE  sqlserver.database_name = N'KargoTakipDB'
       AND duration > 500000   -- mikro saniye => 500 ms
)
ADD TARGET package0.ring_buffer
WITH (MAX_MEMORY = 4096 KB, STARTUP_STATE = OFF);
GO

-- Oturumu başlat (video sırasında açıp test sorgularını çalıştırın)
ALTER EVENT SESSION YavasSorguIzleme ON SERVER STATE = START;
GO
PRINT '>> Extended Events oturumu "YavasSorguIzleme" başlatıldı.';
GO

-- Yakalanan olayları okumak için (test sorgularını çalıştırdıktan SONRA):
/*
SELECT
    CAST(t.target_data AS XML) AS RingBuffer
FROM sys.dm_xe_session_targets t
JOIN sys.dm_xe_sessions s ON s.address = t.event_session_address
WHERE s.name = 'YavasSorguIzleme';
*/
