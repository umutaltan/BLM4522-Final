-- Adim 1.4: SQL Server'in kendi indeks tavsiyeleri.
-- Optimizer calistirdigi sorgularda "su indeks olsaydi daha hizli olurdu" diye
-- not tutar. Biz de bunlari okuyoruz. Ama kor korune uygulamayacagiz; Adim 2'de
-- mantikli olanlari secip kuracagiz.

USE KargoTakipDB;
GO

SELECT TOP 15
    ROUND(migs.avg_total_user_cost * migs.avg_user_impact
          * (migs.user_seeks + migs.user_scans) / 100.0, 0) AS TahminiFayda,
    migs.user_seeks + migs.user_scans                        AS ToplamKullanim,
    mid.statement                                            AS Tablo,
    mid.equality_columns                                     AS EsitlikKolonlari,
    mid.inequality_columns                                  AS AralikKolonlari,
    mid.included_columns                                    AS IncludeKolonlari
FROM sys.dm_db_missing_index_groups mig
JOIN sys.dm_db_missing_index_group_stats migs
     ON migs.group_handle = mig.index_group_handle
JOIN sys.dm_db_missing_index_details mid
     ON mig.index_handle = mid.index_handle
WHERE mid.database_id = DB_ID()
ORDER BY TahminiFayda DESC;

-- Not: Bu liste sunucu yeniden baslatildiginda sifirlanir. Bos gelirse once
-- birkac sorgu calistirip (orn. 08 numarali dosya) tekrar deneyebilirsiniz.
