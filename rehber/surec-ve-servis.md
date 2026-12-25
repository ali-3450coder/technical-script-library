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
| Servisi yeniden başlat | `net stop Spooler && net start Spooler` | `Restart-Service Spooler -Confirm` | `sudo systemctl restart ssh` |

Önce nazikçe durdur, yanıt vermezse zorla. Zorla durdurulan programda kaydedilmemiş veri kaybolur. `1234` yerine kendi listendeki PID değerini yaz.

## Bu konunun dersleri

- [10. Fonksiyon, parametre ve hata yönetimi](../dersler/1-temel/10-fonksiyon-hata.md)
- [11. Kullanıcılar ve izinler](../dersler/2-guvenlik/11-kullanici-izin.md)
- [12. Süreçler ve servisler](../dersler/2-guvenlik/12-surec-servis.md)
- [22. Zamanlanmış görevler](../dersler/3-sistem/22-zamanlanmis-gorev.md)
- [30. Betikleri test etme ve CI](../dersler/4-gelistirici/30-test-ci.md)

---

**Diğer rehberler:** [Dosya ve klasör](dosya-ve-klasor.md) · [Metin ve arama](metin-ve-arama.md) · [Ağ ve port](ag-ve-port.md) · [Sistem bilgisi](sistem-bilgisi.md) · [Harita](../HARITA.md)
