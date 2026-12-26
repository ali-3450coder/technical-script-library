---
tags: [betik]
---

# admin-report

Yönetici yetkisi olan hesapları listeler. Windows'ta yerel yönetici grubunu iyi bilinen SID (`S-1-5-32-544`) ile çözer; Linux'ta UID `0` hesaplarını ve `sudo`, `wheel`, `admin` gruplarının üyelerini toplar.

**Kaynak:** [PowerShell](admin-report.ps1) · [Bash](admin-report.sh)

**Windows**

```powershell
.\admin-report.ps1
.\admin-report.ps1 -Json
.\admin-report.ps1 -DryRun
```

**Linux**

```bash
./admin-report.sh
./admin-report.sh --json
./admin-report.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Json` | `--json` | Yönetici listesini JSON dizisi olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Sistemi sorgulamadan prova iletisi basıp çıkar |
| `Get-Help .\admin-report.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):** `[{"Name":"PC\\Administrator","Type":"User","Source":"Local","Enabled":false},{"Name":"PC\\ali","Type":"User","Source":"Local","Enabled":true}]` (kayıt yoksa `[]`; etki alanı, grup veya çözülmemiş SID kayıtlarında `"Enabled":null`).
- **Linux (Bash):** `[{"name":"ali","type":"user","groups":"sudo,wheel","enabled":true},{"name":"root","type":"user","groups":"uid0","enabled":null}]` (kayıt yoksa `[]`; `passwd -S` yetki nedeniyle okunamazsa `"enabled":null`, tabloda `unknown`).

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | İşlem başarılı |
| `1` | Yönetici grubu veya hesap veritabanı okunamadı |
| `2` | Geçersiz argüman veya `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcıyla çalışır. Linux'ta hesap kilit durumu (`passwd -S`) için `sudo` gerekir; yükseltilmemiş oturumda hata vermez, durumu `unknown` (`null`) yazar.
- **Risk:** Salt okunur, hiçbir hesabı veya grup üyeliğini değiştirmez. Linux'ta ek olarak `/etc/sudoers` ve `/etc/sudoers.d` doğrudan yetki verebilir.

---

- **Ders:** [Kullanıcılar ve izinler](../../lessons/2-security/11-kullanici-izin.md)
- **Hızlı rehber:** [Süreç ve servis](../../reference/processes.md)
- **Tüm konular:** [Harita](../../MAP.md)
