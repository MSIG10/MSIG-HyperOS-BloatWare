@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Remove BloatWare - MSIG Software

:: ============ KOLORY ANSI (Windows 10 build 10586+ / Windows Terminal) ============
for /F %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
set "RED=%ESC%[91m"
set "GREEN=%ESC%[92m"
set "YELLOW=%ESC%[93m"
set "CYAN=%ESC%[96m"
set "BLUE=%ESC%[94m"
set "MAGENTA=%ESC%[95m"
set "WHITE=%ESC%[97m"
set "GRAY=%ESC%[90m"
set "BOLD=%ESC%[1m"
set "RESET=%ESC%[0m"

:: ============ POWITANIE ============

cls
echo.
echo %MAGENTA%%BOLD%  +==========================================================================+%RESET%
echo %MAGENTA%%BOLD%  ^|         MSIG - Remove BloatWare / Usuwanie Bloatware                     ^|%RESET%
echo %MAGENTA%%BOLD%  ^|         Xiaomi / Redmi / POCO    MIUI / HyperOS    EEA / GLOBAL          ^|%RESET%
echo %MAGENTA%%BOLD%  ^|         2026.12.30 / v1.244  PhoneMode + TabletMode                      ^|%RESET%
echo %MAGENTA%%BOLD%  +==========================================================================+%RESET%
echo.
echo  %BOLD%EN%RESET%  Welcome to the MSIG program for removing bloatware apps!
echo  %BOLD%PL%RESET%  Witamy w programie MSIG usuwajacym aplikacje typu bloatware!
echo.
pause

:: ============ OSTRZEZENIE ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  Ostrzezenie / Warning%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
echo  %YELLOW%EN%RESET%  Warning! Please read the information about what the program removes!
echo             Each person does so at their own risk.
echo             The author is not responsible for damage to the device or loss of data.
echo.
echo  %YELLOW%PL%RESET%  Uwaga! Prosze sie zapoznac z informacja co usuwa program!
echo             Kazda osoba robi to na wlasna odpowiedzialnosc.
echo             Autor nie ponosi odpowiedzialnosci za uszkodzenie urzadzenia lub utraty danych.
echo.
pause

:: ============ SPRAWDZANIE / KONFIGURACJA ADB ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  Sprawdzanie instalacji ADB / Checking ADB%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
:: Folder platform-tools obok skryptu
if exist "%~dp0platform-tools\adb.exe" set "PATH=%~dp0platform-tools;%PATH%"

adb version >nul 2>&1
if not errorlevel 1 goto :adb_ready

echo  %YELLOW%[!] ADB nie znaleziono. / ADB not found.%RESET%
echo.
echo  %BOLD%EN%RESET%  Download ADB (platform-tools) from Google now?
echo  %BOLD%PL%RESET%  Pobrac teraz ADB (platform-tools) ze strony Google?
echo.
call :ask "Pobrac ADB? / Download ADB?"
if errorlevel 1 goto :ask_path

curl.exe -fL -o "%TEMP%\msig-platform-tools.zip" "https://dl.google.com/android/repository/platform-tools-latest-windows.zip"
if errorlevel 1 goto :download_failed
tar.exe -xf "%TEMP%\msig-platform-tools.zip" -C "%~dp0."
if errorlevel 1 goto :download_failed
del "%TEMP%\msig-platform-tools.zip" >nul 2>&1
if not exist "%~dp0platform-tools\adb.exe" goto :download_failed
set "PATH=%~dp0platform-tools;%PATH%"
goto :adb_ready

:download_failed
echo  %RED%[X]%RESET% Pobieranie nie powiodlo sie. / Download failed.
echo      https://developer.android.com/tools/releases/platform-tools
echo.

:ask_path
echo.
echo  %BOLD%EN%RESET%  Enter the path to the folder containing adb.exe (platform-tools).
echo  %BOLD%PL%RESET%  Podaj sciezke do folderu z plikiem adb.exe (platform-tools).
set "ADB_PATH="
set /p "ADB_PATH=  Enter path to adb.exe folder: "
if not defined ADB_PATH goto :ask_path
set "ADB_PATH=%ADB_PATH:"=%"
if not defined ADB_PATH goto :ask_path
if exist "%ADB_PATH%\adb.exe" goto :path_ok
echo  %RED%[X]%RESET% Nie znaleziono adb.exe w tym folderze. / adb.exe not found in this folder.
goto :ask_path
:path_ok
set "PATH=%ADB_PATH%;%PATH%"

:adb_ready
echo  %GREEN%[OK]%RESET% ADB znalezione! / ADB found!
echo.

:: ============ INSTRUKCJE ============

echo  %BOLD%----------------------------------------------------------------------------%RESET%
echo.
echo  %BOLD%1.%RESET%  %BOLD%EN%RESET%  Launch USB debugging mode on your device.
echo      %BOLD%PL%RESET%  Uruchom tryb debugowania USB na swoim urzadzeniu.
echo  %BOLD%2.%RESET%  %BOLD%EN%RESET%  Connect your device to your computer.
echo      %BOLD%PL%RESET%  Podlacz urzadzenie do komputera.
echo  %BOLD%3.%RESET%  %BOLD%EN%RESET%  Confirm authorization on your device.
echo      %BOLD%PL%RESET%  Potwierdz autoryzacje na swoim urzadzeniu.
echo.
pause

:: ============ URZADZENIE ============

echo.
echo  %CYAN%[i]%RESET% Uruchamianie serwera ADB... / Starting ADB server...
adb start-server >nul 2>&1

:find_device
echo.
echo  %CYAN%[i]%RESET% Podlaczone urzadzenia / Connected devices:
echo.
adb devices
echo.
set "SERIAL="
set /a DEVICES=0
for /f "tokens=1,2" %%a in ('adb devices') do if "%%b"=="device" call :add_device "%%a"
if %DEVICES% EQU 1 goto :device_ok
if %DEVICES% GTR 1 goto :many_devices
echo  %YELLOW%[!] Nie wykryto urzadzenia! / No device detected!%RESET%
echo  %YELLOW%EN%RESET%  Check: USB debugging, USB cable, authorization on the device.
echo  %YELLOW%PL%RESET%  Sprawdz: debugowanie USB, kabel USB, autoryzacje na urzadzeniu.
goto :retry_device
:many_devices
echo  %YELLOW%[!] Podlaczono wiecej niz jedno urzadzenie! / More than one device connected!%RESET%
echo  %YELLOW%EN%RESET%  Leave only one device connected.
echo  %YELLOW%PL%RESET%  Zostaw podlaczone tylko jedno urzadzenie.
:retry_device
echo.
call :ask "Sprobowac ponownie? / Try again?"
if not errorlevel 1 goto :find_device
echo  %RED%[X]%RESET% Anulowano. / Cancelled.
goto :end_error

:device_ok
set "OUT=%TEMP%\msig_adb_out.tmp"
:: Lista pakietow zainstalowanych dla uzytkownika 0 -> zmienne P_nazwa.pakietu
set /a APPS=0
adb -s %SERIAL% shell pm list packages --user 0 <nul >"%OUT%" 2>nul
for /f "usebackq tokens=1,2 delims=:" %%a in ("%OUT%") do if "%%a"=="package" call :add_package "%%b"
if %APPS% GTR 0 goto :packages_ok
echo  %RED%[X]%RESET% Nie udalo sie odczytac listy aplikacji! / Could not read the app list!
goto :end_error
:packages_ok
echo  %GREEN%[OK]%RESET% %SERIAL%: %APPS% aplikacji / apps

:: ============ WYBOR TRYBU ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  Wybierz tryb / Choose mode%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
echo  %BOLD%1.%RESET%  Usuwanie bloatware / Remove bloatware
echo  %BOLD%2.%RESET%  Przywracanie aplikacji / Restore apps
echo.
set /a COUNT_OK=0
set /a COUNT_ABSENT=0
set /a COUNT_FAIL=0
:ask_mode
set "MODE="
set /p "MODE=  [1/2]: "
if not defined MODE goto :ask_mode
set "MODE=%MODE:"=%"
if "%MODE%"=="1" goto :mode_remove
if "%MODE%"=="2" goto :mode_restore
goto :ask_mode
:mode_remove
set "ACTION=remove"
set "VERB=Usuwanie / Remove"
goto :mode_ok
:mode_restore
set "ACTION=restore"
set "VERB=Przywracanie / Restore"
:mode_ok
echo.
echo  %GREEN%[OK]%RESET% wykonano / done    %GRAY%[--] brak na telefonie / not on device    [==] juz jest / already there%RESET%    %RED%[X]%RESET% blad / error

:: ============ [1/8] GLOWNA PULA ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  %VERB%  [1/8]%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
echo  EN  Do you want to start with the main app list?
echo  PL  Czy chcesz rozpoczac od glownej listy aplikacji?
echo.
call :ask "Rozpoczac? / Start?"
if errorlevel 1 goto :skip1

echo.
echo  %YELLOW%%BOLD%[1a/8]  Android%RESET%
echo  ----------------------------------------------------------------------------
call :app "Android Easter Egg"                           "com.android.egg"
call :app "SIM Toolkit"                                  "com.android.stk"
call :app "Tracking The System"                          "com.android.traceur"
call :app "CatchLog"                                     "com.bsp.catchlog"

echo.
echo  %YELLOW%%BOLD%[1b/8]  Amazon Ad%RESET%
echo  ----------------------------------------------------------------------------
call :app "Mobile Device Information Provider"           "com.amazon.appmanager"

echo.
echo  %YELLOW%%BOLD%[1c/8]  AppStore%RESET%
echo  ----------------------------------------------------------------------------
call :app "My Apps"                                      "com.altice.android.myapps"
call :app "My Games"                                     "com.sfr.android.sfrjeux"

echo.
echo  %YELLOW%%BOLD%[1d/8]  Facebook / Meta Ad%RESET%
echo  ----------------------------------------------------------------------------
call :app "Meta App Manager"                             "com.facebook.appmanager"
call :app "Meta Services"                                "com.facebook.services"
call :app "Meta App Installer"                           "com.facebook.system"

echo.
echo  %YELLOW%%BOLD%[1e/8]  Google%RESET%
echo  ----------------------------------------------------------------------------
call :app "Google Chrome"                                "com.android.chrome"
call :app "Google Assistant (okgoogle)"                  "com.android.hotwordenrollment.okgoogle"
call :app "Google Assistant (xgoogle)"                   "com.android.hotwordenrollment.xgoogle"
call :app "Google Cross-Device Services"                 "com.google.ambient.streaming"
call :app "Google Privacy in Advertising"                "com.google.android.adservices.api"
call :app "Google Switch Access"                         "com.google.android.accessibility.switchaccess"
call :app "Google Gemini"                                "com.google.android.apps.bard"
call :app "Google Drive"                                 "com.google.android.apps.docs"
call :app "Google Assistant (apps)"                      "com.google.android.apps.googleassistant"
call :app "Google Health Connect Data"                   "com.google.android.apps.healthdata"
call :app "Google News"                                  "com.google.android.apps.magazines"
call :app "Google Photos"                                "com.google.android.apps.photos"
call :app "Google Podcasts"                              "com.google.android.apps.podcasts"
call :app "Google Restore"                               "com.google.android.apps.restore"
call :app "Google Personal Safety"                       "com.google.android.apps.safetyhub"
call :app "Google Search Engine Selector"                "com.google.android.apps.setupwizard.searchselector"
call :app "Google One"                                   "com.google.android.apps.subscriptions.red"
call :app "Google Meet"                                  "com.google.android.apps.tachyon"
call :app "Google Device Health Services"                "com.google.android.apps.turbo"
call :app "Google Digital Wellbeing"                     "com.google.android.apps.wellbeing"
call :app "Google YouTube Music"                         "com.google.android.apps.youtube.music"
call :app "Google Android System Intelligence"           "com.google.android.as"
call :app "Google Private Compute Services"              "com.google.android.as.oss"
call :app "Google Market Feedback Agent"                 "com.google.android.feedback"
call :app "Google Location History"                      "com.google.android.gms.location.history"
call :app "Google Family Link"                           "com.google.android.gms.supervision"
call :app "Google Search"                                "com.google.android.googlequicksearchbox"
call :app "Google Health Connect"                        "com.google.android.healthconnect.controller"
call :app "Google TalkBack"                              "com.google.android.marvin.talkback"
call :app "Google One Time Init"                         "com.google.android.onetimeinitializer"
call :app "Google Personalization"                       "com.google.android.ondevicepersonalization.services"
call :app "Google Personal Safety Plug-in"               "com.google.android.overlay.gmsconfig.personalsafety"
call :app "Google Partner Setup"                         "com.google.android.partnersetup"
call :app "Google Android Auto"                          "com.google.android.projection.gearhead"
call :app "Google TV"                                    "com.google.android.videos"
call :app "Google YouTube"                               "com.google.android.youtube"
call :app "Google Play Services for AR"                  "com.google.ar.core"
call :app "Google Lens"                                  "com.google.ar.lens"
call :app "Google Main Components Ad"                    "com.google.mainline.adservices"

echo.
echo  %YELLOW%%BOLD%[1f/8]  MediaTek%RESET%
echo  ----------------------------------------------------------------------------
call :app "MediaTek EngineerMode"                        "com.mediatek.engineermode"
call :app "MediaTek Settings Res Overlay"                "com.mediatek.MtkSettingsResOverlay"
call :app "MediaTek Settings Provider Res Overlay"       "com.mediatek.SettingsProviderResOverlay"
call :app "MediaTek System UI Res Overlay"               "com.mediatek.systemuiresoverlay"

echo.
echo  %YELLOW%%BOLD%[1g/8]  Microsoft Ad%RESET%
echo  ----------------------------------------------------------------------------
call :app "Microsoft Connect Windows"                    "com.microsoft.appmanager"
call :app "Microsoft Device Integration Service"         "com.microsoft.deviceintegrationservice"
call :app "Microsoft SDK"                                "com.microsoftsdk.crossdeviceservicebroker"

echo.
echo  %YELLOW%%BOLD%[1h/8]  NetStore / Operatorzy%RESET%
echo  ----------------------------------------------------------------------------
call :app "T-Mobile App Selector"                        "com.aura.oobe.deutsche"
call :app "Vodafone AppBox"                              "com.aura.oobe.vodafone"
call :app "Bouygues Telecom AppCloud"                    "com.dti.bouyguestelecom"
call :app "Telefonica Mobile Service"                    "com.dti.telefonica"
call :app "App Cloud (Hutchison)"                        "com.ironsource.appcloud.oobe.hutchison"
call :app "Orange Manual Selector"                       "com.orange.aura.oobe"
call :app "Orange App Center"                            "com.orange.update"
call :app "Telekom AppStarter"                           "de.telekom.appstarter"
call :app "Telekom AppEnabler"                           "de.telekom.tsc"

echo.
echo  %YELLOW%%BOLD%[1i/8]  Opera Ad%RESET%
echo  ----------------------------------------------------------------------------
call :app "Opera Preinstall Data"                        "com.opera.preinstall"

echo.
echo  %YELLOW%%BOLD%[1j/8]  Xiaomi / MIUI / HyperOS%RESET%
echo  ----------------------------------------------------------------------------
call :app "Xiaomi PlayAutoInstalls OEM"                  "android.autoinstalls.config.Xiaomi.model"
call :app "Xiaomi Mi Browser WPS"                        "cn.wps.xiaomi.abroad.lite"
call :app "Xiaomi Messaging"                             "com.android.mms"
call :app "Xiaomi Input Settings Overlay"                "com.android.inputsettings.overlay.miui"
call :app "Xiaomi Download UI"                           "com.android.providers.downloads.ui"
call :app "Xiaomi Mi Browser"                            "com.mi.globalbrowser"
call :app "Xiaomi Global Shop"                           "com.mi.global.shop"
call :app "Xiaomi App Vault"                             "com.mi.globalminusscreen"
call :app "Xiaomi Mi Link"                               "com.milink.service"
call :app "Xiaomi Mi Ditto"                              "com.miui.accessibility"
call :app "Xiaomi Fashion Gallery"                       "com.miui.android.fashiongallery"
call :app "Xiaomi Analytics"                             "com.miui.analytics"
call :app "Xiaomi Backup"                                "com.miui.backup"
call :app "Xiaomi Bug Report"                            "com.miui.bugreport"
call :app "Xiaomi Compass"                               "com.miui.compass"
call :app "Xiaomi Cloud Backup"                          "com.miui.cloudbackup"
call :app "Xiaomi Cloud Service"                         "com.miui.cloudservice"
call :app "Xiaomi Daemon"                                "com.miui.daemon"
call :app "Xiaomi Bokeh"                                 "com.miui.extraphoto"
call :app "Xiaomi MiCloudSync"                           "com.miui.micloudsync"
call :app "Xiaomi Service and Opinions"                  "com.miui.miservice"
call :app "Xiaomi Mi Share"                              "com.miui.mishare.connectivity"
call :app "Xiaomi System Quality Monitoring"             "com.miui.misightservice"
call :app "Xiaomi MSA"                                   "com.miui.msa.global"
call :app "Xiaomi Notes"                                 "com.miui.notes"
call :app "Xiaomi Phone Carriers Overlay Vodafone"       "com.miui.phone.carriers.overlay.vodafone"
call :app "Xiaomi Settings RRO Hide StatusBar"           "com.miui.settings.rro.device.hide.statusbar.overlay"
call :app "Xiaomi Settings RRO Device Type"              "com.miui.settings.rro.device.type.overlay"
call :app "Xiaomi Weather"                               "com.miui.weather2"
call :app "Xiaomi Phone Book"                            "com.miui.yellowpage"
call :app "SoterService (China only)"                    "com.tencent.soter.soterserver"
call :app "Xiaomi AI Subtitles (China only)"             "com.xiaomi.aiasst.vision"
call :app "Xiaomi Bullet Screen (China only)"            "com.xiaomi.barrage"
call :app "Xiaomi Calendar"                              "com.xiaomi.calendar"
call :app "Xiaomi CameraTools"                           "com.xiaomi.cameratools"
call :app "Xiaomi Game Center"                           "com.xiaomi.glgm"
call :app "Xiaomi ShareMe (File Sharing)"                "com.xiaomi.midrop"
call :app "Xiaomi GetApps"                               "com.xiaomi.mipicks"
call :app "Xiaomi Mirror"                                "com.xiaomi.mirror"
call :app "Xiaomi Rueban MTB"                            "com.xiaomi.mtb"
call :app "Xiaomi Payment"                               "com.xiaomi.payment"
call :app "Xiaomi Scanner"                               "com.xiaomi.scanner"
call :app "Xiaomi SIM Activate (China only)"             "com.xiaomi.simactivate.service"
call :app "IFAAService (China only)"                     "org.ifaa.aidl.manager"
call :app "Xiaomi MiPayService (China only)"             "org.mipay.android.manager"
goto :done1
:skip1
echo  %YELLOW%[!] Pominieto glowna liste. / Main list skipped.%RESET%
:done1

:: ============ OPCJE DODATKOWE ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  Opcje Dodatkowe / Optional Settings%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
if "%ACTION%"=="restore" echo  %CYAN%[i]%RESET% Tryb przywracania: 'yes' PRZYWRACA aplikacje. / Restore mode: 'yes' RESTORES the apps.

:: 2/8 Tablet / No SIM
echo.
echo  %BOLD%[2/8]%RESET%  %RED%Not Recommended%RESET%  Tablet / No SIM
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Google Contacts, Google Messages?"
if "%ACTION%"=="restore" goto :ask2
echo  EN  Does your device NOT have a SIM card? (Tablet?)
echo  PL  Czy twoje urzadzenie NIE posiada karty SIM? (Tablet?)
set "QUESTION=Usunac Google Contacts i Google Messages?"
:ask2
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip2
call :app "Google Contacts"                              "com.google.android.contacts"
call :app "Google Messages"                              "com.google.android.apps.messaging"
goto :done2
:skip2
echo  %YELLOW%[!] Pominieto / Skipped: Google Contacts, Google Messages%RESET%
:done2

:: 3/8 Xiaomi Account
echo.
echo  %BOLD%[3/8]%RESET%  Xiaomi Account
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Xiaomi Account?"
if "%ACTION%"=="restore" goto :ask3
echo  EN  Do you want to remove Xiaomi Account?
echo  PL  Czy chcesz usunac Konto Xiaomi?
echo  %YELLOW%EN%RESET%  Sign out of your Xiaomi Account on the phone first!
echo  %YELLOW%PL%RESET%  Najpierw wyloguj sie z Konta Xiaomi na telefonie!
set "QUESTION=Usunac Xiaomi Account?"
:ask3
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip3
call :app "Xiaomi Account"                               "com.xiaomi.account"
goto :done3
:skip3
echo  %YELLOW%[!] Pominieto / Skipped: Xiaomi Account%RESET%
:done3

:: 4/8 Xiaomi Music
echo.
echo  %BOLD%[4/8]%RESET%  Xiaomi Music
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Xiaomi Mi Music?"
if "%ACTION%"=="restore" goto :ask4
echo  EN  Do you want to remove Xiaomi MUSIC player?
echo  PL  Czy chcesz usunac odtwarzacz MUZYKI Xiaomi?
set "QUESTION=Usunac Xiaomi Mi Music?"
:ask4
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip4
call :app "Xiaomi Mi Music"                              "com.miui.player"
goto :done4
:skip4
echo  %YELLOW%[!] Pominieto / Skipped: Xiaomi Mi Music%RESET%
:done4

:: 5/8 Xiaomi Video
echo.
echo  %BOLD%[5/8]%RESET%  Xiaomi Video
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Xiaomi Mi Video?"
if "%ACTION%"=="restore" goto :ask5
echo  EN  Do you want to remove Xiaomi VIDEO player?
echo  PL  Czy chcesz usunac odtwarzacz VIDEO Xiaomi?
set "QUESTION=Usunac Xiaomi Mi Video?"
:ask5
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip5
call :app "Xiaomi Mi Video"                              "com.miui.videoplayer"
goto :done5
:skip5
echo  %YELLOW%[!] Pominieto / Skipped: Xiaomi Mi Video%RESET%
:done5

:: 6/8 File Manager
echo.
echo  %BOLD%[6/8]%RESET%  %RED%Not Recommended%RESET%  File Manager
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Xiaomi File Manager?"
if "%ACTION%"=="restore" goto :ask6
echo  EN  Do you want to remove Xiaomi FILE MANAGER?
echo  PL  Czy chcesz usunac MANAGER PLIKOW Xiaomi?
set "QUESTION=Usunac Xiaomi File Manager?"
:ask6
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip6
call :app "Xiaomi File Manager"                          "com.mi.android.globalFileexplorer"
goto :done6
:skip6
echo  %YELLOW%[!] Pominieto / Skipped: Xiaomi File Manager%RESET%
:done6

:: 7/8 Camera
echo.
echo  %BOLD%[7/8]%RESET%  %RED%Not Recommended%RESET%  Camera
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Xiaomi Camera?"
if "%ACTION%"=="restore" goto :ask7
echo  EN  Do you want to remove Xiaomi CAMERA?
echo  PL  Czy chcesz usunac APARAT Xiaomi?
set "QUESTION=Usunac Xiaomi Camera?"
:ask7
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip7
call :app "Xiaomi Camera"                                "com.android.camera"
goto :done7
:skip7
echo  %YELLOW%[!] Pominieto / Skipped: Xiaomi Camera%RESET%
:done7

:: 8/8 Ultra Advance - Remove System Apps
echo.
echo  %BOLD%[8/8]%RESET%  %RED%Not Recommended%RESET%  Ultra Advance - Remove System Apps
echo  ----------------------------------------------------------------------------
set "QUESTION=Przywrocic / Restore: Ultra Advance - Remove System Apps?"
if "%ACTION%"=="restore" goto :ask8
echo  EN  Do you want to remove the remaining unnecessary system apps?
echo  PL  Czy chcesz usunac pozostale niepotrzebne aplikacje systemowe?
set "QUESTION=Usunac pozostale niepotrzebne aplikacje?"
:ask8
echo.
call :ask "%QUESTION%"
if errorlevel 1 goto :skip8
call :app "Asystent dotyku"                              "com.miui.touchassistant"
call :app "managedprovisioning.overlay"                  "com.android.managedprovisioning.overlay"
call :app "microdroid.empty_payload"                     "com.android.microdroid.empty_payload"
call :app "providers.partnerbookmarks"                   "com.android.providers.partnerbookmarks"
call :app "accessibility.accessibilitymenu"              "com.android.systemui.accessibility.accessibilitymenu"
call :app "overlay.miui"                                 "com.android.systemui.overlay.miui"
call :app "federatedcompute"                             "com.google.android.federatedcompute"
call :app "gbaservice"                                   "com.mediatek.gbaservice"
call :app "voiceunlock"                                  "com.mediatek.voiceunlock"
call :app "system.overlay"                               "com.miui.system.overlay"
call :app "modemdebug"                                   "com.modemdebug"
call :app "touchservice"                                 "com.xiaomi.touchservice"
call :app "DebugLoggerUI"                                "com.debug.loggerui"
call :app "Fingerprint test"                             "com.goodix.gftest"
call :app "Konfiguracja punktu dostepowego OTA"          "com.wdstechnology.android.kryten"
call :app "LocationEM2"                                  "com.mediatek.lbs.em2.ui"
call :app "MDMConfig"                                    "com.mediatek.mdmconfig"
call :app "MDMLSample"                                   "com.mediatek.mdmlsample"
call :app "Mi Connect"                                   "com.xiaomi.mi_connect_service"
call :app "MiTrustService"                               "com.xiaomi.trustservice"
call :app "Noto Serif / Source Sans Pro"                 "com.android.theme.font.notoserifsource"
call :app "Polecenie glosowe"                            "com.mediatek.voicecommand"
call :app "Schowek i czeste zwroty"                      "com.miui.phrase"
call :app "Sensor Test Tool"                             "com.fingerprints.sensortesttool"
call :app "textaction"                                   "com.miuix.editor"
call :app "Xiaomi Service Framework Keeper"              "com.xiaomi.xmsfkeeper"
call :app "YGPS"                                         "com.mediatek.ygps"
goto :done8
:skip8
echo  %YELLOW%[!] Pominieto / Skipped: Ultra Advance - Remove System Apps%RESET%
:done8

:: ============ ZAKONCZENIE ============

echo.
echo %CYAN%%BOLD%============================================================================%RESET%
echo %CYAN%%BOLD%  Zakonczone / Complete%RESET%
echo %CYAN%%BOLD%============================================================================%RESET%
echo.
echo  %GREEN%[OK]%RESET% %COUNT_OK%    %GRAY%[--] %COUNT_ABSENT%%RESET%    %RED%[X]%RESET% %COUNT_FAIL%
echo.
if %COUNT_FAIL% GTR 0 goto :had_errors
echo  %GREEN%%BOLD%EN  Finished without errors.%RESET%
echo  %GREEN%%BOLD%PL  Zakonczono bez bledow.%RESET%
goto :ask_reboot
:had_errors
echo  %YELLOW%[!] Czesc operacji sie nie powiodla - powody sa powyzej. / Some operations failed - see the reasons above.%RESET%
:ask_reboot
echo.
echo  EN  You should now restart your device!
echo  PL  Nalezy teraz zrestartowac urzadzenie!
echo.
call :ask "Zrestartowac urzadzenie? / Restart device?"
if errorlevel 1 goto :skip_reboot
adb -s %SERIAL% reboot
if errorlevel 1 goto :reboot_failed
echo  %GREEN%[OK]%RESET% Urzadzenie sie restartuje! / Device is restarting!
goto :end
:reboot_failed
echo  %RED%[X]%RESET% Restart nie powiodl sie. / Restart failed.
goto :end
:skip_reboot
echo  Prosze zrestartowac urzadzenie recznie! / Please restart device manually!

:end
if defined OUT del "%OUT%" >nul 2>&1
echo.
pause
exit /b 0

:end_error
if defined OUT del "%OUT%" >nul 2>&1
echo.
pause
exit /b 1

:: ============ PROCEDURY ============

:: Pyta o tak/nie: yes/y/tak/t oraz no/n/nie. errorlevel 0 = tak, 1 = nie
:ask
set "ANSWER="
set /p "ANSWER=%~1 [yes/no]: "
if not defined ANSWER goto :ask_again
set "ANSWER=%ANSWER:"=%"
if /i "%ANSWER%"=="yes" exit /b 0
if /i "%ANSWER%"=="y"   exit /b 0
if /i "%ANSWER%"=="tak" exit /b 0
if /i "%ANSWER%"=="t"   exit /b 0
if /i "%ANSWER%"=="no"  exit /b 1
if /i "%ANSWER%"=="n"   exit /b 1
if /i "%ANSWER%"=="nie" exit /b 1
:ask_again
echo  %RED%Prosze wpisac 'yes' lub 'no'%RESET%
goto :ask

:add_device
set /a DEVICES+=1
set "SERIAL=%~1"
exit /b 0

:add_package
set /a APPS+=1
set "P_%~1=1"
exit /b 0

:: Wykonuje wybrana akcje: usuwanie albo przywracanie
:app
if "%ACTION%"=="restore" goto :restore_app

:: [OK] usunieta, [--] nie ma jej na telefonie, [X] blad z powodem
if not defined P_%~2 goto :app_absent
:: Xiaomi Messaging to duplikat Google Messages - nie zostawiaj telefonu bez SMS
if not "%~2"=="com.android.mms" goto :uninstall
if defined P_com.google.android.apps.messaging goto :uninstall
echo  %YELLOW%[!] Pominieto / Skipped: %~1 - brak Google Messages / Google Messages not installed%RESET%
exit /b 0
:uninstall
adb -s %SERIAL% shell pm uninstall -k --user 0 "%~2" <nul >"%OUT%" 2>&1
findstr /c:"Success" "%OUT%" >nul 2>&1
if errorlevel 1 goto :app_failed
set "P_%~2="
goto :app_ok

:: [OK] przywrocona, [==] juz jest, [--] niedostepna
:restore_app
if defined P_%~2 goto :app_present
adb -s %SERIAL% shell cmd package install-existing --user 0 "%~2" <nul >"%OUT%" 2>&1
findstr /c:"installed for user" "%OUT%" >nul 2>&1
if not errorlevel 1 goto :restored
findstr /c:"doesn't exist" "%OUT%" >nul 2>&1
if not errorlevel 1 goto :app_absent
findstr /c:"NameNotFound" "%OUT%" >nul 2>&1
if not errorlevel 1 goto :app_absent
goto :app_failed
:restored
set "P_%~2=1"
goto :app_ok

:app_ok
set /a COUNT_OK+=1
echo   %GREEN%[OK]%RESET% %~1 %GRAY%(%~2)%RESET%
exit /b 0
:app_absent
set /a COUNT_ABSENT+=1
echo   %GRAY%[--] %~1 (%~2)%RESET%
exit /b 0
:app_present
echo   %GRAY%[==] %~1 (%~2)%RESET%
exit /b 0
:app_failed
set /a COUNT_FAIL+=1
echo   %RED%[X]%RESET% %~1 %GRAY%(%~2)%RESET%
type "%OUT%"
echo.
exit /b 0
