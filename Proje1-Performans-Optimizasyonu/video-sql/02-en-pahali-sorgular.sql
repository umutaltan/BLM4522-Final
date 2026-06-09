-- Adim 1.2: "Hangi sorgu sistemi en cok yoruyor?"
-- Tahmin yurutmek yerine SQL Server'in kendi tuttugu istatistiklere bakiyoruz.
-- sys.dm_exec_query_stats her sorgunun toplam CPU, okuma ve sure bilgisini tutar.

USE KargoTakipDB;
GO

-- Onbellek bos olabilir (sunucu yeni acildiysa liste bos doner). O yuzden once
-- birkac ornek sorgu calistirip plan onbellegine "is" dusuruyoruz. Bu sorgular
-- bilerek tum tabloyu tarar; boylece DMV listesinde mutlaka gorunurler.
SELECT COUNT(*) FROM dbo.GonderiHareketleri WHERE Aciklama LIKE '%otomatik%';
SELECT COUNT(*) FROM dbo.Gonderiler        WHERE Durum = N'Teslim';
SELECT MAX(HareketZamani) FROM dbo.GonderiHareketleri;
GO

SELECT TOP 15
    qs.execution_count                                  AS CalismaSayisi,
    qs.total_worker_time / 1000                         AS ToplamCPU_ms,
    (qs.total_worker_time / qs.execution_count) / 1000  AS OrtCPU_ms,
    qs.total_logical_reads                              AS ToplamMantiksalOkuma,
    qs.total_elapsed_time / 1000                        AS ToplamSure_ms,
    SUBSTRING(st.text, (qs.statement_start_offset / 2) + 1,
        ((CASE qs.statement_end_offset
              WHEN -1 THEN DATALENGTH(st.text)
              ELSE qs.statement_end_offset
          END - qs.statement_start_offset) / 2) + 1)    AS SorguMetni
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) st
ORDER BY qs.total_worker_time DESC;   -- en cok CPU yiyen en ustte

-- Buradaki liste "hangi sorguyu optimize etmeliyim?" sorusunun veriye dayali cevabi.
