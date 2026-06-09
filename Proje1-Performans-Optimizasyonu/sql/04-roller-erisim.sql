/**********************************************************************************
  PROJE 1 - ADIM 4: Veri Yöneticisi Rolleri ve Erişim Yönetimi
  Farklı görevler için ayrı roller; en az yetki (least privilege) ilkesi.
  (Performans yönetiminde "kim ne yapabilir" de bir optimizasyon konusudur:
   gereksiz geniş yetkiler hem güvenlik hem kaynak riski oluşturur.)
**********************************************************************************/
USE KargoTakipDB;
GO

/*------------------------------------------------------------------
  4.1) Veritabanı rolleri oluştur
------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('rol_RaporOkuyucu') IS NULL CREATE ROLE rol_RaporOkuyucu;
IF DATABASE_PRINCIPAL_ID('rol_VeriGiris')    IS NULL CREATE ROLE rol_VeriGiris;
IF DATABASE_PRINCIPAL_ID('rol_DBYonetici')   IS NULL CREATE ROLE rol_DBYonetici;
GO

/*------------------------------------------------------------------
  4.2) Rollere yetki ata (en az yetki ilkesi)
------------------------------------------------------------------*/
-- Rapor okuyucu: sadece okuma
GRANT SELECT ON SCHEMA::dbo TO rol_RaporOkuyucu;

-- Veri giriş: gönderi/hareket ekleme-güncelleme, ama silme YOK
GRANT SELECT, INSERT, UPDATE ON dbo.Gonderiler         TO rol_VeriGiris;
GRANT SELECT, INSERT, UPDATE ON dbo.GonderiHareketleri TO rol_VeriGiris;
GRANT SELECT, INSERT          ON dbo.Odemeler          TO rol_VeriGiris;
DENY  DELETE ON SCHEMA::dbo TO rol_VeriGiris;

-- DB yönetici: indeks bakımı + tüm DML (ama sunucu yetkisi değil)
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_DBYonetici;
GRANT ALTER ON SCHEMA::dbo TO rol_DBYonetici;  -- indeks oluşturma/rebuild
GO

/*------------------------------------------------------------------
  4.3) Örnek kullanıcılar (login + user) ve role üyeliği
       (Test için SQL Server Authentication kullanıcıları)
------------------------------------------------------------------*/
USE master;
GO
IF SUSER_ID('rapor_user') IS NULL
    CREATE LOGIN rapor_user WITH PASSWORD = 'Rapor!2026', CHECK_POLICY = ON;
IF SUSER_ID('giris_user') IS NULL
    CREATE LOGIN giris_user WITH PASSWORD = 'Giris!2026', CHECK_POLICY = ON;
GO
USE KargoTakipDB;
GO
IF DATABASE_PRINCIPAL_ID('rapor_user') IS NULL CREATE USER rapor_user FOR LOGIN rapor_user;
IF DATABASE_PRINCIPAL_ID('giris_user') IS NULL CREATE USER giris_user FOR LOGIN giris_user;
GO
ALTER ROLE rol_RaporOkuyucu ADD MEMBER rapor_user;
ALTER ROLE rol_VeriGiris    ADD MEMBER giris_user;
GO

/*------------------------------------------------------------------
  4.4) Yetkilerin doğrulanması (EXECUTE AS ile test)
------------------------------------------------------------------*/
-- rapor_user okuyabilmeli:
EXECUTE AS USER = 'rapor_user';
    SELECT TOP 5 GonderiID, Durum FROM dbo.Gonderiler;  -- BAŞARILI olmalı
REVERT;
GO

-- rapor_user yazamamalı (hata beklenir):
EXECUTE AS USER = 'rapor_user';
    BEGIN TRY
        INSERT INTO dbo.Odemeler (GonderiID, Tutar, OdemeTipi, OdemeTarihi)
        VALUES (1, 10, N'Nakit', SYSDATETIME());
    END TRY
    BEGIN CATCH
        SELECT 'Beklenen yetki hatası: ' + ERROR_MESSAGE() AS Sonuc;
    END CATCH
REVERT;
GO

-- giris_user silememeli (DENY DELETE):
EXECUTE AS USER = 'giris_user';
    BEGIN TRY
        DELETE TOP (1) FROM dbo.Gonderiler;
    END TRY
    BEGIN CATCH
        SELECT 'Beklenen DELETE reddi: ' + ERROR_MESSAGE() AS Sonuc;
    END CATCH
REVERT;
GO

/*------------------------------------------------------------------
  4.5) Hangi kullanıcının hangi yetkisi var? (denetim sorgusu)
------------------------------------------------------------------*/
SELECT
    dp.name        AS Principal,
    dp.type_desc   AS Tip,
    p.permission_name AS Yetki,
    p.state_desc   AS Durum,
    OBJECT_NAME(p.major_id) AS Nesne
FROM sys.database_permissions p
JOIN sys.database_principals dp ON dp.principal_id = p.grantee_principal_id
WHERE dp.name IN ('rol_RaporOkuyucu','rol_VeriGiris','rol_DBYonetici')
ORDER BY dp.name, Yetki;
GO

PRINT '>> Roller ve erişim yönetimi kuruldu ve test edildi.';
GO
