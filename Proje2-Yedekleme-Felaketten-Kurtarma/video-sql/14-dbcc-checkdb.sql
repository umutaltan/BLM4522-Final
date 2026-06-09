-- Adim 6.3: Veritabani butunluk kontrolu (corruption testi)
-- DBCC CHECKDB, sayfa/indeks tutarliligini kontrol eder. Hata donmemesi,
-- veritabaninin saglikli oldugu (ve dolayisiyla yedeginin de saglikli olacagi)
-- anlamina gelir.

USE KargoTakipDB;
GO

DBCC CHECKDB ('KargoTakipDB') WITH NO_INFOMSGS, ALL_ERRORMSGS;
GO

-- "CHECKDB found 0 allocation errors and 0 consistency errors" gormeliyiz.
PRINT '>> Butunluk kontrolu tamamlandi.';
GO
