---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, hardware]
---

# 36. Donanım envanteri

Bu dersin sonunda bilgisayarının parçalarını terminalden okuyacak, yanıltıcı değerleri tanıyacak ve yükseltme kararını tahminle değil sayıyla vereceksin.

## Neden önemli?

"Bellek alsam hızlanır mı?" sorusunun yanıtı kasayı açmadan bulunur: kaç yuva var, kaçı dolu, hangi türden, en çok ne kadar takılabilir? Yanlış okunan tek sayı seni yanlış parçaya para vermeye götürür.

## Parçalar ne iş yapar?

```text
İşlemci (çekirdekler + önbellek)   işi yapar
     |  en hızlı, en küçük
Bellek (RAM)                       açık programların çalışma masası
     |  elektrik gidince boşalır
Depolama (SSD, HDD)                dolap: kalıcı, belleğe göre yavaş

Ekran kartı                        çok sayıda basit hesabı yan yana yapar
Anakart ve UEFI                    parçaları bağlar, bilgisayarı başlatır
```

- **Çekirdek:** Kendi başına iş yürüten işlemci birimi. **İş parçacığı**, sistemin çekirdeğe verdiği iş akışıdır. Bazı çekirdekler aynı anda iki iş parçacığı yürütür, sistem onları iki **mantıksal işlemci** sayar. Bu, iki tam çekirdek hızı demek değildir.
- **Önbellek:** İşlemcinin içindeki küçük ve çok hızlı bellek. L1 en küçüğü, L3 en büyüğüdür.
- **Depolama:** SSD hareketli parça içermez, HDD döner disk kullanır. **SATA** eski, **NVMe** yeni ve çok daha hızlı bağlantıdır. "M.2" hız değil yuva biçimidir: M.2 biçimli SATA disk de vardır.
- **UEFI:** Anakarttaki yazılım. İşletim sisteminden önce çalışır. BIOS onun eski türüdür, komutlarda bu ad sürer.

## Terminal bunu nereden okur?

Hiçbir komut parçanın üstündeki etiketi görmez:

```text
Parça -> SMBIOS tablosu ya da sürücü -> işletim sistemi -> komut
```

**SMBIOS**, üreticinin doldurduğu bir bilgi tablosudur. Yuva sayısı ve bellek hızı oradan gelir. Üretici yanlış yazdıysa komut da yanlış söyler. Windows bu bilgiyi **CIM** adlı ortak düzenle sunar, Windows'taki uygulamasının adı WMI'dır. Linux'ta çekirdek (kernel, işletim sisteminin özü) `/proc` ve `/sys` altında dosya gibi okunan kayıtlar açar.

| Parça | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| İşlemci | `echo %PROCESSOR_IDENTIFIER%` | `Get-CimInstance Win32_Processor` | `lscpu` |
| Bellek toplamı | `systeminfo` | `Get-CimInstance Win32_ComputerSystem` | `free -h` |
| Bellek yuvaları | Yok | `Get-CimInstance Win32_PhysicalMemory` | `sudo dmidecode -t memory` |
| Disk | Yok | `Get-PhysicalDisk` | `lsblk -d -o NAME,SIZE,ROTA,TRAN,MODEL` |
| Ekran kartı | Yok | `Get-CimInstance Win32_VideoController` | `lspci -nnk` |
| Anakart | Yok | `Get-CimInstance Win32_BaseBoard` | `cat /sys/class/dmi/id/board_name` |
| UEFI sürümü | `systeminfo` | `Get-CimInstance Win32_BIOS` | `cat /sys/class/dmi/id/bios_version` |

`lspci` yoksa `pciutils` paketindedir. `-k` her aygıtın kullandığı sürücüyü de yazar. `/proc/cpuinfo` aynı işlemci bilgisini her mantıksal işlemci için yineler, `lscpu` onu özetler.

> [!WARNING]
> `Format-List *`, `systeminfo` ve `dmidecode` çıktısında seri numarası, makine adı ya da kimlik numarası bulunabilir. Raporu paylaşacaksan gizlenecekleri silmeye çalışma, **yalnız gereken alanları seç**. Unuttuğun alan böylece rapora hiç girmez.

## Uygulama: yalnız okuyan dört adım

### 1. İşlemciyi oku

**Tahmin et:** Mantıksal işlemci sayısı her zaman çekirdek sayısının iki katı mıdır?

```powershell
Get-CimInstance Win32_Processor |
  Format-List Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed, L3CacheSize
```

```bash
LC_ALL=C lscpu | grep -E 'Model name|^CPU\(s\)|Core|Thread|L3'
```

<details><summary>Beklenen çıktı</summary>

```text
Name                      : 13th Gen Intel(R) Core(TM) i7-13650HX
NumberOfCores             : 14
NumberOfLogicalProcessors : 20
MaxClockSpeed             : 2600
L3CacheSize               : 24576
```

Hayır. Bu işlemcide 6 hızlı çekirdek ikişer, 8 verimli çekirdek birer iş parçacığı yürütür: 6 x 2 + 8 = 20. `L3CacheSize` KB, `MaxClockSpeed` MHz cinsindendir. İkincisi SMBIOS'ta yazan değerdir, kısa süreli en yüksek hızı göstermez.

</details>

**Farklıysa:** Aynı makinede WSL `Core(s) per socket: 10` ve `Thread(s) per core: 2` yazar. WSL'in gördüğü sanal donanımdır. Gerçek çekirdek düzenini Windows'tan oku.

### 2. Bellek yuvalarını say

**Tahmin et:** Kaç yuvan var, kaçı boş?

```powershell
$moduller = @(Get-CimInstance Win32_PhysicalMemory)
$moduller | Select-Object DeviceLocator, @{ n = 'GB'; e = { $_.Capacity / 1GB } }, ConfiguredClockSpeed, SMBIOSMemoryType | Format-Table
$dizi = Get-CimInstance Win32_PhysicalMemoryArray | Where-Object Use -eq 3
"Yuva: $(($dizi | Measure-Object MemoryDevices -Sum).Sum), dolu: $($moduller.Count)"
"En çok: $(($dizi | Measure-Object MaxCapacityEx -Sum).Sum / 1MB) GB"
```

<details><summary>Beklenen çıktı</summary>

```text
DeviceLocator GB ConfiguredClockSpeed SMBIOSMemoryType
------------- -- -------------------- ----------------
DIMM A         8                 4800               34
DIMM B         8                 4800               34

Yuva: 2, dolu: 2
En çok: 64 GB
```

`Use -eq 3` sistem belleğini seçer. `MaxCapacityEx` KB verdiği için `1MB` değerine bölünür. Tür sayısı 26 ise DDR4, 34 ise DDR5'tir. `Speed` modülün, `ConfiguredClockSpeed` şu anki ayarın hızıdır. İkincisi düşükse bellek tam hızında çalışmıyordur.

</details>

**Farklıysa:** `En çok: 0 GB` "bilinmiyor" demektir. Sanal makinede bu sınıflar boş dönebilir. İnce dizüstülerde anakarta lehimli bellek de dolu yuva gibi görünebilir.

Gerçek bir Linux makinesinde yönetici yetkisiyle `sudo dmidecode -t memory` aynı bilgiyi verir, boş yuva `Size: No Module Installed` yazar. WSL'de SMBIOS tablosu yoktur, bu komut bilgi vermez.

### 3. Diskin türünü bul

**Tahmin et:** "512 GB" yazan disk PowerShell'de kaç GB görünür?

```powershell
Get-PhysicalDisk | Select-Object DeviceId, FriendlyName, MediaType, BusType, @{ n = 'GB'; e = { [Math]::Round($_.Size / 1GB, 1) } } | Format-Table
```

```bash
lsblk -d -o NAME,SIZE,ROTA,TRAN,MODEL
```

<details><summary>Beklenen çıktı</summary>

```text
DeviceId FriendlyName                MediaType BusType    GB
-------- ------------                --------- -------    --
0        NVMe PC SN740 NVMe WD 512GB SSD       NVMe    476,9
```

Üretici 1 GB'ı 1.000.000.000 bayt, PowerShell'in `1GB` değeri 1.073.741.824 bayt sayar. Eksik alan yoktur, iki ayrı birim vardır.

</details>

**Farklıysa:** `MediaType` alanı `Unspecified` ise disk türünü bildirmemiştir, bazı USB disklerde olur. WSL'de `MODEL` alanı `Virtual Disk` olur ve `ROTA` 1 yazar. `ROTA` 1 "döner disk" demektir, oysa alttaki disk SSD'dir. Sanal diskin söylediği tür kanıt değildir.

### 4. Ekran kartı belleğindeki tuzak

**Tahmin et:** 8 GB bellekli kart için aşağıdaki iki komut aynı sayıyı mı verir?

```powershell
Get-CimInstance Win32_VideoController |
  Select-Object Name, DriverVersion, @{ n = 'GB'; e = { [Math]::Round($_.AdapterRAM / 1GB, 1) } } | Format-Table
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
  nvidia-smi --query-gpu=name,memory.total --format=csv
} else { 'nvidia-smi yok: NVIDIA kart ya da sürücüsü bulunamadı.' }
```

<details><summary>Beklenen çıktı</summary>

```text
Name                               DriverVersion GB
----                               ------------- --
Intel(R) UHD Graphics              32.0.101.7092  2
NVIDIA GeForce RTX 4060 Laptop GPU 32.0.16.2147   4

name, memory.total [MiB]
NVIDIA GeForce RTX 4060 Laptop GPU, 8188 MiB
```

`AdapterRAM` 32 bitlik bir alandır, 4 GB ve üstünü tutamaz. Doğrusu `nvidia-smi` çıktısıdır. İlk satırdaki tümleşik kart, sistem belleğini paylaşır.

</details>

NVIDIA olmayan kartta, sürücünün kayıt defterine yazdığı 64 bitlik değere bakabilirsin. Kayıt defteri, Windows ayarlarının tutulduğu veritabanıdır:

```powershell
$yol = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*'
Get-ItemProperty $yol -ErrorAction SilentlyContinue | Where-Object 'HardwareInformation.qwMemorySize' |
  Select-Object DriverDesc, @{ n = 'GB'; e = { [Math]::Round($_.'HardwareInformation.qwMemorySize' / 1GB, 1) } }
```

## Yükseltme kararı

| Bulgu | Karar |
| :--- | :--- |
| Bellek sık doluyor | Boş yuva varsa aynı tür ve hızda modül ekle, yoksa büyükleriyle değiştir, `MaxCapacityEx` sınırını geçme |
| Sistem HDD üzerinde | SSD'ye geçiş çoğu işte en görünür farkı yapar |
| Bellek boş, işlemci boş, disk SSD | Parça alma, nedeni [sonraki derste](37-performans-darbogaz.md) ara |

Satın almadan önce modelin üretici belgesinden tür, biçim (`SODIMM` dizüstü, `DIMM` masaüstü) ve üst sınırı doğrula. SMBIOS'taki üst sınır eksik ya da yanlış olabilir.

## Hız kazandıran kullanım

- UEFI sürümünü ve tarihini al: `Get-CimInstance Win32_BIOS | Select-Object SMBIOSBIOSVersion, ReleaseDate`
- Betikte `lscpu` metnini kesme, JSON al: `lscpu -J`

## Sık karşılaşılan sorunlar

- **WSL'de bellek yarısı kadar:** WSL varsayılan olarak Windows belleğinin yarısını alır. Bu bir ayardır, eksik parça değildir.
- **16 GB takılı, 15,7 GB görünüyor:** Bir bölümünü donanım ve tümleşik ekran kartı ayırır.
- **`VirtualizationFirmwareEnabled` `False` diyor ama WSL çalışıyor:** Windows'un sanallaştırma katmanı açıkken bu alan yanıltabilir. `(Get-CimInstance Win32_ComputerSystem).HypervisorPresent` `True` ise sanallaştırma zaten çalışıyordur.

## Kendini dene

1. Mantıksal işlemci sayısını üç yoldan bul: `%NUMBER_OF_PROCESSORS%`, CIM ve `nproc`. WSL'deki sayı hangi durumda farklı olur?
2. `Get-PhysicalDisk | Format-List *` çıktısında paylaşmaman gereken alanları bul.
3. Makinene 32 GB bellek takılabilir mi? Kanıtını iki sayıyla yaz.

## Betik görevin

- **Görev:** Makinenin paylaşılabilir donanım raporunu çıkar.
- **Dosya:** `scripts/hardware/hardware-report.ps1` ve `.sh`
- **Gereksinimler:** Salt okur, yönetici istemez. İşlemci, bellek, yuva, disk, ekran kartı, anakart ve UEFI bölümleri vardır. JSON seçeneği sunar. Sanal ortamı belirtir. Okunamayan alana `denetlenemedi` yazar, tahmin etmez.
- **Bitti sayılması için:**
  1. Çıktıda seri numarası, makine adı ve kullanıcı adı aranınca bulunmaz.
  2. 4 GB'tan büyük ekran kartı belleği doğru yazılır ya da `denetlenemedi` denir.
  3. WSL'de çalışınca raporda sanal donanım olduğu görünür.
  4. JSON çıktısı `ConvertFrom-Json` ya da `python3 -m json.tool` ile okunur.

<details><summary>İpuçları</summary>

- PowerShell: her bölüm için `try` / `catch` içeren ayrı fonksiyon, `Select-Object` ile izinli alanlar, `ConvertTo-Json -Depth 4`.
- Bash: `lscpu`, `/proc/meminfo`, `lsblk -J`, `/sys/class/dmi/id`. Okunabilirlik için `[[ -r dosya ]]`, sanal ortam için `systemd-detect-virt`.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [hardware-report](../../scripts/hardware/hardware-report.md).

---

- **Önceki:** [Her yerde çalışan sh betiği](../4-workflow/35-tasinabilir-sh.md)
- **Sonraki:** [Yavaşlığın nedenini bulma](37-performans-darbogaz.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
