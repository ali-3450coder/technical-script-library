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
.\open-ports.ps1 -Port 8080 -Close -Yes
```

**Linux**

```bash
./open-ports.sh
./open-ports.sh --port 8080 --close --dry-run
./open-ports.sh --port 8080 --close
./open-ports.sh --port 8080 --close --yes
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Port N` | `--port N` | Yalnızca bu portu gösterir (`1–65535`) |
| `-Close` | `--close` | Portu dinleyen süreci onay alarak durdurur (`-Port` / `--port` ister) |
| `-DryRun, -WhatIf` | `--dry-run` | `-Close` / `--close` ile: neyin durdurulacağını yazar, hiçbir şeyi değiştirmez |
| `-Yes, -Confirm:$false` | `--yes` | `-Close` / `--close` ile: onay sormaz, otomasyon içindir (`-Yes` hem `-File` hem `-Command` altında çalışır) |
| `-Json` | `--json` | Listeyi JSON dizisi olarak verir (`-Close` / `--close` ile birlikte kullanılamaz) |
| `Get-Help .\open-ports.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):** `[{"Port":8080,"Address":"127.0.0.1","PID":1234,"Process":"python"}]` (kayıt yoksa `[]`, süreç adı okunamazsa `"Process":null`).
- **Linux (Bash):** `[{"port":8080,"address":"127.0.0.1","pid":1234,"process":"python3"}]` (kayıt yoksa `[]`, başka kullanıcıya veya çekirdeğe ait sokette `"pid":null,"process":null`; IPv6 adreslerinde köşeli parantezler soyulur, ör. `"::"`).

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | İşlem başarılı |
| `1` | Bir veya daha fazla hedef süreç koruma/yetki nedeniyle reddedildi ya da durdurulamadı (PowerShell'de aralık dışı `-Port` gibi parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman, uyumsuz bayrak birleşimi veya Windows'ta etkileşimsiz oturumda `-Yes`/`-DryRun` olmadan `-Close` |
| `127` | Yalnız Linux: `ss` komutu bulunamadı (`iproute2` paketi eksik) |

- **Gereken yetki:** Listelemek ve kendi süreçlerin için standart kullanıcı. Başkasına ait süreçler için yönetici veya `sudo`.
- **Risk:** Listeleme salt okunurdur. Kapatma, Windows'ta süreci zorla durdurur, Linux'ta TERM sinyali gönderir. Kaydedilmemiş veri kaybolabilir. Kritik sistem süreçlerini ve tanımlanamayan sahipleri reddeder, hata iletisini `stderr`'e yazar ve çıkış kodu `1` döner.

---

- **Ders:** [Açık portları bulma ve kapatma](../../lessons/2-security/13-acik-portlar.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
