-- Adim 3.1: Kolon uzerinde fonksiyon kullanmak (non-SARGable sorun)
-- Bir kolonu fonksiyonla sararsak (YEAR(...) gibi), SQL Server o kolondaki
-- indeksi kullanamaz; her satiri tek tek hesaplamak zorunda kalir.
-- Cozum: ayni sonucu tarih araligi (>= ve <) ile yazmak.

USE KargoTakipDB;
GO
SET STATISTICS IO, TIME ON;
GO

-- KOTU: YEAR(OlusturmaTarihi) kolonu sariyor -> indeks devre disi, tum tablo taranir
SELECT COUNT(*) FROM dbo.Gonderiler
WHERE YEAR(OlusturmaTarihi) = 2025;
GO

-- IYI: ayni anlam, ama kolona dokunmuyoruz -> indeks/seek mumkun
SELECT COUNT(*) FROM dbo.Gonderiler
WHERE OlusturmaTarihi >= '2025-01-01' AND OlusturmaTarihi < '2026-01-01';
GO

SET STATISTICS IO, TIME OFF;
GO
-- >> Iki sorgunun reads / sure degerlerini karsilastirin.
