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

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Program ara | `winget search git` | `winget search git` | `apt search git` |
| Program kur | `winget install Git.Git` | `winget install Git.Git` | `sudo apt install git` |
| Programları güncelle | `winget upgrade --all` | `winget upgrade --all` | `sudo apt update && sudo apt upgrade` |

Hazır sağlık raporu: [Windows](../scripts/windows/maintenance/Get-SystemHealthSnapshot.md), [Linux](../scripts/linux/maintenance/system_health_snapshot.md).

## Bu konunun dersleri

- [01. Terminal nedir, nasıl açılır?](../dersler/1-temel/01-terminal-nedir.md)
- [04. Komut yapısı ve yardım alma](../dersler/1-temel/04-yardim-alma.md)
- [07. Değişkenler ve ortam](../dersler/1-temel/07-degiskenler.md)
- [08. İlk betiğin](../dersler/1-temel/08-ilk-betik.md)
- [17. Sistem bilgisi ve sağlık](../dersler/3-sistem/17-sistem-sagligi.md)
- [18. Disk ve depolama](../dersler/3-sistem/18-disk-depolama.md)
- [19. Program kurma ve güncelleme](../dersler/3-sistem/19-paket-yonetimi.md)
- [26. Terminalini hızlandırma](../dersler/4-gelistirici/26-terminal-ayarlari.md)

---

**Diğer rehberler:** [Dosya ve klasör](dosya-ve-klasor.md) · [Metin ve arama](metin-ve-arama.md) · [Süreç ve servis](surec-ve-servis.md) · [Ağ ve port](ag-ve-port.md) · [Harita](../HARITA.md)
