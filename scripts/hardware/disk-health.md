---
tags: [betik]
---

# disk-health

Her diskin türünü, sağlığını, bölümlerini ve doluluğunu tek ekranda özetler. Okuyamadığı değere "iyi" demez, `unchecked` (denetlenemedi) yazar.

**Kaynak:** [PowerShell](disk-health.ps1) · [Bash](disk-health.sh)

**Windows** (yönetici olarak açılmış terminalde)

```powershell
.\disk-health.ps1
.\disk-health.ps1 -WarnPercent 80
.\disk-health.ps1 -Json
```

**Linux**

```bash
sudo ./disk-health.sh
sudo ./disk-health.sh --warn-percent 80
sudo ./disk-health.sh --json
```

**Örnek çıktı**

```text
Disk 0: NVMe PC SN740 NVMe WD 512GB
  Type        : SSD (NVMe), 476.9 GB
  Health      : Healthy
  Wear        : 2%
  Temperature : 40 C
  C: 83% used, 77.5 GB free
  Status      : ok

Overall: ok
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-WarnPercent N` | `--warn-percent N` | Uyarı verilecek doluluk yüzdesi (varsayılan: 90) |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\disk-health.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"Status":"ok","Disks":[{"Disk":"0","Model":"...","Type":"SSD","Bus":"NVMe","SizeGB":476.9,"Health":"Healthy","WearPercent":2,"TemperatureC":40,"Partitions":[{"Mount":"C:","UsedPercent":83,"FreeGB":77.5}],"Status":"ok"}]}`
- **Linux:** `{"status":"ok","disks":[{"disk":"sda","model":"...","type":"SSD","bus":"sata","size_gb":476.9,"health":"ok","partitions":[{"mount":"/","used_percent":50,"free_gb":50.0}],"status":"ok"}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Sorun yok |
| `1` | Diskler okunamadı |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |
| `3` | Uyarı var: sağlık, aşınma ya da doluluk |
| `4` | Denetlenemeyen değer var |

- **Gereken yetki:** Standart kullanıcıyla çalışır, ama aşınma ve sıcaklık (Windows) ile sağlık (Linux) için yönetici ya da `sudo` gerekir.
- **Risk:** Salt okunur. Seri numarası yazmaz.

## Bilmen gerekenler

- Linux'ta sağlık için `smartctl` gerekir (`smartmontools` paketi).
- WSL ve sanal makinelerde disk sanaldır, sağlık her zaman `unchecked` olur.
- Sağlıklı görünen disk de bozulabilir. Bu rapor yedeğin yerini tutmaz.

---

- **Ders:** [Disk sağlığı, bölüm ve bağlama](../../lessons/5-hardware/38-disk-sagligi-bolum.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md)
- **Tüm konular:** [Harita](../../MAP.md)
