---
tags: [betik, windows]
---

# Get-OpenPort.ps1

Dinlenen TCP portlarını programlarıyla listeler. İstenirse portu tutan süreci onayla durdurur.

**Kaynak:** [`Get-OpenPort.ps1`](Get-OpenPort.ps1)

```powershell
.\Get-OpenPort.ps1
.\Get-OpenPort.ps1 -Port 8080 -Close -DryRun
.\Get-OpenPort.ps1 -Port 8080 -Close
```

| Parametre | Görev |
| :--- | :--- |
| `-Port N` | Yalnızca bu portu gösterir |
| `-Close` | Portu dinleyen süreci onay alarak durdurur, `-Port` ister |
| `-DryRun, -WhatIf` | Neyin durdurulacağını yazar, hiçbir şeyi değiştirmez |
| `-Json` | Listeyi JSON olarak verir |

- **Gereken yetki:** Listelemek için standart kullanıcı. Başkasına ait süreci durdurmak için yönetici.
- **Risk:** Listeleme salt okunurdur. `-Close` süreci zorla durdurur, kaydedilmemiş veri kaybolabilir. Kritik Windows süreçlerini reddeder.

---

- **Ders:** [Açık portları bulma ve kapatma](../../../dersler/2-guvenlik/13-acik-portlar.md)
- **Hızlı rehber:** [Ağ ve port](../../../rehber/ag-ve-port.md)
- **Tüm konular:** [Harita](../../../HARITA.md)
