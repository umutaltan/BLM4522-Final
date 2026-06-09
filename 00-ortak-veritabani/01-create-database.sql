/**********************************************************************************
  BLM4522 - Final Projeleri - ORTAK VERİTABANI
  Veritabanı : KargoTakipDB  (özgün tasarım - kargo/lojistik takip senaryosu)
  Platform   : Microsoft SQL Server 2019/2022
  Amaç       : Proje 1 (Performans), Proje 2 (Yedekleme/DR) ve
               Proje 4 (Yük Dengeleme/Dağıtık) projelerinin tamamı bu
               veritabanı üzerinde çalışır.

  NOT: Bu şema ve veri üretimi tamamen bana aittir; internetten hazır bir
       örnek veritabanı kopyalanmamıştır. Veriler rastgele/sentetik üretilir.

  Tahmini üretilen satır sayıları (performans testleri için yeterince "büyük"):
     Subeler            ~ 25
     Araclar            ~ 150
     Calisanlar         ~ 300
     Musteriler         ~ 50.000
     Gonderiler         ~ 300.000
     GonderiHareketleri ~ 1.500.000  (en büyük tablo - indeks testleri burada)
     Odemeler           ~ 300.000
**********************************************************************************/

SET NOCOUNT ON;
GO

/*------------------------------------------------------------------
  0) Varsa eski veritabanını düşür ve yeniden oluştur
------------------------------------------------------------------*/
USE master;
GO
IF DB_ID('KargoTakipDB') IS NOT NULL
BEGIN
    ALTER DATABASE KargoTakipDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KargoTakipDB;
END
GO

CREATE DATABASE KargoTakipDB
COLLATE Turkish_CI_AS;
GO

-- Yedekleme projesi (Proje 2) için başlangıçta FULL recovery model uygundur.
ALTER DATABASE KargoTakipDB SET RECOVERY FULL;
GO

USE KargoTakipDB;
GO

/*==================================================================
  1) ŞEMA (TABLOLAR)
==================================================================*/

-- Şubeler (kargo şubeleri / dağıtım merkezleri)
CREATE TABLE dbo.Subeler
(
    SubeID        INT          NOT NULL IDENTITY(1,1) PRIMARY KEY,
    SubeKodu      VARCHAR(10)  NOT NULL,
    SubeAdi       NVARCHAR(80) NOT NULL,
    Sehir         NVARCHAR(40) NOT NULL,
    Tip           NVARCHAR(20) NOT NULL,   -- 'Şube' / 'Aktarma Merkezi'
    AcilisTarihi  DATE         NOT NULL
);
GO

-- Araçlar (dağıtım araçları)
CREATE TABLE dbo.Araclar
(
    AracID     INT          NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Plaka      VARCHAR(12)  NOT NULL,
    Marka      NVARCHAR(30) NOT NULL,
    Kapasite   INT          NOT NULL,    -- desi cinsinden kapasite
    SubeID     INT          NOT NULL REFERENCES dbo.Subeler(SubeID)
);
GO

-- Çalışanlar
CREATE TABLE dbo.Calisanlar
(
    CalisanID    INT          NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Ad           NVARCHAR(40) NOT NULL,
    Soyad        NVARCHAR(40) NOT NULL,
    Gorev        NVARCHAR(30) NOT NULL,   -- Kurye / Şef / Operatör ...
    SubeID       INT          NOT NULL REFERENCES dbo.Subeler(SubeID),
    IseGirisTar  DATE         NOT NULL,
    Maas         DECIMAL(10,2) NOT NULL
);
GO

-- Müşteriler
CREATE TABLE dbo.Musteriler
(
    MusteriID    INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    Ad           NVARCHAR(40)  NOT NULL,
    Soyad        NVARCHAR(40)  NOT NULL,
    Sehir        NVARCHAR(40)  NOT NULL,
    Telefon      VARCHAR(20)   NULL,
    Eposta       VARCHAR(100)  NULL,
    KayitTarihi  DATETIME2(0)  NOT NULL
);
GO

-- Tarifeler (fiyatlandırma)
CREATE TABLE dbo.Tarifeler
(
    TarifeID     INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
    TarifeAdi    NVARCHAR(40)  NOT NULL,
    DesiBasiUcret DECIMAL(8,2) NOT NULL,
    BaslangicUcret DECIMAL(8,2) NOT NULL
);
GO

-- Gönderiler (ana iş tablosu)
CREATE TABLE dbo.Gonderiler
(
    GonderiID       BIGINT        NOT NULL IDENTITY(1,1) PRIMARY KEY,
    TakipNo         VARCHAR(20)   NOT NULL,
    GonderenID      INT           NOT NULL REFERENCES dbo.Musteriler(MusteriID),
    AliciID         INT           NOT NULL REFERENCES dbo.Musteriler(MusteriID),
    CikisSubeID     INT           NOT NULL REFERENCES dbo.Subeler(SubeID),
    VarisSubeID     INT           NOT NULL REFERENCES dbo.Subeler(SubeID),
    TarifeID        INT           NOT NULL REFERENCES dbo.Tarifeler(TarifeID),
    Desi            DECIMAL(6,2)  NOT NULL,
    Ucret           DECIMAL(10,2) NOT NULL,
    OlusturmaTarihi DATETIME2(0)  NOT NULL,
    Durum           NVARCHAR(20)  NOT NULL   -- Hazırlanıyor / Yolda / Dağıtımda / Teslim / İade
);
GO

-- Gönderi Hareketleri (her gönderinin geçtiği aşamalar - EN BÜYÜK TABLO)
CREATE TABLE dbo.GonderiHareketleri
(
    HareketID     BIGINT       NOT NULL IDENTITY(1,1) PRIMARY KEY,
    GonderiID     BIGINT       NOT NULL REFERENCES dbo.Gonderiler(GonderiID),
    SubeID        INT          NOT NULL REFERENCES dbo.Subeler(SubeID),
    AracID        INT          NULL     REFERENCES dbo.Araclar(AracID),
    HareketTipi   NVARCHAR(30) NOT NULL, -- Kabul / Aktarma / Yola Çıkış / Teslim ...
    HareketZamani DATETIME2(0) NOT NULL,
    Aciklama      NVARCHAR(200) NULL
);
GO

-- Ödemeler
CREATE TABLE dbo.Odemeler
(
    OdemeID      BIGINT        NOT NULL IDENTITY(1,1) PRIMARY KEY,
    GonderiID    BIGINT        NOT NULL REFERENCES dbo.Gonderiler(GonderiID),
    Tutar        DECIMAL(10,2) NOT NULL,
    OdemeTipi    NVARCHAR(20)  NOT NULL,  -- Nakit / Kredi Kartı / Kapıda
    OdemeTarihi  DATETIME2(0)  NOT NULL
);
GO

PRINT '>> Tablolar oluşturuldu.';
GO

/*==================================================================
  2) YARDIMCI: Sayı (tally) üretici
     Büyük veri üretmek için sys.all_objects çaprazlama yöntemi.
==================================================================*/

/*------------------------------------------------------------------
  2.1) Sabit referans verileri
------------------------------------------------------------------*/
INSERT INTO dbo.Tarifeler (TarifeAdi, DesiBasiUcret, BaslangicUcret) VALUES
 (N'Standart',  2.50, 25.00),
 (N'Ekspres',   4.00, 45.00),
 (N'Ekonomik',  1.75, 18.00),
 (N'Kurumsal',  2.00, 30.00);
GO

-- Şubeler (25 adet) - şehir listesinden üretiliyor
;WITH Sehirler AS (
    SELECT * FROM (VALUES
      (N'İstanbul'),(N'Ankara'),(N'İzmir'),(N'Bursa'),(N'Antalya'),
      (N'Adana'),(N'Konya'),(N'Gaziantep'),(N'Mersin'),(N'Kayseri'),
      (N'Eskişehir'),(N'Samsun'),(N'Trabzon'),(N'Diyarbakır'),(N'Erzurum'),
      (N'Sakarya'),(N'Denizli'),(N'Malatya'),(N'Şanlıurfa'),(N'Van'),
      (N'Aydın'),(N'Balıkesir'),(N'Manisa'),(N'Hatay'),(N'Tekirdağ')
    ) AS S(Sehir)
)
INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
SELECT
    'S' + RIGHT('000' + CAST(ROW_NUMBER() OVER(ORDER BY Sehir) AS VARCHAR(3)),3),
    Sehir + N' Merkez Şube',
    Sehir,
    CASE WHEN ROW_NUMBER() OVER(ORDER BY Sehir) % 5 = 0 THEN N'Aktarma Merkezi' ELSE N'Şube' END,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 3000), '2024-01-01')
FROM Sehirler;
GO

-- Araçlar (her şubeye 6 araç -> ~150)
INSERT INTO dbo.Araclar (Plaka, Marka, Kapasite, SubeID)
SELECT
    RIGHT('00'+CAST(s.SubeID AS VARCHAR(2)),2) + ' KRG ' + RIGHT('000'+CAST(n.n AS VARCHAR(3)),3),
    (SELECT TOP 1 m FROM (VALUES (N'Ford'),(N'Mercedes'),(N'Iveco'),(N'Renault')) v(m) ORDER BY NEWID()),
    (3 + ABS(CHECKSUM(NEWID())) % 8) * 500,
    s.SubeID
FROM dbo.Subeler s
CROSS JOIN (SELECT TOP (6) ROW_NUMBER() OVER(ORDER BY (SELECT 1)) n
            FROM sys.all_objects) n;
GO

-- Çalışanlar (her şubeye 12 -> ~300)
;WITH Adlar AS (
   SELECT * FROM (VALUES (N'Ahmet'),(N'Mehmet'),(N'Ayşe'),(N'Fatma'),(N'Mustafa'),
     (N'Emre'),(N'Zeynep'),(N'Hüseyin'),(N'Elif'),(N'Burak'),(N'Seda'),(N'Kerem')) a(Ad)),
Soyadlar AS (
   SELECT * FROM (VALUES (N'Yılmaz'),(N'Kaya'),(N'Demir'),(N'Çelik'),(N'Şahin'),
     (N'Yıldız'),(N'Aydın'),(N'Öztürk'),(N'Arslan'),(N'Doğan'),(N'Koç'),(N'Kurt')) s(Soyad))
INSERT INTO dbo.Calisanlar (Ad, Soyad, Gorev, SubeID, IseGirisTar, Maas)
SELECT
    a.Ad, s.Soyad,
    (SELECT TOP 1 g FROM (VALUES (N'Kurye'),(N'Operatör'),(N'Şube Şefi'),(N'Veri Giriş')) v(g) ORDER BY NEWID()),
    sub.SubeID,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 2500), '2025-01-01'),
    22000 + (ABS(CHECKSUM(NEWID())) % 30000)
FROM dbo.Subeler sub
CROSS APPLY (
    SELECT TOP (12) a.Ad, s.Soyad
    FROM Adlar a CROSS JOIN Soyadlar s
    ORDER BY NEWID()
) AS x(Ad, Soyad)
CROSS APPLY (SELECT x.Ad AS Ad) a
CROSS APPLY (SELECT x.Soyad AS Soyad) s;
GO

PRINT '>> Referans veriler (Subeler/Araclar/Calisanlar/Tarifeler) yüklendi.';
GO

/*------------------------------------------------------------------
  2.2) Müşteriler ~ 50.000
------------------------------------------------------------------*/
;WITH
 N(n) AS (SELECT 1 UNION ALL SELECT 1 FROM (VALUES(1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) v(x)),
 Sayilar AS (
    SELECT TOP (50000) ROW_NUMBER() OVER(ORDER BY (SELECT 1)) AS id
    FROM N a CROSS JOIN N b CROSS JOIN N c CROSS JOIN N d CROSS JOIN N e
 )
INSERT INTO dbo.Musteriler (Ad, Soyad, Sehir, Telefon, Eposta, KayitTarihi)
SELECT
    (SELECT TOP 1 a FROM (VALUES (N'Ali'),(N'Veli'),(N'Hasan'),(N'Deniz'),(N'Cem'),
                                 (N'Buse'),(N'Ece'),(N'Onur'),(N'Pınar'),(N'Tolga')) v(a) ORDER BY NEWID()),
    (SELECT TOP 1 s FROM (VALUES (N'Aksoy'),(N'Bulut'),(N'Can'),(N'Duran'),(N'Ergin'),
                                 (N'Fidan'),(N'Güneş'),(N'Kılıç'),(N'Polat'),(N'Toprak')) v(s) ORDER BY NEWID()),
    (SELECT TOP 1 Sehir FROM dbo.Subeler ORDER BY NEWID()),
    '05' + RIGHT('00000000' + CAST(ABS(CHECKSUM(NEWID())) % 100000000 AS VARCHAR(8)),8),
    'musteri' + CAST(id AS VARCHAR(10)) + '@ornekmail.com',
    DATEADD(MINUTE, -(ABS(CHECKSUM(NEWID())) % 1500000), SYSDATETIME())
FROM Sayilar;
GO

PRINT '>> Müşteriler yüklendi.';
GO

/*------------------------------------------------------------------
  2.3) Gönderiler ~ 300.000
------------------------------------------------------------------*/
DECLARE @MusteriMax INT = (SELECT MAX(MusteriID) FROM dbo.Musteriler);
DECLARE @SubeMax    INT = (SELECT MAX(SubeID)    FROM dbo.Subeler);
DECLARE @TarifeMax  INT = (SELECT MAX(TarifeID)  FROM dbo.Tarifeler);

;WITH
 N(n) AS (SELECT 1 UNION ALL SELECT 1 FROM (VALUES(1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) v(x)),
 Sayilar AS (
    SELECT TOP (300000) ROW_NUMBER() OVER(ORDER BY (SELECT 1)) AS id
    FROM N a CROSS JOIN N b CROSS JOIN N c CROSS JOIN N d CROSS JOIN N e CROSS JOIN N f
 )
INSERT INTO dbo.Gonderiler
   (TakipNo, GonderenID, AliciID, CikisSubeID, VarisSubeID, TarifeID, Desi, Ucret, OlusturmaTarihi, Durum)
SELECT
    'KRG' + RIGHT('000000000' + CAST(id AS VARCHAR(12)),9),
    1 + ABS(CHECKSUM(NEWID())) % @MusteriMax,
    1 + ABS(CHECKSUM(NEWID())) % @MusteriMax,
    1 + ABS(CHECKSUM(NEWID())) % @SubeMax,
    1 + ABS(CHECKSUM(NEWID())) % @SubeMax,
    1 + ABS(CHECKSUM(NEWID())) % @TarifeMax,
    CAST(1 + (ABS(CHECKSUM(NEWID())) % 5000) / 100.0 AS DECIMAL(6,2)),
    CAST(25 + (ABS(CHECKSUM(NEWID())) % 50000) / 100.0 AS DECIMAL(10,2)),
    DATEADD(MINUTE, -(ABS(CHECKSUM(NEWID())) % 1000000), SYSDATETIME()),
    (SELECT TOP 1 d FROM (VALUES (N'Teslim'),(N'Teslim'),(N'Yolda'),(N'Dağıtımda'),(N'İade')) v(d) ORDER BY NEWID())
FROM Sayilar;
GO

PRINT '>> Gönderiler yüklendi.';
GO

/*------------------------------------------------------------------
  2.4) Ödemeler (her gönderiye 1 ödeme) ~ 300.000
------------------------------------------------------------------*/
INSERT INTO dbo.Odemeler (GonderiID, Tutar, OdemeTipi, OdemeTarihi)
SELECT
    g.GonderiID,
    g.Ucret,
    (SELECT TOP 1 o FROM (VALUES (N'Nakit'),(N'Kredi Kartı'),(N'Kapıda')) v(o) ORDER BY NEWID()),
    DATEADD(MINUTE, ABS(CHECKSUM(NEWID())) % 1440, g.OlusturmaTarihi)
FROM dbo.Gonderiler g;
GO

PRINT '>> Ödemeler yüklendi.';
GO

/*------------------------------------------------------------------
  2.5) Gönderi Hareketleri ~ 1.5M (her gönderiye 3-7 hareket)
       Performans/indeks testleri esas olarak bu tabloda yapılır.
       Büyük tablo olduğu için parça parça (batch) ekleniyor.
------------------------------------------------------------------*/
DECLARE @AracMax INT = (SELECT MAX(AracID) FROM dbo.Araclar);

INSERT INTO dbo.GonderiHareketleri (GonderiID, SubeID, AracID, HareketTipi, HareketZamani, Aciklama)
SELECT
    g.GonderiID,
    CASE adim.k WHEN 1 THEN g.CikisSubeID
                WHEN 5 THEN g.VarisSubeID
                ELSE 1 + ABS(CHECKSUM(NEWID())) % (SELECT MAX(SubeID) FROM dbo.Subeler) END,
    CASE WHEN adim.k IN (2,4) THEN 1 + ABS(CHECKSUM(NEWID())) % @AracMax ELSE NULL END,
    CHOOSE(adim.k, N'Kabul Edildi', N'Yola Çıktı', N'Aktarma', N'Dağıtıma Çıktı', N'Teslim Edildi'),
    DATEADD(HOUR, adim.k * (4 + ABS(CHECKSUM(NEWID())) % 12), g.OlusturmaTarihi),
    N'Otomatik üretilmiş hareket kaydı'
FROM dbo.Gonderiler g
CROSS APPLY (
    -- her gönderiye 3..5 aşama
    SELECT TOP (3 + ABS(CHECKSUM(g.GonderiID)) % 3) v.k
    FROM (VALUES (1),(2),(3),(4),(5)) v(k)
    ORDER BY v.k
) adim;
GO

PRINT '>> Gönderi hareketleri yüklendi.';
GO

/*==================================================================
  3) DOĞRULAMA - satır sayıları
==================================================================*/
SELECT 'Subeler' AS Tablo, COUNT(*) AS SatirSayisi FROM dbo.Subeler
UNION ALL SELECT 'Araclar', COUNT(*) FROM dbo.Araclar
UNION ALL SELECT 'Calisanlar', COUNT(*) FROM dbo.Calisanlar
UNION ALL SELECT 'Tarifeler', COUNT(*) FROM dbo.Tarifeler
UNION ALL SELECT 'Musteriler', COUNT(*) FROM dbo.Musteriler
UNION ALL SELECT 'Gonderiler', COUNT(*) FROM dbo.Gonderiler
UNION ALL SELECT 'Odemeler', COUNT(*) FROM dbo.Odemeler
UNION ALL SELECT 'GonderiHareketleri', COUNT(*) FROM dbo.GonderiHareketleri;
GO

PRINT '====================================================';
PRINT ' KargoTakipDB hazır. Projeler için kullanıma uygun.';
PRINT '====================================================';
GO
