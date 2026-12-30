# MSIG HyperOS BloatWare

Skrypty usuwające zbędne aplikacje (bloatware) z telefonów i tabletów **Xiaomi / Redmi / POCO** z **MIUI / HyperOS** (EEA / Global). Działają przez ADB i nie wymagają roota. Aplikacje systemowe można też przywrócić.

[English below](#english)

> **Uwaga:** używasz na własną odpowiedzialność. Przed uruchomieniem przeczytaj [listę usuwanych aplikacji](Usuwanie%20Bloatware%20MIUI%26HyperOS%20TXT.txt) i zrób kopię danych.

## Pliki

| Plik | System |
|---|---|
| `Remove_HyperOS_BloatWare_v1.244_Linux_AutoADB.sh` | Linux |
| `Remove_HyperOS_BloatWare_v1.244_Windows.bat` | Windows 10 / 11 |
| `Usuwanie Bloatware MIUI&HyperOS TXT.txt` | lista aplikacji i instrukcja |

## Jak używać

1. Włącz na telefonie **debugowanie USB** i podłącz go kablem. Podłączone może być tylko jedno urządzenie.
2. Uruchom skrypt:
   - **Linux:** `bash Remove_HyperOS_BloatWare_v1.244_Linux_AutoADB.sh` (sam zainstaluje ADB, jeśli go brakuje)
   - **Windows:** kliknij dwukrotnie plik `.bat` (zaproponuje pobranie ADB od Google albo zapyta o folder `platform-tools`)
3. Potwierdź autoryzację na telefonie.
4. Wybierz tryb: `1` usuwanie albo `2` przywracanie.
5. Odpowiadaj `yes` / `no` (działa też `y`, `tak`, `t`, `n`, `nie`).

## Sekcje

| | Zawartość | Pakiety |
|---|---|---|
| 1/8 | Główna lista: Google, Meta, Microsoft, operatorzy, MediaTek, Xiaomi | 111 |
| 2/8 | Google Contacts i Google Messages (tylko tablety bez SIM) | 2 |
| 3/8 | Konto Xiaomi | 1 |
| 4/8 | Xiaomi Music | 1 |
| 5/8 | Xiaomi Video | 1 |
| 6/8 | Menedżer plików (niezalecane) | 1 |
| 7/8 | Aparat (niezalecane) | 1 |
| 8/8 | Ultra Advance: pozostałe aplikacje systemowe (niezalecane) | 27 |

## Warto wiedzieć

- Skrypt używa `pm uninstall -k --user 0`: aplikacja znika dla użytkownika, ale jej dane zostają na telefonie.
- Główna lista usuwa też m.in. Chrome, Zdjęcia Google, YouTube, Android Auto, TalkBack (czytnik ekranu) i Device Health Services (może to zepsuć ustawienia baterii).
- `com.android.mms` jest usuwane tylko wtedy, gdy na telefonie jest Google Messages.
- Przed usunięciem Konta Xiaomi wyloguj się z niego na telefonie.
- Tryb przywracania działa dla aplikacji wbudowanych w system. Pozostałe zainstaluj ze sklepu.

Pojedynczą aplikację przywrócisz poleceniem:

```
adb shell cmd package install-existing --user 0 NAZWA.PAKIETU
```

## Oznaczenia

`[OK]` wykonano · `[--]` nie ma jej na telefonie · `[==]` już jest · `[X]` błąd, powód jest podany pod spodem

## Testowane urządzenia

Wcześniejsze wersje: Redmi Note 8 Pro, Redmi Note 12 Pro+ 5G, Redmi Note 14 Pro, Xiaomi Pad 5, Xiaomi Pad 6 (wszystkie EEA).

## Podobne programy

- [Universal Android Debloater Next Generation](https://github.com/Universal-Debloater-Alliance/universal-android-debloater-next-generation)
- [Canta](https://github.com/samolego/Canta)

## Licencja

[MIT](LICENSE)

---

## English

Scripts that remove bloatware from **Xiaomi / Redmi / POCO** devices running **MIUI / HyperOS** (EEA / Global) over ADB, without root. They can also restore removed system apps.

> **Warning:** use at your own risk. Read the [app list](Usuwanie%20Bloatware%20MIUI%26HyperOS%20TXT.txt) and back up your data first.

1. Enable **USB debugging** and connect exactly one device.
2. Run the script:
   - **Linux:** `bash Remove_HyperOS_BloatWare_v1.244_Linux_AutoADB.sh` (installs ADB if missing)
   - **Windows:** double-click the `.bat` file (offers to download ADB from Google, or asks for your `platform-tools` folder)
3. Authorize the computer on the device.
4. Choose `1` to remove or `2` to restore, then answer `yes` / `no` for each section.

Apps are removed for user 0 only and their data is kept (`-k`). The main list also removes Chrome, Google Photos, YouTube, Android Auto, TalkBack (screen reader) and Device Health Services (this may break battery settings). Sign out of your Xiaomi Account before removing it. Sections marked *Not Recommended* are optional.

License: [MIT](LICENSE)
