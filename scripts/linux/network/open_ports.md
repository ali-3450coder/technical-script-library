---
tags: [betik, linux]
---

# open_ports.sh

Dinlenen TCP portlarını programlarıyla listeler. İstenirse portu tutan süreci onayla durdurur.

**Kaynak:** [`open_ports.sh`](open_ports.sh)

```bash
./open_ports.sh
./open_ports.sh --port 8080 --close --dry-run
./open_ports.sh --port 8080 --close
```

| Parametre | Görev |
| :--- | :--- |
| `--port N` | Yalnızca bu portu gösterir |
| `--close` | Portu dinleyen süreci onay alarak durdurur, `--port` ister |
| `--dry-run` | Neyin durdurulacağını yazar, hiçbir şeyi değiştirmez |
| `--yes` | Onay sormaz, otomasyon içindir |
| `--json` | Listeyi JSON olarak verir |

- **Gereken yetki:** Kendi süreçlerin için standart kullanıcı. Diğer süreçlerin adını görmek ve durdurmak için `sudo`.
- **Risk:** Listeleme salt okunurdur. `--close` sürece TERM sinyali gönderir. `systemd` ve `sshd` süreçlerini reddeder.

---

- **Ders:** [Açık portları bulma ve kapatma](../../../dersler/2-guvenlik/13-acik-portlar.md)
- **Hızlı rehber:** [Ağ ve port](../../../rehber/ag-ve-port.md)
- **Tüm konular:** [Harita](../../../HARITA.md)
