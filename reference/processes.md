---
tags: [rehber]
---

# Süreç ve servis

Çalışan programları, servisleri ve görevleri yönetme.

## Bakma ve bulma

Bu komutlar yalnızca bilgi verir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Çalışan süreçler | `tasklist` | `Get-Process` | `ps aux` |
| Ada göre bul | `tasklist /fi "imagename eq notepad.exe"` | `Get-Process notepad` | `pgrep -a nano` |
| En çok bellek kullanan 10 | Yok | `Get-Process \| Sort-Object WS -Descending \| Select-Object -First 10` | `ps aux --sort=-%mem \| head -11` |
| Canlı izle | Yok | `while ($true) { Clear-Host; Get-Process \| Sort-Object CPU -Descending \| Select-Object -First 10; Start-Sleep 2 }` | `top` |
| Programın dosya yeri | Yok | `(Get-Process -Id 1234).Path` | `readlink /proc/1234/exe` |
| Çalışan servisler | `net start` | `Get-Service \| Where-Object Status -eq Running` | `systemctl list-units --type=service --state=running` |
| Servisin durumu | `sc query Spooler` | `Get-Service Spooler` | `systemctl status ssh` |
| Zamanlanmış görevler | `schtasks /query` | `Get-ScheduledTask` | `crontab -l` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Süreci nazikçe durdur | `taskkill /pid 1234` | `(Get-Process -Id 1234).CloseMainWindow()` | `kill 1234` |
| Süreci zorla durdur | `taskkill /pid 1234 /f` | `Stop-Process -Id 1234 -Confirm` | `kill -9 1234` |
| Servisi yeniden başlat | `net stop Spooler && net start Spooler` (Y) | `Restart-Service Spooler -Confirm` (Y) | `sudo systemctl restart ssh` |

**(Y)** işaretli komutlar Windows'ta yönetici terminali ister. Önce nazikçe durdur, yanıt vermezse zorla. Zorla durdurulan programda kaydedilmemiş veri kaybolur. `1234` yerine kendi listendeki PID değerini yaz.

PowerShell 5.1'de `sc`, `Set-Content` komutunun kısa adıdır. Servis komutu için `sc.exe` yaz.

Hazır betikler: [admin-report](../scripts/security/admin-report.md) · [startup-report](../scripts/security/startup-report.md).

## Bu konunun dersleri

- [11. Kullanıcılar ve izinler](../lessons/2-security/11-kullanici-izin.md)
- [12. Süreçler ve servisler](../lessons/2-security/12-surec-servis.md)
- [22. Zamanlanmış görevler](../lessons/3-sysadmin/22-zamanlanmis-gorev.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
