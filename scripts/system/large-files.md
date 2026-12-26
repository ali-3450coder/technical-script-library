---
tags: [betik]
---

# large-files

Verilen klasörü alt klasörleriyle birlikte tarar ve en büyük dosyaları boyuta göre büyükten küçüğe sıralayıp raporlar. Salt okunurdur; hiçbir dosyayı silmez veya değiştirmez.

**Kaynak:** [PowerShell](large-files.ps1) · [Bash](large-files.sh)

**Windows**

```powershell
.\large-files.ps1
.\large-files.ps1 -Path $HOME\Downloads -Top 20
.\large-files.ps1 -Path .\veriler -Top 5 -Json
.\large-files.ps1 -Path .\veriler -DryRun
```

**Linux**

```bash
./large-files.sh
./large-files.sh --path ~/Downloads --top 20
./large-files.sh --path ./veriler --top 5 --json
./large-files.sh --path ./veriler --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Path DIR` | `--path DIR` | Taranacak hedef klasör (varsayılan: `.`) |
| `-Top N` | `--top N` | Raporlanacak en fazla dosya sayısı (`>= 1`, varsayılan: `10`) |
| `-Json` | `--json` | Sonucu sıkıştırılmış JSON dizisi olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Klasörü taramadan prova iletisi basıp çıkar |
| `Get-Help .\large-files.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):** `[{"SizeBytes":5242880,"SizeMB":5,"Path":"buyuk/film.bin"},{"SizeBytes":1048576,"SizeMB":1,"Path":"kucuk/not.bin"}]` (dosya yoksa `[]`; yollar `/` ayırıcılı göreli yoldur).
- **Linux (Bash):** `[{"size_bytes":5242880,"size_mb":5.00,"path":"buyuk/film.bin"},{"size_bytes":1048576,"size_mb":1.00,"path":"kucuk/not.bin"}]` (dosya yoksa `[]`; yollar `/` ayırıcılı göreli yoldur).

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | İşlem başarılı (dosya bulunamasa bile salt okunur rapor tamamlandı) |
| `1` | Beklenmeyen çalışma zamanı hatası (PowerShell'de sayı olmayan `-Top` gibi parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman, var olmayan veya klasör olmayan `-Path`/`--path`, `1`'den küçük `-Top`/`--top` ya da `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcı. Erişilemeyen alt klasörler sessizce atlanır; sistem geneli tarama için yönetici veya `sudo` gerekebilir.
- **Risk:** Salt okunur, dosya silmez veya sistemde değişiklik yapmaz.

---

- **Ders:** [Disk ve depolama](../../lessons/3-sysadmin/18-disk-depolama.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
