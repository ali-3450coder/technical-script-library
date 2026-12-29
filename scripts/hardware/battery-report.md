---
tags: [betik]
---

# battery-report

Dizüstü bilgisayarının pilinin ne kadar yıprandığını tek satırda söyler. Şimdiki tam şarj kapasitesini fabrika kapasitesiyle karşılaştırır.

**Kaynak:** [PowerShell](battery-report.ps1) · [Bash](battery-report.sh)

**Windows**

```powershell
.\battery-report.ps1
.\battery-report.ps1 -WarnPercent 20
.\battery-report.ps1 -Json
```

**Linux**

```bash
./battery-report.sh
./battery-report.sh --warn-percent 20
./battery-report.sh --json
```

**Örnek çıktı**

```text
Battery 1: wear 17%, full 69985 / design 84292 mWh, cycles 141, status ok
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-WarnPercent N` | `--warn-percent N` | Uyarı verilecek yıpranma yüzdesi (varsayılan: 30) |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\battery-report.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"Status":"ok","Batteries":[{"Battery":1,"Design":84292,"Full":69985,"Unit":"mWh","WearPercent":17,"Cycles":141,"Status":"ok"}]}`
- **Linux:** `{"status":"ok","batteries":[{"battery":1,"design":84292,"full":69985,"unit":"mWh","wear_percent":17,"cycles":141,"status":"ok"}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Sorun yok |
| `1` | Rapor oluşturulamadı |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |
| `3` | Yıpranma sınıra ulaştı |
| `4` | Yıpranma hesaplanamadı |
| `5` | Pil yok |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Ayar değiştirmez, seri numarası ve bilgisayar adı yazmaz. Windows'un geçici raporu iş bitince silinir.

## Bilmen gerekenler

- Hesap: `100 * (1 - tam şarj / tasarım)`. Okunamayan alan `unchecked` yazılır.
- WSL ve sanal makineler gerçek pili değil, sanal bir pili gösterebilir. Ölçümü asıl sistemde yap.

---

- **Ders:** [Güç, pil ve sıcaklık](../../lessons/5-hardware/39-guc-pil-sicaklik.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md)
- **Tüm konular:** [Harita](../../MAP.md)
