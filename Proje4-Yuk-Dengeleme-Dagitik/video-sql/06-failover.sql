/**********************************************************************
  Dosya 06 - FAILOVER (birincil cokerse ikincil devralir)
  Senaryo: BIRINCIL erisilemez oldu. Salt-okunur ikincili RECOVERY
  ile aciyoruz -> kopya artik YAZILABILIR yeni birincil olur.
  Bu, Always On / log shipping'deki manuel failover'in karsiligidir.
**********************************************************************/
USE master;
GO

-- Kopyayi standby'dan cikar, tam acik (yazilabilir) hale getir
RESTORE DATABASE KargoTakipDB_Replica WITH RECOVERY;
GO

-- Artik standby degil, ONLINE/yazilabilir (is_in_standby = 0):
SELECT name, state_desc, is_in_standby
FROM sys.databases
WHERE name = 'KargoTakipDB_Replica';
GO

-- Kanit: yeni birincile YAZABILIYORUZ (failover basarili)
USE KargoTakipDB_Replica;
GO
INSERT INTO dbo.Subeler (SubeKodu, SubeAdi, Sehir, Tip, AcilisTarihi)
VALUES ('FOVR1', N'Failover Sonrasi Şube', N'Ankara', N'Şube', '2026-06-08');
GO

SELECT 'YENI BIRINCIL' AS Rol, SubeID, SubeKodu, SubeAdi
FROM dbo.Subeler
WHERE SubeKodu IN ('REP01', 'FOVR1')
ORDER BY SubeKodu;
GO
