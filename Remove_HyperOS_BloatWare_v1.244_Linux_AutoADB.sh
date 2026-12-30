#!/bin/bash

# Nie używamy -e bo uninstall może zwrócić błąd dla nieistniejących pakietów
set -uo pipefail

# ============ KOLORY ANSI ============
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
CYAN=$'\033[0;36m'
BLUE=$'\033[0;34m'
MAGENTA=$'\033[0;35m'
BOLD=$'\033[1m'
DIM=$'\033[2m'
NC=$'\033[0m'

# ============ FUNKCJE POMOCNICZE ============

print_header() {
    echo ""
    echo -e "${CYAN}${BOLD}============================================================================${NC}"
    echo -e "${CYAN}${BOLD}  $1${NC}"
    echo -e "${CYAN}${BOLD}============================================================================${NC}"
    echo ""
}

print_separator() {
    echo -e "${DIM}  ----------------------------------------------------------------------------${NC}"
}

print_info() {
    echo -e "${CYAN}[i]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}${BOLD}[!]${NC}${YELLOW} $1${NC}"
}

print_error() {
    echo -e "${RED}${BOLD}[X]${NC}${RED} $1${NC}"
}

# Zwraca 0, gdy pakiet jest na telefonie (lista wczytana przez load_packages)
is_installed() {
    [[ -n "${INSTALLED[$1]:-}" ]]
}

# Wczytuje liste pakietow zainstalowanych dla uzytkownika 0
load_packages() {
    local line
    INSTALLED=()
    while IFS= read -r line; do
        line="${line%$'\r'}"
        [[ "$line" == package:* ]] && INSTALLED["${line#package:}"]=1
    done < <(adb -s "$SERIAL" shell pm list packages --user 0 </dev/null 2>/dev/null)
    [ "${#INSTALLED[@]}" -gt 0 ]
}

# Usuwa aplikacje: [OK] usunieta, [--] nie ma jej na telefonie, [X] blad z powodem
remove_app() {
    local app_name="$1" package="$2" result
    if ! is_installed "$package"; then
        echo -e "  ${DIM}[--] ${app_name} (${package})${NC}"
        COUNT_ABSENT=$((COUNT_ABSENT + 1))
        return
    fi
    # Xiaomi Messaging to duplikat Google Messages - nie zostawiaj telefonu bez SMS
    if [ "$package" = "com.android.mms" ] && ! is_installed "com.google.android.apps.messaging"; then
        print_warning "Pominieto / Skipped: ${app_name} - brak Google Messages / Google Messages not installed"
        return
    fi
    result=$(adb -s "$SERIAL" shell pm uninstall -k --user 0 "$package" </dev/null 2>&1)
    if [[ "$result" == *Success* ]]; then
        echo -e "  ${GREEN}[OK]${NC} ${app_name} ${DIM}(${package})${NC}"
        unset "INSTALLED[$package]"
        COUNT_OK=$((COUNT_OK + 1))
    else
        echo -e "  ${RED}[X]${NC} ${app_name} ${DIM}(${package})${NC}"
        echo "      ${result//$'\n'/ }"
        COUNT_FAIL=$((COUNT_FAIL + 1))
    fi
}

# Przywraca aplikacje systemowa: [OK] przywrocona, [==] juz jest, [--] niedostepna
restore_app() {
    local app_name="$1" package="$2" result
    if is_installed "$package"; then
        echo -e "  ${DIM}[==] ${app_name} (${package})${NC}"
        return
    fi
    result=$(adb -s "$SERIAL" shell cmd package install-existing --user 0 "$package" </dev/null 2>&1)
    if [[ "$result" == *"installed for user"* ]]; then
        echo -e "  ${GREEN}[OK]${NC} ${app_name} ${DIM}(${package})${NC}"
        INSTALLED["$package"]=1
        COUNT_OK=$((COUNT_OK + 1))
    elif [[ "$result" == *"doesn't exist"* || "$result" == *NameNotFound* ]]; then
        echo -e "  ${DIM}[--] ${app_name} (${package})${NC}"
        COUNT_ABSENT=$((COUNT_ABSENT + 1))
    else
        echo -e "  ${RED}[X]${NC} ${app_name} ${DIM}(${package})${NC}"
        echo "      ${result//$'\n'/ }"
        COUNT_FAIL=$((COUNT_FAIL + 1))
    fi
}

# Wykonuje wybrana akcje: remove_app albo restore_app
app() {
    "$ACTION" "$1" "$2"
}

# Pyta o tak/nie: yes/y/tak/t oraz no/n/nie (wielkosc liter bez znaczenia)
# Zwraca 0 dla tak, 1 dla nie
ask_yes_no() {
    local prompt="$1" answer
    while true; do
        if ! read -rp "$(echo -e "${YELLOW}${prompt}${NC} [yes/no]: ")" answer; then
            echo ""
            print_error "Brak danych wejsciowych. / No input."
            exit 1
        fi
        case "${answer,,}" in
            yes|y|tak|t) return 0 ;;
            no|n|nie)    return 1 ;;
            *) echo -e "${RED}  Prosze wpisac 'yes' lub 'no'${NC}" ;;
        esac
    done
}

# Ustawia SERIAL, gdy podlaczony jest dokladnie jeden autoryzowany telefon
find_device() {
    local devices
    mapfile -t devices < <(adb devices | awk '$2 == "device" {print $1}')
    if [ "${#devices[@]}" -eq 1 ]; then
        SERIAL="${devices[0]}"
        return 0
    fi
    if [ "${#devices[@]}" -gt 1 ]; then
        print_warning "Podlaczono wiecej niz jedno urzadzenie! / More than one device connected!"
        echo -e "${YELLOW}EN${NC}  Leave only one device connected."
        echo -e "${YELLOW}PL${NC}  Zostaw podlaczone tylko jedno urzadzenie."
    else
        print_warning "Nie wykryto urzadzenia! / No device detected!"
        echo -e "${YELLOW}EN${NC}  Check: USB debugging, USB cable, authorization on the device."
        echo -e "${YELLOW}PL${NC}  Sprawdz: debugowanie USB, kabel USB, autoryzacje na urzadzeniu."
    fi
    return 1
}

declare -A INSTALLED=()
SERIAL=""
ACTION=remove_app
COUNT_OK=0
COUNT_ABSENT=0
COUNT_FAIL=0

# ============ POWITANIE ============

clear
echo ""
echo -e "${MAGENTA}${BOLD}"
echo "  ╔══════════════════════════════════════════════════════════════════════════╗"
echo "  ║         MSIG - Remove BloatWare / Usuwanie Bloatware                     ║"
echo "  ║         Xiaomi / Redmi / POCO    MIUI / HyperOS    EEA / GLOBAL          ║"
echo "  ║         2026.12.30 / v1.244  PhoneMode + TabletMode                      ║"
echo "  ╚══════════════════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

echo -e "${BOLD}EN${NC}  Welcome to the MSIG program for removing bloatware apps!"
echo -e "${BOLD}PL${NC}  Witamy w programie MSIG usuwajacym aplikacje typu bloatware!"
echo ""
read -rp "$(echo -e "${DIM}Press any key to continue...${NC}")" -n1 -s
echo ""

print_header "Ostrzezenie / Warning"
echo -e "${YELLOW}EN${NC}  Warning! Please read the information about what the program removes!"
echo    "    Each person does so at their own risk."
echo    "    The author is not responsible for damage to the device or loss of data."
echo ""
echo -e "${YELLOW}PL${NC}  Uwaga! Prosze sie zapoznac z informacja co usuwa program!"
echo    "    Kazda osoba robi to na wlasna odpowiedzialnosc."
echo    "    Autor nie ponosi odpowiedzialnosci za uszkodzenie urzadzenia lub utraty danych."
echo ""
read -rp "$(echo -e "${DIM}Press any key to continue...${NC}")" -n1 -s
echo ""

# ============ AUTOMATYCZNA INSTALACJA ADB ============

print_header "Sprawdzanie instalacji ADB / Checking ADB"

install_adb() {
    if command -v dnf &> /dev/null; then
        print_info "Wykryto / Detected: Fedora/RHEL/CentOS (dnf)"
        sudo dnf install -y android-tools
    elif command -v apt &> /dev/null; then
        print_info "Wykryto / Detected: Ubuntu/Debian/Mint (apt)"
        sudo apt update && sudo apt install -y adb
    elif command -v pacman &> /dev/null; then
        print_info "Wykryto / Detected: Arch/Manjaro (pacman)"
        sudo pacman -S --noconfirm android-tools
    elif command -v zypper &> /dev/null; then
        print_info "Wykryto / Detected: openSUSE (zypper)"
        sudo zypper install -y android-tools
    elif command -v emerge &> /dev/null; then
        print_info "Wykryto / Detected: Gentoo (emerge)"
        sudo emerge dev-util/android-tools
    else
        print_error "Nieznany menedzer pakietow! / Unknown package manager!"
        echo ""
        echo -e "${YELLOW}EN${NC}  Please install ADB manually:"
        echo -e "${YELLOW}PL${NC}  Prosze zainstalowac ADB recznie:"
        echo "    Fedora:   sudo dnf install android-tools"
        echo "    Ubuntu:   sudo apt install adb"
        echo "    Arch:     sudo pacman -S android-tools"
        echo "    openSUSE: sudo zypper install android-tools"
        echo ""
        read -rp "$(echo -e "${DIM}Press any key to exit...${NC}")" -n1 -s
        exit 1
    fi
}

if command -v adb &> /dev/null; then
    ADB_VERSION=$(adb version | head -n 1)
    echo -e "${GREEN}[OK]${NC} ADB jest juz zainstalowane / ADB is already installed."
    echo -e "    ${DIM}${ADB_VERSION}${NC}"
else
    print_warning "ADB nie jest zainstalowane. Instalowanie... / ADB not found. Installing..."
    install_adb
    if command -v adb &> /dev/null; then
        ADB_VERSION=$(adb version | head -n 1)
        echo -e "${GREEN}[OK]${NC} ADB zainstalowane pomyslnie! / ADB installed successfully!"
        echo -e "    ${DIM}${ADB_VERSION}${NC}"
    else
        print_error "Instalacja ADB nie powiodla sie! / ADB installation failed!"
        read -rp "$(echo -e "${DIM}Press any key to exit...${NC}")" -n1 -s
        exit 1
    fi
fi

echo ""
print_separator

# ============ INSTRUKCJE DLA UŻYTKOWNIKA ============

echo ""
echo -e "${BOLD}1.${NC} ${BOLD}EN${NC}  Launch USB debugging mode on your device."
echo    "   ${BOLD}PL${NC}  Uruchom tryb debugowania USB na swoim urzadzeniu."
echo -e "${BOLD}2.${NC} ${BOLD}EN${NC}  Connect your device to your computer."
echo    "   ${BOLD}PL${NC}  Podlacz urzadzenie do komputera."
echo -e "${BOLD}3.${NC} ${BOLD}EN${NC}  Confirm authorization on your device."
echo    "   ${BOLD}PL${NC}  Potwierdz autoryzacje na swoim urzadzeniu."
echo ""
read -rp "$(echo -e "${DIM}Press any key to continue...${NC}")" -n1 -s
echo ""

# Uruchom serwer ADB i sprawdź urządzenia
echo ""
print_info "Uruchamianie serwera ADB... / Starting ADB server..."
adb start-server 2>/dev/null
echo ""
print_info "Podlaczone urzadzenia / Connected devices:"
echo ""
adb devices
echo ""

# Wymagane dokladnie jedno urzadzenie
until find_device; do
    echo ""
    if ! ask_yes_no "Sprobowac ponownie? / Try again?"; then
        print_error "Anulowano. / Cancelled."
        exit 1
    fi
done

if ! load_packages; then
    print_error "Nie udalo sie odczytac listy aplikacji! / Could not read the app list!"
    exit 1
fi
echo -e "${GREEN}[OK]${NC} ${SERIAL}: ${#INSTALLED[@]} aplikacji / apps"

# ============ WYBOR TRYBU ============

print_header "Wybierz tryb / Choose mode"
echo -e "  ${BOLD}1.${NC}  Usuwanie bloatware / Remove bloatware"
echo -e "  ${BOLD}2.${NC}  Przywracanie aplikacji / Restore apps"
echo ""
while true; do
    if ! read -rp "  [1/2]: " MODE; then exit 1; fi
    case "$MODE" in
        1) ACTION=remove_app;  VERB="Usuwanie / Remove";      break ;;
        2) ACTION=restore_app; VERB="Przywracanie / Restore"; break ;;
    esac
done
echo ""
echo -e "  ${GREEN}[OK]${NC} wykonano / done    ${DIM}[--] brak na telefonie / not on device    [==] juz jest / already there${NC}    ${RED}[X]${NC} blad / error"

# ============ [1/8] GLOWNA PULA ============

print_header "${VERB}  [1/8]"
echo -e "${BOLD}EN${NC}  Do you want to start with the main app list?"
echo -e "${BOLD}PL${NC}  Czy chcesz rozpoczac od glownej listy aplikacji?"
echo ""

if ask_yes_no "Rozpoczac? / Start?"; then

    echo ""
    echo -e "${BOLD}[1a/8]${NC}  Android"
    print_separator
    app "Android Easter Egg"                           "com.android.egg"
    app "SIM Toolkit"                                  "com.android.stk"
    app "Tracking The System"                          "com.android.traceur"
    app "CatchLog"                                     "com.bsp.catchlog"

    echo ""
    echo -e "${BOLD}[1b/8]${NC}  Amazon Ad"
    print_separator
    app "Mobile Device Information Provider"           "com.amazon.appmanager"

    echo ""
    echo -e "${BOLD}[1c/8]${NC}  AppStore"
    print_separator
    app "My Apps"                                      "com.altice.android.myapps"
    app "My Games"                                     "com.sfr.android.sfrjeux"

    echo ""
    echo -e "${BOLD}[1d/8]${NC}  Facebook / Meta Ad"
    print_separator
    app "Meta App Manager"                             "com.facebook.appmanager"
    app "Meta Services"                                "com.facebook.services"
    app "Meta App Installer"                           "com.facebook.system"

    echo ""
    echo -e "${BOLD}[1e/8]${NC}  Google"
    print_separator
    app "Google Chrome"                                "com.android.chrome"
    app "Google Assistant (okgoogle)"                  "com.android.hotwordenrollment.okgoogle"
    app "Google Assistant (xgoogle)"                   "com.android.hotwordenrollment.xgoogle"
    app "Google Cross-Device Services"                 "com.google.ambient.streaming"
    app "Google Privacy in Advertising"                "com.google.android.adservices.api"
    app "Google Switch Access"                         "com.google.android.accessibility.switchaccess"
    app "Google Gemini"                                "com.google.android.apps.bard"
    app "Google Drive"                                 "com.google.android.apps.docs"
    app "Google Assistant (apps)"                      "com.google.android.apps.googleassistant"
    app "Google Health Connect Data"                   "com.google.android.apps.healthdata"
    app "Google News"                                  "com.google.android.apps.magazines"
    app "Google Photos"                                "com.google.android.apps.photos"
    app "Google Podcasts"                              "com.google.android.apps.podcasts"
    app "Google Restore"                               "com.google.android.apps.restore"
    app "Google Personal Safety"                       "com.google.android.apps.safetyhub"
    app "Google Search Engine Selector"                "com.google.android.apps.setupwizard.searchselector"
    app "Google One"                                   "com.google.android.apps.subscriptions.red"
    app "Google Meet"                                  "com.google.android.apps.tachyon"
    app "Google Device Health Services"                "com.google.android.apps.turbo"
    app "Google Digital Wellbeing"                     "com.google.android.apps.wellbeing"
    app "Google YouTube Music"                         "com.google.android.apps.youtube.music"
    app "Google Android System Intelligence"           "com.google.android.as"
    app "Google Private Compute Services"              "com.google.android.as.oss"
    app "Google Market Feedback Agent"                 "com.google.android.feedback"
    app "Google Location History"                      "com.google.android.gms.location.history"
    app "Google Family Link"                           "com.google.android.gms.supervision"
    app "Google Search"                                "com.google.android.googlequicksearchbox"
    app "Google Health Connect"                        "com.google.android.healthconnect.controller"
    app "Google TalkBack"                              "com.google.android.marvin.talkback"
    app "Google One Time Init"                         "com.google.android.onetimeinitializer"
    app "Google Personalization"                       "com.google.android.ondevicepersonalization.services"
    app "Google Personal Safety Plug-in"               "com.google.android.overlay.gmsconfig.personalsafety"
    app "Google Partner Setup"                         "com.google.android.partnersetup"
    app "Google Android Auto"                          "com.google.android.projection.gearhead"
    app "Google TV"                                    "com.google.android.videos"
    app "Google YouTube"                               "com.google.android.youtube"
    app "Google Play Services for AR"                  "com.google.ar.core"
    app "Google Lens"                                  "com.google.ar.lens"
    app "Google Main Components Ad"                    "com.google.mainline.adservices"

    echo ""
    echo -e "${BOLD}[1f/8]${NC}  MediaTek"
    print_separator
    app "MediaTek EngineerMode"                        "com.mediatek.engineermode"
    app "MediaTek Settings Res Overlay"                "com.mediatek.MtkSettingsResOverlay"
    app "MediaTek Settings Provider Res Overlay"       "com.mediatek.SettingsProviderResOverlay"
    app "MediaTek System UI Res Overlay"               "com.mediatek.systemuiresoverlay"

    echo ""
    echo -e "${BOLD}[1g/8]${NC}  Microsoft Ad"
    print_separator
    app "Microsoft Connect Windows"                    "com.microsoft.appmanager"
    app "Microsoft Device Integration Service"         "com.microsoft.deviceintegrationservice"
    app "Microsoft SDK"                                "com.microsoftsdk.crossdeviceservicebroker"

    echo ""
    echo -e "${BOLD}[1h/8]${NC}  NetStore / Operatorzy"
    print_separator
    app "T-Mobile App Selector"                        "com.aura.oobe.deutsche"
    app "Vodafone AppBox"                              "com.aura.oobe.vodafone"
    app "Bouygues Telecom AppCloud"                    "com.dti.bouyguestelecom"
    app "Telefonica Mobile Service"                    "com.dti.telefonica"
    app "App Cloud (Hutchison)"                        "com.ironsource.appcloud.oobe.hutchison"
    app "Orange Manual Selector"                       "com.orange.aura.oobe"
    app "Orange App Center"                            "com.orange.update"
    app "Telekom AppStarter"                           "de.telekom.appstarter"
    app "Telekom AppEnabler"                           "de.telekom.tsc"

    echo ""
    echo -e "${BOLD}[1i/8]${NC}  Opera Ad"
    print_separator
    app "Opera Preinstall Data"                        "com.opera.preinstall"

    echo ""
    echo -e "${BOLD}[1j/8]${NC}  Xiaomi / MIUI / HyperOS"
    print_separator
    app "Xiaomi PlayAutoInstalls OEM"                  "android.autoinstalls.config.Xiaomi.model"
    app "Xiaomi Mi Browser WPS"                        "cn.wps.xiaomi.abroad.lite"
    app "Xiaomi Messaging"                             "com.android.mms"
    app "Xiaomi Input Settings Overlay"                "com.android.inputsettings.overlay.miui"
    app "Xiaomi Download UI"                           "com.android.providers.downloads.ui"
    app "Xiaomi Mi Browser"                            "com.mi.globalbrowser"
    app "Xiaomi Global Shop"                           "com.mi.global.shop"
    app "Xiaomi App Vault"                             "com.mi.globalminusscreen"
    app "Xiaomi Mi Link"                               "com.milink.service"
    app "Xiaomi Mi Ditto"                              "com.miui.accessibility"
    app "Xiaomi Fashion Gallery"                       "com.miui.android.fashiongallery"
    app "Xiaomi Analytics"                             "com.miui.analytics"
    app "Xiaomi Backup"                                "com.miui.backup"
    app "Xiaomi Bug Report"                            "com.miui.bugreport"
    app "Xiaomi Compass"                               "com.miui.compass"
    app "Xiaomi Cloud Backup"                          "com.miui.cloudbackup"
    app "Xiaomi Cloud Service"                         "com.miui.cloudservice"
    app "Xiaomi Daemon"                                "com.miui.daemon"
    app "Xiaomi Bokeh"                                 "com.miui.extraphoto"
    app "Xiaomi MiCloudSync"                           "com.miui.micloudsync"
    app "Xiaomi Service and Opinions"                  "com.miui.miservice"
    app "Xiaomi Mi Share"                              "com.miui.mishare.connectivity"
    app "Xiaomi System Quality Monitoring"             "com.miui.misightservice"
    app "Xiaomi MSA"                                   "com.miui.msa.global"
    app "Xiaomi Notes"                                 "com.miui.notes"
    app "Xiaomi Phone Carriers Overlay Vodafone"       "com.miui.phone.carriers.overlay.vodafone"
    app "Xiaomi Settings RRO Hide StatusBar"           "com.miui.settings.rro.device.hide.statusbar.overlay"
    app "Xiaomi Settings RRO Device Type"              "com.miui.settings.rro.device.type.overlay"
    app "Xiaomi Weather"                               "com.miui.weather2"
    app "Xiaomi Phone Book"                            "com.miui.yellowpage"
    app "SoterService (China only)"                    "com.tencent.soter.soterserver"
    app "Xiaomi AI Subtitles (China only)"             "com.xiaomi.aiasst.vision"
    app "Xiaomi Bullet Screen (China only)"            "com.xiaomi.barrage"
    app "Xiaomi Calendar"                              "com.xiaomi.calendar"
    app "Xiaomi CameraTools"                           "com.xiaomi.cameratools"
    app "Xiaomi Game Center"                           "com.xiaomi.glgm"
    app "Xiaomi ShareMe (File Sharing)"                "com.xiaomi.midrop"
    app "Xiaomi GetApps"                               "com.xiaomi.mipicks"
    app "Xiaomi Mirror"                                "com.xiaomi.mirror"
    app "Xiaomi Rueban MTB"                            "com.xiaomi.mtb"
    app "Xiaomi Payment"                               "com.xiaomi.payment"
    app "Xiaomi Scanner"                               "com.xiaomi.scanner"
    app "Xiaomi SIM Activate (China only)"             "com.xiaomi.simactivate.service"
    app "IFAAService (China only)"                     "org.ifaa.aidl.manager"
    app "Xiaomi MiPayService (China only)"             "org.mipay.android.manager"

else
    print_warning "Pominieto glowna liste. / Main list skipped."
fi

# ============ OPCJE DODATKOWE ============

print_header "Opcje Dodatkowe / Optional Settings"
if [ "$ACTION" = restore_app ]; then
    print_info "Tryb przywracania: 'yes' PRZYWRACA aplikacje. / Restore mode: 'yes' RESTORES the apps."
    echo ""
fi

# 2/8 Tablet / No SIM
echo -e "${BOLD}[2/8]${RED}${DIM} Not Recommended${NC}  Tablet / No SIM"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Does your device NOT have a SIM card? (Tablet?)"
    echo -e "${BOLD}PL${NC}  Czy twoje urzadzenie NIE posiada karty SIM? (Tablet?)"
    QUESTION="Usunac Google Contacts i Google Messages?"
else
    QUESTION="Przywrocic / Restore: Google Contacts, Google Messages?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Google Contacts"                              "com.google.android.contacts"
    app "Google Messages"                              "com.google.android.apps.messaging"
else
    print_warning "Pominieto / Skipped: Google Contacts, Google Messages"
fi
echo ""

# 3/8 Xiaomi Account
echo -e "${BOLD}[3/8]${NC}  Xiaomi Account"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove Xiaomi Account?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac Konto Xiaomi?"
    echo -e "${YELLOW}EN${NC}  Sign out of your Xiaomi Account on the phone first!"
    echo -e "${YELLOW}PL${NC}  Najpierw wyloguj sie z Konta Xiaomi na telefonie!"
    QUESTION="Usunac Xiaomi Account?"
else
    QUESTION="Przywrocic / Restore: Xiaomi Account?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Xiaomi Account"                               "com.xiaomi.account"
else
    print_warning "Pominieto / Skipped: Xiaomi Account"
fi
echo ""

# 4/8 Xiaomi Music
echo -e "${BOLD}[4/8]${NC}  Xiaomi Music"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove Xiaomi MUSIC player?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac odtwarzacz MUZYKI Xiaomi?"
    QUESTION="Usunac Xiaomi Mi Music?"
else
    QUESTION="Przywrocic / Restore: Xiaomi Mi Music?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Xiaomi Mi Music"                              "com.miui.player"
else
    print_warning "Pominieto / Skipped: Xiaomi Mi Music"
fi
echo ""

# 5/8 Xiaomi Video
echo -e "${BOLD}[5/8]${NC}  Xiaomi Video"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove Xiaomi VIDEO player?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac odtwarzacz VIDEO Xiaomi?"
    QUESTION="Usunac Xiaomi Mi Video?"
else
    QUESTION="Przywrocic / Restore: Xiaomi Mi Video?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Xiaomi Mi Video"                              "com.miui.videoplayer"
else
    print_warning "Pominieto / Skipped: Xiaomi Mi Video"
fi
echo ""

# 6/8 File Manager
echo -e "${BOLD}[6/8]${RED}${DIM} Not Recommended${NC}  File Manager"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove Xiaomi FILE MANAGER?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac MANAGER PLIKOW Xiaomi?"
    QUESTION="Usunac Xiaomi File Manager?"
else
    QUESTION="Przywrocic / Restore: Xiaomi File Manager?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Xiaomi File Manager"                          "com.mi.android.globalFileexplorer"
else
    print_warning "Pominieto / Skipped: Xiaomi File Manager"
fi
echo ""

# 7/8 Camera
echo -e "${BOLD}[7/8]${RED}${DIM} Not Recommended${NC}  Camera"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove Xiaomi CAMERA?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac APARAT Xiaomi?"
    QUESTION="Usunac Xiaomi Camera?"
else
    QUESTION="Przywrocic / Restore: Xiaomi Camera?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Xiaomi Camera"                                "com.android.camera"
else
    print_warning "Pominieto / Skipped: Xiaomi Camera"
fi
echo ""

# 8/8 Ultra Advance - Remove System Apps
echo -e "${BOLD}[8/8]${RED}${DIM} Not Recommended${NC}  Ultra Advance - Remove System Apps"
print_separator
if [ "$ACTION" = remove_app ]; then
    echo -e "${BOLD}EN${NC}  Do you want to remove the remaining unnecessary system apps?"
    echo -e "${BOLD}PL${NC}  Czy chcesz usunac pozostale niepotrzebne aplikacje systemowe?"
    QUESTION="Usunac pozostale niepotrzebne aplikacje?"
else
    QUESTION="Przywrocic / Restore: Ultra Advance - Remove System Apps?"
fi
echo ""
if ask_yes_no "$QUESTION"; then
    app "Asystent dotyku"                              "com.miui.touchassistant"
    app "managedprovisioning.overlay"                  "com.android.managedprovisioning.overlay"
    app "microdroid.empty_payload"                     "com.android.microdroid.empty_payload"
    app "providers.partnerbookmarks"                   "com.android.providers.partnerbookmarks"
    app "accessibility.accessibilitymenu"              "com.android.systemui.accessibility.accessibilitymenu"
    app "overlay.miui"                                 "com.android.systemui.overlay.miui"
    app "federatedcompute"                             "com.google.android.federatedcompute"
    app "gbaservice"                                   "com.mediatek.gbaservice"
    app "voiceunlock"                                  "com.mediatek.voiceunlock"
    app "system.overlay"                               "com.miui.system.overlay"
    app "modemdebug"                                   "com.modemdebug"
    app "touchservice"                                 "com.xiaomi.touchservice"
    app "DebugLoggerUI"                                "com.debug.loggerui"
    app "Fingerprint test"                             "com.goodix.gftest"
    app "Konfiguracja punktu dostepowego OTA"          "com.wdstechnology.android.kryten"
    app "LocationEM2"                                  "com.mediatek.lbs.em2.ui"
    app "MDMConfig"                                    "com.mediatek.mdmconfig"
    app "MDMLSample"                                   "com.mediatek.mdmlsample"
    app "Mi Connect"                                   "com.xiaomi.mi_connect_service"
    app "MiTrustService"                               "com.xiaomi.trustservice"
    app "Noto Serif / Source Sans Pro"                 "com.android.theme.font.notoserifsource"
    app "Polecenie glosowe"                            "com.mediatek.voicecommand"
    app "Schowek i czeste zwroty"                      "com.miui.phrase"
    app "Sensor Test Tool"                             "com.fingerprints.sensortesttool"
    app "textaction"                                   "com.miuix.editor"
    app "Xiaomi Service Framework Keeper"              "com.xiaomi.xmsfkeeper"
    app "YGPS"                                         "com.mediatek.ygps"
else
    print_warning "Pominieto / Skipped: Ultra Advance - Remove System Apps"
fi
echo ""

# ============ ZAKOŃCZENIE ============

print_header "Zakonczone / Complete"
echo -e "  ${GREEN}[OK]${NC} ${COUNT_OK}    ${DIM}[--] ${COUNT_ABSENT}${NC}    ${RED}[X]${NC} ${COUNT_FAIL}"
echo ""
if [ "$COUNT_FAIL" -gt 0 ]; then
    print_warning "Czesc operacji sie nie powiodla - powody sa powyzej. / Some operations failed - see the reasons above."
else
    echo -e "${GREEN}${BOLD}EN  Finished without errors.${NC}"
    echo -e "${GREEN}${BOLD}PL  Zakonczono bez bledow.${NC}"
fi
echo ""

echo -e "${BOLD}EN${NC}  You should now restart your device!"
echo -e "${BOLD}PL${NC}  Nalezy teraz zrestartowac urzadzenie!"
echo ""

if ask_yes_no "Zrestartowac urzadzenie? / Restart device?"; then
    echo ""
    if adb -s "$SERIAL" reboot; then
        echo -e "${GREEN}[OK]${NC} Urzadzenie sie restartuje! / Device is restarting!"
    else
        print_error "Restart nie powiodl sie. / Restart failed."
    fi
else
    print_warning "Prosze zrestartowac urzadzenie recznie! / Please restart device manually!"
fi

echo ""
read -rp "$(echo -e "${DIM}Press any key to exit...${NC}")" -n1 -s
echo ""
exit 0
