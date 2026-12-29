---
tags: [betik]
---

# firewall-report

Gelen bağlantıya izin veren etkin güvenlik duvarı kurallarını listeler ve her adrese açık olanları en üste koyar. Duvar kapalıysa en başta uyarır.

**Kaynak:** [PowerShell](firewall-report.ps1) · [Bash](firewall-report.sh)

**Windows** (yönetici olarak açılmış terminalde)

```powershell
.\firewall-report.ps1
.\firewall-report.ps1 -OpenOnly
.\firewall-report.ps1 -Json
```

**Linux**

```bash
sudo ./firewall-report.sh
sudo ./firewall-report.sh --open-only
sudo ./firewall-report.sh --json
```

**Örnek çıktı**

```text
Open Protocol Port   Profile Source      Name
---- -------- ----   ------- ------      ----
True TCP      80,443 Any     Any         Web
False UDP     53     Private LocalSubnet Dns

2 inbound allow rules, 1 open to any address.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-OpenOnly` | `--open-only` | Yalnız her adresten bağlantı kabul eden kuralları gösterir |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\firewall-report.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"DisabledProfiles":[],"Rules":[{"Open":true,"Protocol":"TCP","Port":"80","Profile":"Any","Source":"Any","Name":"Web"}]}`
- **Linux:** `{"tool":"ufw","active":true,"notes":[],"rules":[{"open":true,"protocol":"tcp","port":"22","source":"any","name":"22/tcp"}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Rapor tamamlandı |
| `1` | Yetki yetersiz, desteklenen duvar aracı yok ya da kurallar okunamadı |
| `2` | Geçersiz seçenek (Bash) |

- **Gereken yetki:** Yönetici ya da `sudo`.
- **Risk:** Salt okunur, kural eklemez ve silmez.

## Bilmen gerekenler

- Linux'ta sırayla `ufw`, `nftables` ve `iptables` (yalnız IPv4) denenir. Başka zincire atlayan kuralları izlemez, elle bakman için not yazar.

---

- **Ders:** [Güvenlik duvarı](../../lessons/2-security/14-guvenlik-duvari.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
