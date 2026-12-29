---
tags: [betik]
---

# device-problems

Aygıt Yöneticisi'ndeki sarı ünlemleri terminale getirir: sorunlu aygıtı, kodun anlamını ve denenecek ilk adımı yazar.

**Kaynak:** [PowerShell](device-problems.ps1) · [Bash](device-problems.sh)

**Windows**

```powershell
.\device-problems.ps1
.\device-problems.ps1 -Json
```

**Linux**

```bash
./device-problems.sh
./device-problems.sh --json
```

**Örnek çıktı**

```text
Network Controller [Net]
  ID         : VEN_8086&DEV_1234
  Problem    : code 28, Driver is not installed
  First step : Install the driver from the vendor
  Driver     : unknown

1 devices with a problem.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\device-problems.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"Status":"problem","Devices":[{"Name":"...","Class":"Net","Id":"VEN_8086&DEV_1234","Code":28,"Meaning":"Driver is not installed","FirstStep":"...","DriverVersion":"unknown"}]}`
- **Linux:** `{"status":"problem","unchecked":[],"devices":[{"bus":"pci","id":"10ec:3333","name":"...","meaning":"no driver"}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Sorun yok |
| `1` | Aygıtlar okunamadı |
| `2` | Geçersiz seçenek (Bash) |
| `3` | Sorunlu ya da sürücüsüz aygıt var |
| `4` | Aygıtlar denetlenemedi (Bash) |

- **Gereken yetki:** Standart kullanıcı.
- **Risk:** Salt okunur. Tam aygıt yolunu yazmaz, çünkü yolda seri numarası olabilir.

## Bilmen gerekenler

- Linux'ta sorun kodu yoktur. Betik sürücüsü olmayan PCI ve USB aygıtlarını "olası sorun" diye bildirir, bazı aygıtların sürücüye ihtiyacı yoktur.

---

- **Ders:** [Aygıtlar ve sürücüler](../../lessons/5-hardware/40-aygit-surucu.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md)
- **Tüm konular:** [Harita](../../MAP.md)
