@echo off
REM ============================================================================
REM  Proje 2 - Adim 3: Express icin otomatik yedek (Windows Gorev Zamanlayici)
REM  Bu .cmd, SQL'deki usp_OtomatikYedek prosedurunu sqlcmd ile calistirir.
REM  Express'te Agent olmadigi icin zamanlamayi Windows uzerinden yapiyoruz.
REM
REM  Instance adi SQLEXPRESS oldugu icin sunucu: .\SQLEXPRESS
REM  -E : Windows kimlik dogrulamasi (trusted connection)
REM ============================================================================

sqlcmd -S .\SQLEXPRESS -E -d master -Q "EXEC dbo.usp_OtomatikYedek;" -b

if %ERRORLEVEL%==0 (
    echo Yedek basarili: %date% %time%
) else (
    echo HATA: yedek alinamadi. Cikis kodu %ERRORLEVEL%
)

REM ---------------------------------------------------------------------------
REM  ZAMANLAMA (videoda gosterilecek):
REM  Bu dosyayi her gun 02:00'de calistiran bir gorev olusturmak icin,
REM  yonetici (Administrator) bir komut isteminde su satiri calistirin:
REM
REM   schtasks /Create /TN "KargoTakipDB_Yedek" /TR "C:\...\otomatik-yedek-gorev.cmd" /SC DAILY /ST 02:00
REM
REM  Olusan gorevi "Task Scheduler" (Gorev Zamanlayici) penceresinde gosterip
REM  sag tik > Run ile elle de tetikleyebilirsiniz.
REM ---------------------------------------------------------------------------
