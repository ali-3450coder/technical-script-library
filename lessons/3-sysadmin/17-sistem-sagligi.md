---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 17. Sistem bilgisi ve sağlık

Bu dersin sonunda bir makinenin işlemci, bellek, disk ve çalışma süresini birkaç komutla okuyacak, hazır sağlık betiğini çalıştırıp genişleteceksin.

## Neden önemli?

"Bilgisayar yavaş" şikâyetinin nedeni dolu disk, biten bellek veya haftalardır kapanmamış bir sistem olabilir. Tahmin etmek yerine dört değere bakarsan nereden başlayacağını bilirsin.

## Dört temel değer

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Genel özet | `systeminfo` | `Get-ComputerInfo` | `uname -a` |
| İşlemci | `echo %NUMBER_OF_PROCESSORS%` | `Get-CimInstance Win32_Processor` | `lscpu` |
| Bellek | `systeminfo \| findstr /i "memory bellek"` | `Get-CimInstance Win32_OperatingSystem` | `free -h` |
| Disk | `dir C:\` | `Get-Volume` | `df -h` |
| Son açılış | `systeminfo \| findstr /i "boot önyükleme"` | `(Get-CimInstance Win32_OperatingSystem).LastBootUpTime` | `uptime -s` |

`Get-CimInstance`, Windows'un kendisi ve donanım hakkında tuttuğu kayıtları nesne olarak getirir. `Win32_OperatingSystem` gibi adlara **sınıf** denir.

### Değerleri doğru okumak

- **Bellek:** Linux'ta `free` sütununa değil `available` sütununa bak. Linux boş belleği dosya önbelleği için kullanır, gerekince geri verir. Düşük `free` tek başına sorun değildir.
- **İşlemci:** `uptime` sonundaki üç sayı yük ortalamasıdır: son 1, 5 ve 15 dakika. `nproc` ile çekirdek sayısını öğren. Yük uzun süre bu sayının üstündeyse işler sıra bekliyordur.
- **Disk:** Yüzde kadar kalan miktar da önemlidir. Sistem diskinde birkaç GB kaldıysa güncellemeler bile başarısız olabilir.
- **Çalışma süresi:** Windows'ta Hızlı Başlatma açıksa "Kapat" süreyi sıfırlamayabilir, "Yeniden başlat" sıfırlar.

Tek ölçüm yalnızca o anı gösterir. Karar vermeden önce birkaç dakika arayla yeniden bak.

### Şu anki yük

Yukarıdaki değerler makinenin ne kadar dolu olduğunu söyler. "Şu anda kim çalışıyor?" sorusu için anlık yüke bak:

**PowerShell**

```powershell
$c = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
$b = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
$d = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'"
"İşlemci: %$($c.PercentProcessorTime), boş bellek: $($b.AvailableMBytes) MB, disk boş süresi: %$($d.PercentIdleTime)"
```

**Bash**

```bash
uptime
vmstat 1 3
```

`vmstat` çıktısında `us` ve `sy` çalışan, `id` boş işlemci yüzdesidir. `wa`, disk beklenirken boş kalan işlemcidir. İlk satır açılıştan beri olan ortalamadır, sonraki satırları oku. Disk boş süresi 100'e yakınsa disk rahattır.

CIM sınıfları her Windows dilinde aynı adı taşır. `Get-Counter` sayaç adları ise dile göre değişir. Yavaşlığın nedenini örneklerle bulmayı [37. derste](../5-hardware/37-performans-darbogaz.md) öğreneceksin.

## İnsan için ve makine için çıktı

Tablo göz için iyidir ama onu okuyacak başka bir betik için zordur: sütun genişliği, dil ve ondalık işareti değişebilir. Makine için **JSON** kullanılır. JSON, veriyi `"ad": değer` çiftleriyle yazan bir metin biçimidir.

Aynı betiğin iki çıktısı, Türkçe Windows'ta:

```text
Timestamp                         OS                        FreeGB_C
---------                         --                        --------
2026-12-25T22:08:51.2829957+03:00 Microsoft Windows 11 Home    75,22

{"Timestamp":"2026-12-25T22:08:51.5864369+03:00","OS":"Microsoft Windows 11 Home","FreeGB_C":75.22}
```

Tabloda `75,22`, JSON'da `75.22` yazar. JSON'da sayı tırnaksızdır ve ondalık işareti her dilde noktadır.

## Uygulama

### 1. Değerleri elle oku

**CMD**

```bat
echo %NUMBER_OF_PROCESSORS%
systeminfo | findstr /i "memory bellek"
dir C:\ | findstr /i "free boş"
```

**PowerShell**

```powershell
$os = Get-CimInstance Win32_OperatingSystem
[Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
[Math]::Round($os.FreePhysicalMemory / 1MB, 1)
((Get-Date) - $os.LastBootUpTime).ToString('d\.hh\:mm')
Get-Volume -DriveLetter C
```

İlk iki sayı toplam ve boş bellektir, GB cinsinden. Bu iki alan KB verdiği için `1GB` değil `1MB` değerine bölünür. Üçüncü satır gün.saat:dakika olarak çalışma süresidir.

**Bash**

```bash
nproc
free -h
df -h /
uptime
```

### 2. Hazır betiği çalıştır

Depo klasöründe çalıştır. Betik salt okunurdur, seçenekleri [betik kartında](../../scripts/system/system-health.md) yazar.

**PowerShell**

```powershell
.\scripts\system\system-health.ps1
$rapor = .\scripts\system\system-health.ps1 -Json | ConvertFrom-Json
$rapor.FreeGB_C
```

**Bash**

```bash
bash scripts/system/system-health.sh
bash scripts/system/system-health.sh --json | python3 -m json.tool
```

PowerShell bloğunun son satırı yalnızca boş alan sayısını yazar. Metin kesmeden tek değere ulaştın, JSON'un faydası budur. `python3 -m json.tool` ise JSON'u denetler ve satırlara böler, bozuksa hata verir.

## Hız kazandıran kullanım

- En çok bellek kullanan beş süreç, PowerShell: `Get-Process | Sort-Object WS -Descending | Select-Object -First 5 Name, WS`
- Aynısı Bash'te: `ps aux --sort=-%mem | head -6`
- Belleği iki saniyede bir izle, Bash: `watch -n 2 free -h`. Çıkmak için `Ctrl+C`.

## Sık karşılaşılan sorunlar

- **Betik "çalıştırma devre dışı" diyor:** Yalnızca o çalıştırma için izin ver: `powershell -ep Bypass -File .\scripts\system\system-health.ps1`
- **`findstr` hiçbir şey bulmuyor:** `systeminfo` çıktısı Windows diline göre değişir. Önce süzmeden çalıştır, satırın adını gör.
- **WSL'de bellek az görünüyor:** WSL kendine ayrılan kadarını gösterir. Windows'un belleği için PowerShell kullan.

## Kendini dene

1. Kullanılan bellek yüzdesini hesapla. Görev Yöneticisi ile karşılaştır.
2. Raporu iki kez JSON olarak aynı dosyaya ekle. Dosyada kaç satır var, neden?
3. `df -h` ile `df -i` farkını bul. İkincisi neyi sayıyor?

## Betik görevin

- **Görev:** Mevcut sağlık betiğine toplam ve kullanılabilir belleği ekle.
- **Dosya:** `scripts/system/system-health.ps1` ve `.sh`. İstersen önce kopyası üzerinde çalış.
- **Gereksinimler:** İki yeni alan hem tabloda hem JSON'da görünür. Değerler GB cinsinden **sayıdır**, birim alan adında yazar. Eski alanların adı değişmez, çünkü onları okuyan başka betikler olabilir. Prova seçeneği eskisi gibi çalışır.
- **Bitti sayılması için:**
  1. Değerler `Get-CimInstance` veya `free` çıktısıyla uyuşur.
  2. JSON, `ConvertFrom-Json` veya `python3 -m json.tool` ile hatasız okunur.
  3. JSON'daki bellek değerleri tırnaksızdır ve noktalıdır.
  4. Betik kartındaki açıklama bellekten de söz eder.

<details>
<summary>İpuçları</summary>

- PowerShell: Betik `Win32_OperatingSystem` sınıfını zaten çağırıyor ama yalnızca `Caption` alanını saklıyor. Nesnenin tamamını saklarsan ikinci çağrı gerekmez.
- Bash: `free` sabit birimle de yazar, `free --help` içinde ara. Satır ve sütun seçmek için mevcut `awk` kullanımına bak. Ondalık işareti için `LC_ALL=C` konusunu araştır.
- Sıra: Önce değeri tek başına ekrana yazdır, sonra tabloya, en son JSON'a ekle.

</details>

---

- **Önceki:** [Dosya doğrulama ve betik güvenliği](../2-security/16-dosya-dogrulama.md)
- **Sonraki:** [Disk ve depolama](18-disk-depolama.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
