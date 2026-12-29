---
tags: [betik]
---

# organize-files

Dağınık İndirilenler klasörünü resim, video, ses, belge, arşiv ve program klasörlerine ayırır. Önce yalnız gösterir, onaylarsan taşır, pişman olursan geri alır.

**Kaynak:** [PowerShell](organize-files.ps1) · [Bash](organize-files.sh)

**Windows**

```powershell
.\organize-files.ps1
.\organize-files.ps1 -Apply
.\organize-files.ps1 -Undo
.\organize-files.ps1 -Path D:\Karisik
```

**Linux**

```bash
./organize-files.sh
./organize-files.sh --apply
./organize-files.sh --undo
./organize-files.sh --path ~/karisik
```

**Örnek çıktı**

```text
Documents (2)
  fatura.pdf
  notlar.txt
Images (1)
  tatil.jpg

3 files to move, 1 left in place, in C:\Users\ali\Downloads.
Preview only. Add -Apply to move the files.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Path KLASÖR` | `--path KLASÖR` | Düzenlenecek klasör (varsayılan: İndirilenler) |
| `-Apply` | `--apply` | Onay alıp taşır. Yazmazsan yalnız önizleme yapar |
| `-Undo` | `--undo` | Taşınanları onayla geri getirir |
| `-Yes` | `--yes` | Soruyu atlar |
| `Get-Help .\organize-files.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Tamamlandı, önizlendi ya da vazgeçildi |
| `1` | Bazı dosyalar taşınamadı |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Dosyaların yerini değiştirir. Hiçbir dosyanın üstüne yazmaz ve silmez.

## Bilmen gerekenler

- Yalnız klasörün ilk düzeyine bakar. Tanımadığı türler, gizli dosyalar ve yarım indirmeler yerinde kalır.
- Taşınanlar aynı klasördeki `.organize-files.log` dosyasına yazılır. Bu dosyayı silersen geri alma çalışmaz.
- Ev klasörünü, sistem klasörlerini ve Git depolarını düzenlemeyi reddeder.

---

- **Ders:** [Koşullar ve döngüler](../../lessons/1-basics/09-kosul-dongu.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
