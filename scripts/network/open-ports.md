---
tags: [betik]
---

# open-ports

Dinlenen TCP portlarını programlarıyla listeler. İstenirse portu tutan süreci onayla durdurur.

**Kaynak:** [PowerShell](open-ports.ps1) · [Bash](open-ports.sh)

**Windows**

```powershell
.\open-ports.ps1
.\open-ports.ps1 -Port 8080 -Close -DryRun
.\open-ports.ps1 -Port 8080 -Close
```

**Linux**

```bash
./open-ports.sh
./open-ports.sh --port 8080 --close --dry-run
./open-ports.sh --port 8080 --close
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Port N` | `--port N` | Yalnızca bu portu gösterir |
| `-Close` | `--close` | Portu dinleyen süreci onay alarak durdurur, port numarası ister |
| `-DryRun, -WhatIf` | `--dry-run` | Neyin durdurulacağını yazar, hiçbir şeyi değiştirmez |
| `-Confirm:$false` | `--yes` | Onay sormaz, otomasyon içindir |
| `-Json` | `--json` | Listeyi JSON olarak verir |

- **Gereken yetki:** Listelemek ve kendi süreçlerin için standart kullanıcı. Başkasına ait süreçler için yönetici veya `sudo`.
- **Risk:** Listeleme salt okunurdur. Kapatma, Windows'ta süreci zorla durdurur, Linux'ta TERM sinyali gönderir. Kaydedilmemiş veri kaybolabilir. Kritik sistem süreçlerini reddeder ve çıkış kodu 1 döner.

---

- **Ders:** [Açık portları bulma ve kapatma](../../lessons/2-security/13-acik-portlar.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
