---
tags: [betik]
---

# hardware-report

Makinenin donanım parçalarını (sanallaştırma, işlemci, bellek, disk, ekran kartı, anakart ve UEFI) salt okunur ve paylaşılabilir biçimde raporlar. Yönetici yetkisi istemez; okunamayan alanları tahmin etmez, `unchecked` olarak bildirir.

**Kaynak:** [PowerShell](hardware-report.ps1) · [Bash](hardware-report.sh)

**Windows**

```powershell
.\hardware-report.ps1
.\hardware-report.ps1 -Json
.\hardware-report.ps1 -DryRun
```

**Linux**

```bash
./hardware-report.sh
./hardware-report.sh --json
./hardware-report.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Json` | `--json` | Donanım raporunu sıkıştırılmış JSON nesnesi olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Donanım sorgulamadan prova iletisi basıp çıkar |
| `Get-Help .\hardware-report.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Gizlilik ve doğruluk güvencesi

- **Sıfır kimlik sızıntısı:** Yalnız izinli alanlar seçilir. Seri numaraları (`SerialNumber`, `UUID`), bilgisayar/makine adı (`COMPUTERNAME`, `hostname`) ve kullanıcı adı (`USERNAME`, `USER`) rapora hiçbir zaman girmez.
- **Tahmin yok (`unchecked`):** Yetkisiz veya kısıtlı bir alan (örneğin Linux'ta root olmadan `dmidecode` yuva bilgisi, sanal ortamda boş SMBIOS tablosu ya da erişilemeyen bir CIM sınıfı) tahmin edilmez; açıkça `unchecked` yazılır ve diğer bölümlerin çalışması kesilmez.
- **4 GB üstü ekran kartı belleği:** Windows'ta `Win32_VideoController.AdapterRAM` 32 bitlik sınır nedeniyle 4 GB'ta takılır. Betik 64 bit `HardwareInformation.qwMemorySize` kayıt defteri değerini okur; bu değer yoksa ve `AdapterRAM` 4 GB sınırındaysa (`>= 4293918720`) yanlış sayı yazmak yerine `unchecked` bildirir. Linux'ta `lspci` ile kartları bulur, `nvidia-smi` varsa gerçek VRAM miktarını GB cinsinden ekler; yoksa `unchecked` yazar.
- **Sanal ortam tespiti:** WSL, Docker/Podman, Hyper-V, VMware, VirtualBox ve QEMU/KVM ortamlarını ayrı `Virtualization` / `virtualization` bölümünde bildirir.

## JSON çıktısı

- **Windows (PowerShell):**
  `{"Virtualization":{"IsVirtual":false,"Environment":"Physical"},"CPU":{"Name":"...","Cores":14,"LogicalProcessors":20,"MaxClockMHz":2600},"Memory":{"TotalGB":16,"SlotsUsed":2,"SlotsTotal":2,"MaxCapacityGB":64,"Modules":[{"CapacityGB":8,"SpeedMHz":4800,"FormFactor":"SODIMM"}]},"Disks":[{"Model":"...","MediaType":"SSD","SizeGB":476.94,"InterfaceType":"NVMe"}],"GPUs":[{"Name":"...","DriverVersion":"...","VRAM_GB":8}],"Motherboard":{"Manufacturer":"...","Product":"..."},"UEFI":{"Vendor":"...","Version":"...","ReleaseDate":"2026-01-15"}}`
- **Linux (Bash):**
  `{"virtualization":{"is_virtual":true,"environment":"wsl"},"cpu":{"name":"...","cores":10,"logical_processors":20},"memory":{"total_gb":7.78,"slots_used":"unchecked","slots_total":"unchecked","max_capacity_gb":"unchecked"},"disks":[{"model":"Virtual Disk","media_type":"HDD","size_gb":1024.00,"transport":"unchecked"}],"gpus":[{"name":"...","vram_gb":8.00}],"motherboard":{"manufacturer":"unchecked","product":"unchecked"},"uefi":{"vendor":"unchecked","version":"unchecked","release_date":"unchecked"}}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Başarılı (kısıtlı alanların `unchecked` döndüğü kısmi raporlar dâhil) |
| `1` | Beklenmeyen çalışma zamanı hatası (PowerShell'de parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman veya `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcı yeterlidir; yönetici veya `sudo` gerekmez. Linux'ta bellek yuva sayısı için `dmidecode` yalnızca root olduğunda çalıştırılır, standart kullanıcıda ilgili alanlar `unchecked` döner.
- **Risk:** Tamamen salt okunurdur; hiçbir sistem ayarını, dosyayı veya sürücüyü değiştirmez.

---

- **Ders:** [Donanım envanteri](../../lessons/5-hardware/36-donanim-envanteri.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md)
- **Tüm konular:** [Harita](../../MAP.md)
