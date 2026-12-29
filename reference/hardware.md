---
tags: [rehber]
---

# Donanım

Parça bilgisi, yük, disk sağlığı, pil, aygıt, onarım, medya, yerel yapay zekâ ve kapsayıcı.

**(Y)** işaretli komut Windows'ta yönetici terminali ister. Linux'ta `sudo` ile başlar. WSL sanal donanım gösterir, gerçek parçayı Windows'tan oku.

## Bakma ve bulma

Bu komutlar ayar değiştirmez. Yalnız belirtilenler rapor dosyası yazar.

### Parça bilgisi

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| İşlemci | `echo %PROCESSOR_IDENTIFIER%` | `Get-CimInstance Win32_Processor` | `lscpu` |
| Takılı bellek | Yok | `Get-CimInstance Win32_PhysicalMemory \| Select-Object DeviceLocator, Capacity, ConfiguredClockSpeed` | `sudo dmidecode -t memory` |
| Yuva ve üst sınır (KB) | Yok | `Get-CimInstance Win32_PhysicalMemoryArray \| Select-Object MemoryDevices, MaxCapacityEx` | `sudo dmidecode -t 16` |
| Anakart | Yok | `Get-CimInstance Win32_BaseBoard \| Select-Object Manufacturer, Product` | `cat /sys/class/dmi/id/board_name` |
| UEFI sürümü | `systeminfo` | `(Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion` | `cat /sys/class/dmi/id/bios_version` |

### Anlık yük

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| İşlemci | Yok | `Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" \| Select-Object PercentProcessorTime` | `vmstat 1 5` |
| Bekleyen iş | Yok | `(Get-CimInstance Win32_PerfFormattedData_PerfOS_System).ProcessorQueueLength` | `cat /proc/pressure/cpu` |
| Bellek | Yok | `Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory \| Select-Object AvailableMBytes, PercentCommittedBytesInUse` | `free -h` |
| Disk | Yok | `Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk \| Select-Object Name, PercentIdleTime, CurrentDiskQueueLength` | `iostat -xzy 2 3` |
| En çok işlemci kullanan | Yok | `Get-CimInstance Win32_PerfFormattedData_PerfProc_Process \| Where-Object Name -notin '_Total', 'Idle' \| Sort-Object PercentProcessorTime -Descending \| Select-Object -First 5 Name, IDProcess, PercentProcessorTime` | `top -b -n 2 -d 1` |

Tek ölçüme güvenme, `vmstat` ve `top` ilk raporunu sayma. `Get-Counter` sayaç adları Windows diline bağlıdır.

### Disk

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Tür ve sağlık özeti | Yok | `Get-PhysicalDisk` | `lsblk -d -o NAME,SIZE,ROTA,TRAN,MODEL` |
| Bölümler | Yok | `Get-Partition` | `lsblk -f` |
| Bağlama noktası | `mountvol` | `Get-Volume` | `findmnt` |
| Aşınma ve sıcaklık | Yok | `Get-PhysicalDisk \| Get-StorageReliabilityCounter` (Y) | `sudo smartctl -a /dev/nvme0` |
| Dosya sistemi denetimi, onarmadan | `chkdsk C:` (Y) | `chkdsk C:` (Y) | `sudo fsck -n /dev/sdb1` |

`fsck` yalnız bağlı olmayan bölümde güvenilir sonuç verir. `lsblk` ile kendi disk adını bul.

### Güç ve pil

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Pil doluluğu | Yok | `(Get-CimInstance Win32_Battery).EstimatedChargeRemaining` | `cat /sys/class/power_supply/BAT*/capacity` |
| Pil raporu, dosya yazar | `powercfg /batteryreport /output "%TEMP%\pil.html"` | `powercfg /batteryreport /output "$env:TEMP\pil.html"` | `upower -d` |
| Uykuyu ne engelliyor? | `powercfg /requests` (Y) | `powercfg /requests` (Y) | `systemd-inhibit --list` |
| Son uyandıran | `powercfg /lastwake` | `powercfg /lastwake` | `journalctl -k -b -g 'PM: \|wakeup'` |
| Güç planları | `powercfg /list` | `powercfg /list` | `powerprofilesctl list` |

### Aygıt ve sürücü

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sorunlu aygıtlar | `pnputil /enum-devices /problem` | `Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode<>0'` | `sudo dmesg --level=err,warn` |
| Aygıt ve kullandığı sürücü | `pnputil /enum-devices /connected /drivers` | `Get-CimInstance Win32_PnPSignedDriver \| Select-Object DeviceName, DriverVersion` | `lspci -nnk` |
| USB aygıtları | `pnputil /enum-devices /connected /class USB` | `Get-PnpDevice -Class USB -PresentOnly` | `lsusb` |
| Yüklü sürücü paketleri | `pnputil /enum-drivers` | `pnputil /enum-drivers` | `lsmod` |

### Sistem dosyaları ve açılış

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sistem dosyalarını denetle | `sfc /verifyonly` (Y) | `sfc /verifyonly` (Y) | `dpkg --verify` |
| Bileşen deposunu tara | `DISM /Online /Cleanup-Image /ScanHealth` (Y) | `DISM /Online /Cleanup-Image /ScanHealth` (Y) | Yok |
| Açılışı ne uzatıyor? | Yok | `Get-CimInstance Win32_StartupCommand` | `systemd-analyze blame` |
| Önceki oturumun hataları | Yok | `Get-WinEvent -FilterHashtable @{ LogName='System'; Level=1,2 } -MaxEvents 20` | `journalctl -b -1 -p err` |

`Win32_StartupCommand` süre vermez, yalnız oturumla başlayan programları listeler. `Get-WinEvent` satırı en yeni 20 hatayı verir, oturuma göre ayırmaz.

### Ekran kartı

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Kart ve sürücü | Yok | `Get-CimInstance Win32_VideoController \| Select-Object Name, DriverVersion` | `lspci -nnk` |
| Bellek ve kullanım (NVIDIA) | `nvidia-smi` | `nvidia-smi` | `nvidia-smi` |
| Betik için sayı (NVIDIA) | `nvidia-smi --query-gpu=memory.total,utilization.gpu --format=csv` | Aynısı | Aynısı |

`Win32_VideoController` içindeki `AdapterRAM`, 4 GB ve üstü kartta yanlıştır.

### Medya, yerel yapay zekâ ve kapsayıcı

| Ne yapmak istiyorsun? | Komut (üç kabukta aynı) |
| :--- | :--- |
| Medya bilgisi (`ffprobe`) | `ffprobe -hide_banner -v error -show_format -show_streams video.mp4` |
| Kullanılabilir video kodlayıcılar | `ffmpeg -hide_banner -encoders` |
| Yüklü ve çalışan yerel modeller | `ollama list`, `ollama ps` |
| Çalışan kapsayıcılar ve disk kullanımı | `docker ps`, `docker system df` |
| Kapsayıcıyı bellek ve işlemci sınırıyla çalıştır | `docker run --rm --memory=512m --cpus=1 imaj` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sürecin önceliğini düşür | Yok | `(Get-Process -Id 1234).PriorityClass = 'BelowNormal'` | `renice -n 10 -p 1234` |
| Sürücüleri yedekle | `pnputil /export-driver * D:\surucu-yedek` (Y) | `pnputil /export-driver * D:\surucu-yedek` (Y) | Yok |
| Aygıtları yeniden tara | `pnputil /scan-devices` (Y) | `pnputil /scan-devices` (Y) | `sudo udevadm trigger` |
| Bileşen deposunu onar | `DISM /Online /Cleanup-Image /RestoreHealth` (Y) | `DISM /Online /Cleanup-Image /RestoreHealth` (Y) | Yok |
| Sistem dosyalarını onar | `sfc /scannow` (Y) | `sfc /scannow` (Y) | `sudo apt install --reinstall paket` |

`1234` yerine kendi PID değerini, `D:\surucu-yedek` yerine önceden açtığın klasörü yaz. Windows onarımında önce DISM, sonra `sfc` çalıştır. Bölümleme ve biçimlendirme komutları bu sayfada yoktur, sanal disk üzerindeki denemesi [38. derste](../lessons/5-hardware/38-disk-sagligi-bolum.md).

Paylaşılabilir, seri numarası ve makine adı içermeyen donanım envanteri raporu için hazır betik: [hardware-report](../scripts/hardware/hardware-report.md).

Hazır betikler: [hardware-report](../scripts/hardware/hardware-report.md) · [disk-health](../scripts/hardware/disk-health.md) · [battery-report](../scripts/hardware/battery-report.md) · [device-problems](../scripts/hardware/device-problems.md).

## Bu konunun dersleri

- [36. Donanım envanteri](../lessons/5-hardware/36-donanim-envanteri.md)
- [37. Yavaşlığın nedenini bulma](../lessons/5-hardware/37-performans-darbogaz.md)
- [38. Disk sağlığı, bölüm ve bağlama](../lessons/5-hardware/38-disk-sagligi-bolum.md)
- [39. Güç, pil ve sıcaklık](../lessons/5-hardware/39-guc-pil-sicaklik.md)
- [40. Aygıtlar ve sürücüler](../lessons/5-hardware/40-aygit-surucu.md)
- [41. Sistem onarımı](../lessons/5-hardware/41-sistem-onarimi.md)
- [42. Ekran kartını çalıştırma](../lessons/5-hardware/42-gpu-medya.md)
- [43. Yerel yapay zekâ](../lessons/5-hardware/43-yerel-yapay-zeka.md)
- [44. Kapsayıcılar ve kaynak sınırı](../lessons/5-hardware/44-kapsayici-kaynak.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
