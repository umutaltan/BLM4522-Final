-- Adim 1.5: Extended Events - SQL Profiler'in modern, hafif karsiligi.
-- 500 ms'den uzun suren sorgulari yakalayan bir izleme oturumu kuruyoruz.
-- Boylece "hangi sorgu yavas?" sorusunu canli olarak gorebilecegiz.

USE KargoTakipDB;
GO

-- Ayni isimde eski bir oturum varsa once temizleyelim (tekrar calistirilabilir olsun)
IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = 'YavasSorguIzleme')
    DROP EVENT SESSION YavasSorguIzleme ON SERVER;
GO

CREATE EVENT SESSION YavasSorguIzleme ON SERVER
ADD EVENT sqlserver.sql_statement_completed
(
    ACTION (sqlserver.sql_text, sqlserver.database_name, sqlserver.client_app_name)
    WHERE  sqlserver.database_name = N'KargoTakipDB'
       AND duration > 500000      -- mikro saniye cinsinden; 500000 = 500 ms
)
ADD TARGET package0.ring_buffer
WITH (MAX_MEMORY = 4096 KB, STARTUP_STATE = OFF);
GO

-- Oturumu baslat
ALTER EVENT SESSION YavasSorguIzleme ON SERVER STATE = START;
GO

PRINT '>> Extended Events oturumu "YavasSorguIzleme" baslatildi.';
GO

-- Simdi SSMS'te: Object Explorer > Management > Extended Events > Sessions >
-- YavasSorguIzleme uzerine sag tik > "Watch Live Data" diyoruz.
-- Ardindan 06 numarali dosyayi calistirip yakalanan sorguyu canli gorecegiz.
