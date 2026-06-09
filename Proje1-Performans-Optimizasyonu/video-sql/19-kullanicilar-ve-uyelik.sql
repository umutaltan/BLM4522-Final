-- Adim 4.2: Test kullanicilari olustur ve rollere ekle.
-- Once sunucu seviyesinde login, sonra veritabaninda user; ardindan rol uyeligi.
-- Hepsi IF ... IS NULL ile korumali, tekrar calistirilabilir.

-- Login'ler master'da olusturulur
USE master;
GO
IF SUSER_ID('rapor_user') IS NULL
    CREATE LOGIN rapor_user WITH PASSWORD = 'Rapor!2026', CHECK_POLICY = ON;
IF SUSER_ID('giris_user') IS NULL
    CREATE LOGIN giris_user WITH PASSWORD = 'Giris!2026', CHECK_POLICY = ON;
GO

-- User'lar ve uyelik KargoTakipDB icinde
USE KargoTakipDB;
GO
IF DATABASE_PRINCIPAL_ID('rapor_user') IS NULL CREATE USER rapor_user FOR LOGIN rapor_user;
IF DATABASE_PRINCIPAL_ID('giris_user') IS NULL CREATE USER giris_user FOR LOGIN giris_user;
GO

ALTER ROLE rol_RaporOkuyucu ADD MEMBER rapor_user;   -- rapor_user sadece okur
ALTER ROLE rol_VeriGiris    ADD MEMBER giris_user;    -- giris_user yazar ama silemez
GO

PRINT '>> Test kullanicilari olusturuldu ve rollere eklendi.';
GO
