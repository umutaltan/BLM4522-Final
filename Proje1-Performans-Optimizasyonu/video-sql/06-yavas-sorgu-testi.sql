-- Adim 1.5 (devam): Extended Events oturumunun calistigini kanitlayalim.
-- "Watch Live Data" penceresi acikken bu dosyayi calistiriyoruz.
-- Bilerek yavas bir sorgu uretiyoruz; oturum 500 ms uzeri her seyi yakalar.

USE KargoTakipDB;
GO

-- Sistemi 2 saniye bilerek bekletelim -> kesinlikle 500 ms esigini gecer
WAITFOR DELAY '00:00:02';   -- Watch Live Data'da bu satir aninda gorunecek
GO

-- Gercek bir agir sorgu da yakalansin: tum hareketleri tarayan bir sayim
SELECT HareketTipi, COUNT(*) AS Adet
FROM dbo.GonderiHareketleri
GROUP BY HareketTipi
ORDER BY Adet DESC;
GO

-- >> Watch Live Data penceresinde duration, sql_text ve database_name
--    alanlarini gosterip ekran goruntusu aliyoruz.
