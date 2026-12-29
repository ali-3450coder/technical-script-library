---
tags: [betik]
---

# temp-cleanup

Kendi geçici klasöründeki eski dosyaları bulur, adedi ve toplam boyutu gösterir, onay verirsen siler. Ek program kurmadan yer açar.

**Kaynak:** [PowerShell](temp-cleanup.ps1) · [Bash](temp-cleanup.sh)

**Windows**

```powershell
.\temp-cleanup.ps1 -DryRun
.\temp-cleanup.ps1
.\temp-cleanup.ps1 -Days 30
```

**Linux**

```bash
./temp-cleanup.sh --dry-run
./temp-cleanup.sh
./temp-cleanup.sh --days 30
```

**Örnek çıktı**

```text
128 files older than 7 days, 1.4 GB, in C:\Users\ali\AppData\Local\Temp.
Delete 128 files permanently? [y/N]: y
Deleted 121 files, freed 1.3 GB. Skipped 7 files in use or protected.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-DryRun, -WhatIf` | `--dry-run` | En büyük 10 adayı gösterir, hiçbir şey silmez |
| `-Days N` | `--days N` | En az kaç günlük dosyalar (varsayılan: 7) |
| `-Path KLASÖR` | `--path KLASÖR` | Başka bir klasör (varsayılan: kullanıcının geçici klasörü) |
| `-Yes` | `--yes` | Soruyu atlar. Yalnız geçici klasörün içinde kabul edilir |
| `Get-Help .\temp-cleanup.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Tamamlandı ya da vazgeçildi |
| `1` | Beklenmeyen hata |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Dosyaları kalıcı siler, çöp kutusuna taşımaz. Önce prova et.

## Bilmen gerekenler

- Windows'ta hem oluşturma hem değiştirme, Linux'ta hem değiştirme hem okuma zamanı eski olmalıdır. Böylece yeni açılmış arşivin eski tarihli dosyaları silinmez.
- Kullanımdaki dosyalar atlanır, klasörler kalır, bağlar izlenmez. Sürücü kökü, ev klasörü ve sistem klasörleri reddedilir.

---

- **Ders:** [Disk ve depolama](../../lessons/3-sysadmin/18-disk-depolama.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
