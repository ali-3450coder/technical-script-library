---
tags: [rehber]
---

# Sistem bilgisi

Makine, disk, kullanıcı, ortam ve yardım.

## Bakma ve bulma

Bu komutlar yalnızca bilgi verir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sistem özeti | `systeminfo` | `Get-ComputerInfo` | `uname -a` |
| İşletim sistemi sürümü | `ver` | `(Get-CimInstance Win32_OperatingSystem).Caption` | `cat /etc/os-release` |
| Ne zamandır açık? | `net statistics workstation` | `(Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime` | `uptime` |
| Bellek | `systeminfo \| findstr /i "memory bellek"` | `Get-CimInstance Win32_OperatingSystem \| Select-Object TotalVisibleMemorySize, FreePhysicalMemory` | `free -h` |
| Boş disk alanı | `dir C:\` | `Get-Volume` | `df -h` |
| Ben kimim? | `whoami /all` | `whoami /all` | `id` |
| Ortam değişkenleri | `set` | `Get-ChildItem Env:` | `env` |
| Komutun dosyası nerede? | `where curl` | `Get-Command curl.exe` | `command -v curl` |
| Komutun yardımı | `dir /?` | `Get-Help Get-Process -Examples` | `man ls` |
| Önceki komutlar | `doskey /history` | `Get-History` | `history` |
| Program ara | `winget search git` | `winget search git` | `apt search git` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Program kur | `winget install Git.Git` | `winget install Git.Git` | `sudo apt install git` |
| Programları güncelle | `winget upgrade --all` | `winget upgrade --all` | `sudo apt update && sudo apt upgrade` |

Hazır betikler: [system-health](../scripts/system/system-health.md) · [large-files](../scripts/system/large-files.md) · [temp-cleanup](../scripts/system/temp-cleanup.md) · [failed-logons](../scripts/security/failed-logons.md).

## Bu konunun dersleri

- [01. Terminal nedir, nasıl açılır?](../lessons/1-basics/01-terminal-nedir.md)
- [04. Komut yapısı ve yardım alma](../lessons/1-basics/04-yardim-alma.md)
- [07. Değişkenler ve ortam](../lessons/1-basics/07-degiskenler.md)
- [17. Sistem bilgisi ve sağlık](../lessons/3-sysadmin/17-sistem-sagligi.md)
- [18. Disk ve depolama](../lessons/3-sysadmin/18-disk-depolama.md)
- [19. Program kurma ve güncelleme](../lessons/3-sysadmin/19-paket-yonetimi.md)
- [26. Terminalini hızlandırma](../lessons/4-workflow/26-terminal-ayarlari.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Harita](../MAP.md)
