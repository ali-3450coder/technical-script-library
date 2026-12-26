---
tags: [betik]
---

# verified-backup

Bir klasörü tarihli arşive alır (Windows'ta `.zip`, Linux'ta `.tar.gz`), arşivi geçici klasöre açıp her dosyanın göreli yolunu ve SHA-256 özetini kaynakla karşılaştırarak doğrular. Arşiv önce geçici bir dosyaya yazılır, doğrulama başarılı olunca hedef adına taşınır; hata veya kesinti durumunda bile geçici klasör ve yarım arşiv otomatik olarak silinir. Var olan arşivin üstüne yazmaz ve eski yedekleri silmez.

**Kaynak:** [PowerShell](verified-backup.ps1) · [Bash](verified-backup.sh)

**Windows**

```powershell
.\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler
.\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler -DryRun
.\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler -Name proje-v1.zip -Json
.\verified-backup.ps1 -Source .\belgeler -VerifyOnly D:\Yedekler\proje-v1.zip
```

**Linux**

```bash
./verified-backup.sh --source ./belgeler --dest /mnt/yedekler
./verified-backup.sh --source ./belgeler --dest /mnt/yedekler --dry-run
./verified-backup.sh --source ./belgeler --dest /mnt/yedekler --name proje-v1.tar.gz --json
./verified-backup.sh --source ./belgeler --verify-only /mnt/yedekler/proje-v1.tar.gz
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Source DIR` | `--source DIR` | Yedeklenecek veya karşılaştırılacak kaynak klasör (zorunlu) |
| `-Destination DIR` | `--dest DIR` | Tarihli arşivin kaydedileceği hedef klasör; `-VerifyOnly`/`--verify-only` yoksa zorunludur ve kaynağın kendisi ya da alt klasörü olamaz |
| `-Name FILE` | `--name FILE` | İsteğe bağlı arşiv dosya adı (yol ayırıcı veya `..` içeremez; varsayılan `<klasor>-<YYYY-AA-GG>.zip` / `.tar.gz`) |
| `-VerifyOnly FILE` | `--verify-only FILE` | Yeni arşiv oluşturmadan var olan arşivi geçici klasöre açıp kaynakla doğrular (`-Destination`/`--dest` ve `-Name`/`--name` ile kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Dosya oluşturmadan kaynak, hedef arşiv yolu ve dosya sayısını gösterir |
| `-Json` | `--json` | Sonucu sıkıştırılmış JSON olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `Get-Help .\verified-backup.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):**
  - Başarılı: `{"Source":"C:\\ornek\\belgeler","Archive":"D:\\Yedekler\\belgeler-2026-12-26.zip","FileCount":2,"SizeBytes":412,"Verified":true,"Status":"verified"}`
  - Doğrulama hatası (`exit 1`): `{"Source":"C:\\ornek\\belgeler","Archive":"D:\\Yedekler\\belgeler-2026-12-26.zip","FileCount":2,"SizeBytes":412,"Verified":false,"Status":"failed"}`
- **Linux (Bash):**
  - Başarılı: `{"source":"/ornek/belgeler","archive":"/mnt/yedekler/belgeler-2026-12-26.tar.gz","file_count":2,"size_bytes":318,"verified":true,"status":"verified"}`
  - Doğrulama hatası (`exit 1`): `{"source":"/ornek/belgeler","archive":"/mnt/yedekler/belgeler-2026-12-26.tar.gz","file_count":2,"size_bytes":318,"verified":false,"status":"failed"}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Yedek oluşturuldu ve doğrulandı (veya `-VerifyOnly`/`--verify-only` tüm dosyaları eşleştirdi, ya da prova başarılı) |
| `1` | Arşiv oluşturma veya doğrulama başarısız (bozuk arşiv, eksik/fazla ya da özet uyuşmazlığı olan dosya; PowerShell'de parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman, eksik kaynak/hedef klasör, hedefin kaynağın içinde olması, arşivin zaten var olması, geçersiz `-Name`/`--name` veya çakışan seçenekler |
| `127` | Yalnız Linux: `tar`, `diff`, `cmp`, `mktemp` veya `sha256sum`/`shasum` komutlarından biri bulunamadı |

- **Gereken yetki:** Kaynak klasörde okuma, hedef klasörde ve sistem geçici klasöründe yazma izni yeterlidir; yönetici yetkisi gerekmez.
- **Risk:** Yalnız yeni bir arşiv dosyası oluşturur; var olan arşivin üstüne yazmayı reddeder, kaynak klasörü ve eski yedekleri asla değiştirmez veya silmez. Yedekleme sırasında dosya boyutu kadar geçici disk alanı gerekir (arşiv geçici klasöre açılıp doğrulanır ve `finally`/`trap` ile her durumda temizlenir).

---

- **Ders:** [Yedekleme ve geri yükleme](../../lessons/3-sysadmin/21-yedekleme.md) · [Sağlam betik: temizlik, kilit, yeniden deneme](../../lessons/6-production/49-saglam-betik.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
