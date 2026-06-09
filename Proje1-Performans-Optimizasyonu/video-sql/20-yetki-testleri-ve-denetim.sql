-- Adim 4.3: Yetkilerin GERCEKTEN calistigini kanitlayalim.
-- EXECUTE AS USER ile o kullanicinin kimligine burunup deniyoruz; REVERT ile geri
-- donuyoruz. Beklenen hatalari TRY/CATCH ile yakalayip okunabilir mesaja ceviriyoruz
-- (boylece kirmizi hata yerine "Beklenen ... reddi" yaziyor).

USE KargoTakipDB;
GO

-- 1) rapor_user OKUYABILMELI -> basarili olmali
EXECUTE AS USER = 'rapor_user';
    SELECT TOP 5 GonderiID, Durum FROM dbo.Gonderiler;
REVERT;
GO

-- 2) rapor_user YAZAMAMALI -> yetki hatasi beklenir
EXECUTE AS USER = 'rapor_user';
    BEGIN TRY
        INSERT INTO dbo.Odemeler (GonderiID, Tutar, OdemeTipi, OdemeTarihi)
        VALUES (1, 10, N'Nakit', SYSDATETIME());
    END TRY
    BEGIN CATCH
        SELECT 'Beklenen yetki hatasi: ' + ERROR_MESSAGE() AS Sonuc;
    END CATCH
REVERT;
GO

-- 3) giris_user SILEMEMELI -> DENY DELETE devrede, reddedilmeli
EXECUTE AS USER = 'giris_user';
    BEGIN TRY
        DELETE TOP (1) FROM dbo.Gonderiler;
    END TRY
    BEGIN CATCH
        SELECT 'Beklenen DELETE reddi: ' + ERROR_MESSAGE() AS Sonuc;
    END CATCH
REVERT;
GO

-- 4) Denetim: "kim/hangi rol neye yetkili?" raporu
SELECT
    dp.name           AS Principal,
    dp.type_desc      AS Tip,
    p.permission_name AS Yetki,
    p.state_desc      AS Durum,
    OBJECT_NAME(p.major_id) AS Nesne
FROM sys.database_permissions p
JOIN sys.database_principals dp ON dp.principal_id = p.grantee_principal_id
WHERE dp.name IN ('rol_RaporOkuyucu', 'rol_VeriGiris', 'rol_DBYonetici')
ORDER BY dp.name, Yetki;
GO

PRINT '>> Yetki testleri tamamlandi ve denetim raporu alindi.';
GO
