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
```

**Linux**

```bash
./system-health.sh
./system-health.sh --json
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Json` | `--json` | Raporu JSON olarak verir |
| `-DryRun, -WhatIf` | `--dry-run` | Rapor üretmeden çıkar |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Salt okunur, sistemde değişiklik yapmaz.

---

- **Ders:** [Sistem bilgisi ve sağlık](../../lessons/3-sysadmin/17-sistem-sagligi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
