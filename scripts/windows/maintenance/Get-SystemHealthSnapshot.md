---
tags: [betik, windows]
---

# Get-SystemHealthSnapshot.ps1

İşletim sistemini ve C: sürücüsündeki boş alanı raporlar.

**Kaynak:** [`Get-SystemHealthSnapshot.ps1`](Get-SystemHealthSnapshot.ps1)

```powershell
.\Get-SystemHealthSnapshot.ps1
.\Get-SystemHealthSnapshot.ps1 -Json
```

| Parametre | Görev |
| :--- | :--- |
| `-Json` | Raporu JSON olarak verir |
| `-DryRun, -WhatIf` | Rapor üretmeden çıkar |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Salt okunur, sistemde değişiklik yapmaz.

---

- **Ders:** [Sistem bilgisi ve sağlık](../../../dersler/3-sistem/17-sistem-sagligi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../../rehber/sistem-bilgisi.md)
- **Tüm konular:** [Harita](../../../HARITA.md)
