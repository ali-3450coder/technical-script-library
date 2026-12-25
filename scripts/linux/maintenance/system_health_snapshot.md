---
tags: [betik, linux]
---

# system_health_snapshot.sh

İşletim sistemini ve kök dizindeki boş alanı raporlar.

**Kaynak:** [`system_health_snapshot.sh`](system_health_snapshot.sh)

```bash
./system_health_snapshot.sh
./system_health_snapshot.sh --json
```

| Parametre | Görev |
| :--- | :--- |
| `--json` | Raporu JSON olarak verir |
| `--dry-run` | Rapor üretmeden çıkar |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Salt okunur, sistemde değişiklik yapmaz.

---

- **Ders:** [Sistem bilgisi ve sağlık](../../../dersler/3-sistem/17-sistem-sagligi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../../rehber/sistem-bilgisi.md)
- **Tüm konular:** [Harita](../../../HARITA.md)
