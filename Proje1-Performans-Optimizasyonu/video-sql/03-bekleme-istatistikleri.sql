-- Adim 1.3: Darbogaz ne tarafta? CPU mu, disk mi, kilit mi?
-- Wait stats = SQL Server'in "neyi beklerken zaman harcadigini" gosterir.
-- Ornegin PAGEIOLATCH_* yuksekse cok fazla disk okumasi var demektir ki
-- bu da "indeks lazim" sinyalidir.

USE KargoTakipDB;
GO

SELECT TOP 15
    wait_type,
    waiting_tasks_count                          AS BeklemeSayisi,
    wait_time_ms / 1000.0                         AS ToplamBekleme_sn,
    (wait_time_ms - signal_wait_time_ms) / 1000.0 AS KaynakBekleme_sn,
    signal_wait_time_ms / 1000.0                  AS CPU_Bekleme_sn
FROM sys.dm_os_wait_stats
WHERE wait_type NOT IN (   -- arka plan/sistem beklemeleri gurultu yapar, eliyoruz
    'CLR_SEMAPHORE', 'LAZYWRITER_SLEEP', 'RESOURCE_QUEUE', 'SLEEP_TASK',
    'SLEEP_SYSTEMTASK', 'SQLTRACE_BUFFER_FLUSH', 'WAITFOR', 'BROKER_TASK_STOP',
    'XE_TIMER_EVENT', 'XE_DISPATCHER_WAIT', 'DIRTY_PAGE_POLL',
    'HADR_FILESTREAM_IOMGR_IOCOMPLETION')
ORDER BY wait_time_ms DESC;
