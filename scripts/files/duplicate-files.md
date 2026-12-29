---
tags: [betik]
---

# duplicate-files

Adı farklı olsa da içeriği aynı olan dosyaları bulur ve ne kadar yer kaybettirdiğini yazar. Hiçbir dosyayı silmez, karar senindir.

**Kaynak:** [PowerShell](duplicate-files.ps1) · [Bash](duplicate-files.sh)

**Windows**

```powershell
.\duplicate-files.ps1 -Path $HOME\Downloads
.\duplicate-files.ps1 -Path $HOME\Pictures -MinSizeKB 1024
.\duplicate-files.ps1 -Path . -Json
```

**Linux**

```bash
./duplicate-files.sh --path ~/Downloads
./duplicate-files.sh --path ~/Pictures --min-size-kb 1024
./duplicate-files.sh --path . --json
```

**Örnek çıktı**

```text
3 copies, 4.2 MB each, 8.4 MB wasted
  fatura (1).pdf
  fatura (2).pdf
  fatura.pdf

1 duplicate groups, 8.4 MB can be freed.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Path KLASÖR` | `--path KLASÖR` | Alt klasörleriyle taranacak klasör (varsayılan: `.`) |
| `-MinSizeKB N` | `--min-size-kb N` | Bundan küçük dosyaları atlar (varsayılan: 1) |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\duplicate-files.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"WastedBytes":10000,"Skipped":0,"Groups":[{"SizeBytes":5000,"Count":3,"WastedBytes":10000,"Sha256":"...","Files":["a.bin","b.bin","c.bin"]}]}`
- **Linux:** `{"wasted_bytes":10000,"skipped":0,"groups":[{"size_bytes":5000,"count":3,"wasted_bytes":10000,"sha256":"...","files":["a.bin","b.bin","c.bin"]}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Tarama tamamlandı, kopya olmasa da |
| `1` | Beklenmeyen hata |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Standart kullanıcı. Okunamayan dosyalar atlanır ve sayılır.
- **Risk:** Salt okunur.

## Bilmen gerekenler

- Önce boyutlar, sonra SHA-256 özetleri karşılaştırılır.
- Windows'ta yalnız bulutta duran OneDrive dosyaları açılmaz, yoksa hepsi indirilirdi.
- Windows sürümü sabit bağları ayrı dosya sayar, Linux sürümü saymaz.

---

- **Ders:** [Dosya doğrulama ve betik güvenliği](../../lessons/2-security/16-dosya-dogrulama.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
