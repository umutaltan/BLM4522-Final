-- Adim 4.1: Veri yoneticisi rolleri ve "en az yetki" ilkesi.
-- Herkese genis yetki vermek hem guvenlik hem kaynak riskidir. Her gorev icin
-- ayri rol tanimlayip sadece ihtiyaci olan yetkiyi veriyoruz.
-- IF ... IS NULL kontrolleri sayesinde dosya tekrar calistirilabilir.

USE KargoTakipDB;
GO

-- Uc rol: rapor okuyan, veri girisi yapan, veritabanini yoneten
IF DATABASE_PRINCIPAL_ID('rol_RaporOkuyucu') IS NULL CREATE ROLE rol_RaporOkuyucu;
IF DATABASE_PRINCIPAL_ID('rol_VeriGiris')    IS NULL CREATE ROLE rol_VeriGiris;
IF DATABASE_PRINCIPAL_ID('rol_DBYonetici')   IS NULL CREATE ROLE rol_DBYonetici;
GO

-- Rapor okuyucu: sadece okuma
GRANT SELECT ON SCHEMA::dbo TO rol_RaporOkuyucu;
GO

-- Veri giris: ekleme/guncelleme yapabilir ama SILEMEZ (DENY DELETE)
GRANT SELECT, INSERT, UPDATE ON dbo.Gonderiler         TO rol_VeriGiris;
GRANT SELECT, INSERT, UPDATE ON dbo.GonderiHareketleri TO rol_VeriGiris;
GRANT SELECT, INSERT          ON dbo.Odemeler          TO rol_VeriGiris;
DENY  DELETE ON SCHEMA::dbo TO rol_VeriGiris;
GO

-- DB yonetici: tum DML + ALTER (indeks bakimi yapabilsin), ama sunucu yetkisi yok
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_DBYonetici;
GRANT ALTER ON SCHEMA::dbo TO rol_DBYonetici;
GO

PRINT '>> Roller olusturuldu ve en az yetki ilkesiyle yetkiler atandi.';
GO
