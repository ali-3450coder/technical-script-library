---
tags: [betik]
---

# Betik adı

Betiğin tek cümlelik görevi.

**Kaynak:** Kopyaladıktan sonra `[PowerShell](<ad>.ps1) · [Bash](<ad>.sh)` bağlantılarını ekle.

**Windows**

```powershell
.\betik-adi.ps1
.\betik-adi.ps1 -DryRun
```

**Linux**

```bash
./betik-adi.sh
./betik-adi.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-DryRun, -WhatIf` | `--dry-run` | Sistemde değişiklik yapmadan ne yapacağını gösterir |
| `-Json` | `--json` | Çıktıyı JSON olarak verir (varsa) |
| `Get-Help .\betik-adi.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

Betik `-Json` / `--json` destekliyorsa Windows ve Linux JSON alanlarını burada örnekle belirt.

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | İşlem başarılı |
| `1` | Çalışma zamanı veya yetki hatası |
| `2` | Geçersiz argüman veya uyumsuz bayrak |

- **Gereken yetki:** Standart kullanıcı ya da yönetici.
- **Risk:** Sistemde neyi değiştirdiği; salt okunursa bunu belirt.

---

<!-- Dosyayı scripts/<konu>/ altına kopyalayınca yolları ../../MAP.md yap. -->
- **Ders:** İlgili ders bağlantısı (`../../lessons/<bolum>/<ders>.md`)
- **Hızlı rehber:** İlgili rehber bağlantısı (`../../reference/<rehber>.md`)
- **Tüm konular:** [Harita](../MAP.md)
