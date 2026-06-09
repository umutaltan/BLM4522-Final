/**********************************************************************
  Dosya 07 - DAGITIK VERI (SHARDING) KURULUMU
  Gonderiler bolgeye gore IKI ayri tabloya (shard) bolunur:
    B1 -> cift SubeID,  B2 -> tek SubeID.
  Her shard'a CHECK constraint konur (partition elimination icin sart).
  Dosya 08 bunlari tek bir "partitioned view" altinda birlestirir.
**********************************************************************/
USE master;
GO

IF DB_ID('KargoTakipDB_Dagitik') IS NOT NULL
BEGIN
    ALTER DATABASE KargoTakipDB_Dagitik SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KargoTakipDB_Dagitik;
END
GO

CREATE DATABASE KargoTakipDB_Dagitik COLLATE Turkish_CI_AS;
GO

USE KargoTakipDB_Dagitik;
GO

-- Shard 1 (Bolge B1)
CREATE TABLE dbo.Gonderiler_B1
(
    Bolge     CHAR(2)       NOT NULL CONSTRAINT CK_B1_Bolge CHECK (Bolge = 'B1'),
    GonderiID BIGINT        NOT NULL,
    TakipNo   VARCHAR(20)   NOT NULL,
    Sehir     NVARCHAR(40)  NOT NULL,
    Ucret     DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_B1 PRIMARY KEY (Bolge, GonderiID)
);

-- Shard 2 (Bolge B2)
CREATE TABLE dbo.Gonderiler_B2
(
    Bolge     CHAR(2)       NOT NULL CONSTRAINT CK_B2_Bolge CHECK (Bolge = 'B2'),
    GonderiID BIGINT        NOT NULL,
    TakipNo   VARCHAR(20)   NOT NULL,
    Sehir     NVARCHAR(40)  NOT NULL,
    Ucret     DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_B2 PRIMARY KEY (Bolge, GonderiID)
);
GO

-- Veriyi bolgeye gore dagit (kaynak: KargoTakipDB.dbo.Gonderiler)
INSERT INTO dbo.Gonderiler_B1 (Bolge, GonderiID, TakipNo, Sehir, Ucret)
SELECT TOP (20000) 'B1', g.GonderiID, g.TakipNo, s.Sehir, g.Ucret
FROM KargoTakipDB.dbo.Gonderiler g
JOIN KargoTakipDB.dbo.Subeler   s ON s.SubeID = g.CikisSubeID
WHERE g.CikisSubeID % 2 = 0;

INSERT INTO dbo.Gonderiler_B2 (Bolge, GonderiID, TakipNo, Sehir, Ucret)
SELECT TOP (20000) 'B2', g.GonderiID, g.TakipNo, s.Sehir, g.Ucret
FROM KargoTakipDB.dbo.Gonderiler g
JOIN KargoTakipDB.dbo.Subeler   s ON s.SubeID = g.CikisSubeID
WHERE g.CikisSubeID % 2 = 1;
GO

-- Veri iki shard'a dagildi:
SELECT 'B1 (cift sube)' AS Shard, COUNT(*) AS Satir FROM dbo.Gonderiler_B1
UNION ALL
SELECT 'B2 (tek sube)',          COUNT(*)           FROM dbo.Gonderiler_B2;
GO
