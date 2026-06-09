/**********************************************************************
  Dosya 09 - TEMIZLIK (cekimden sonra, istege bagli)
  Olusturulan demo veritabanlarini kaldirir. KargoTakipDB'ye dokunmaz.
  TEKRAR cekim yapacaksan once bunu calistir, sonra 01'den basla.
**********************************************************************/
USE master;
GO

IF DB_ID('KargoTakipDB_Replica') IS NOT NULL
BEGIN
    ALTER DATABASE KargoTakipDB_Replica SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KargoTakipDB_Replica;
END
GO

IF DB_ID('KargoTakipDB_Dagitik') IS NOT NULL
BEGIN
    ALTER DATABASE KargoTakipDB_Dagitik SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE KargoTakipDB_Dagitik;
END
GO

-- Birincile test icin eklenen subeleri de geri al (istege bagli)
DELETE FROM KargoTakipDB.dbo.Subeler WHERE SubeKodu IN ('REP01', 'FOVR1', 'XXX');
GO

PRINT '>> Temizlik tamam. KargoTakipDB korundu.';
GO
