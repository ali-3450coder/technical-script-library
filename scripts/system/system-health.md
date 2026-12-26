---
tags: [betik]
---

# system-health

İşletim sistemini ve sistem diskindeki boş alanı raporlar.

**Kaynak:** [PowerShell](system-health.ps1) · [Bash](system-health.sh)

**Windows**

```powershell
.\system-health.ps1
.\system-health.ps1 -Json
.\system-health.ps1 -DryRun
```

**Linux**

```bash
./system-health.sh
./system-health.sh --json
./system-health.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Json` | `--json` | Raporu JSON olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Sistemi sorgulamadan prova iletisi basıp çıkar |
| `Get-Help .\system-health.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):** `{"Timestamp":"2026-01-01T12:00:00.0000000+03:00","OS":"Microsoft Windows 11 ...","FreeGB_C":72.45}`
- **Linux (Bash):** `{"timestamp":"2026-01-01T09:00:00Z","os":"Linux 6.8.0 x86_64","root_free":"72G"}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | İşlem başarılı |
| `1` | Sistem diski erişilemez veya metrik okunamadı |
| `2` | Geçersiz argüman veya `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Salt okunur, sistemde değişiklik yapmaz.

---

- **Ders:** [Sistem bilgisi ve sağlık](../../lessons/3-sysadmin/17-sistem-sagligi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
