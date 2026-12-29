---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, hardware]
---

# 39. Güç, pil ve sıcaklık

Bu dersin sonunda pilinin ne kadar yıprandığını hesaplayacak, bilgisayarı uyutmayan nedeni arayacak ve ısınmanın hızı düşürüp düşürmediğini ölçeceksin.

## Neden önemli?

Yeni alındığında altı saat giden dizüstü artık iki saat gidiyor. Pil mi eskidi, çantada uyumuyor mu, yoksa fan mı tıkandı? Üçünün çözümü farklıdır. Ölçmeden pil değiştirirsen sorun aynen kalabilir.

## Güç, ısı ve hız nasıl bağlı?

```text
priz ya da pil -> güç planı -> işlemci hızı -> ısı -> fan
                                   ^            |
                                   +- çok sıcaksa hız düşer
```

İşlemci hızlandıkça daha çok güç çeker, çektiği gücün neredeyse tamamı ısıya döner. Soğutma yetişmezse işlemci kendini korumak için yavaşlar. Buna **ısıl kısma** denir. Bilgisayar bozulmaz, ama iş uzar.

- **Güç planı:** Ekranın ne zaman kapanacağı, ne zaman uyunacağı ve işlemcinin nasıl davranacağı gibi ayarların takımı.
- **Tasarım kapasitesi:** Pilin fabrikadan çıkarken tutması beklenen enerji.
- **Tam şarj kapasitesi:** Bugün doluyken gerçekten tuttuğu enerji. Pil eskidikçe azalır.
- **Döngü:** Toplamı bir tam doluluğa ulaşan boşalma. İki kez yarıya inmek bir döngü eder.

Yüzde göstergesi **bugünkü** kapasiteye göredir. Yıpranmış pil de yüzde 100 gösterir, yalnız o yüz daha küçüktür.

### Uyku türleri

| Tür | Ne olur? | Pil |
| :--- | :--- | :--- |
| S3 uyku | Bellek dışında çoğu parça kapanır | Az harcar |
| Modern Standby (S0) | Ekran kapanır, sistem telefon gibi çok düşük güçte sürer, ağda kalabilir | Arka plan işine göre değişir |
| Hazırda bekletme (S4) | Bellek diske yazılır, makine kapanır | Harcamaz sayılır |

Türü donanım ve Windows kurulumu belirler. Microsoft belgesine göre S3 ile Modern Standby arasında geçiş, Windows yeniden kurulmadan desteklenmez. İnternetteki kayıt defteri tariflerini uygulama. Çantada ısınan bir Modern Standby dizüstünde hazırda bekletme daha güvenlidir.

## Komutlar

| İş | CMD ve PowerShell | Bash |
| :--- | :--- | :--- |
| Güç planları | `powercfg /list` | `powerprofilesctl list` (kuruluysa) |
| Uyku türleri | `powercfg /a` | `cat /sys/power/mem_sleep` |
| Pil raporu | `powercfg /batteryreport` | `upower -d` |
| Son uyandıran | `powercfg /lastwake` | `journalctl -k -b -g 'PM: \|wakeup'` |
| Uyandırabilen aygıtlar | `powercfg /devicequery wake_armed` | `cat /proc/acpi/wakeup` |
| Uykuyu engelleyen | `powercfg /requests` (yönetici) | `systemd-inhibit --list` |
| Kurulu uyandırma sayacı | `powercfg /waketimers` (yönetici) | `systemctl list-timers` |

`mem_sleep` içinde `s2idle` Modern Standby'a, `deep` S3'e benzer. Köşeli parantez içindeki etkin olandır. `list-timers` bütün zamanlayıcıları gösterir. Makineyi yalnız `WakeSystem=` ayarı açık olan uyandırabilir.

## Uygulama

### 1. Uyku türünü bul

Tahmin et: Makinende S3 mü var, S0 mı?

```powershell
powercfg /list
powercfg /a
```

Üstte kullanılabilen türler, örneğin `Standby (S0 Low Power Idle)` ve `Hibernate`, altta kullanılamayanlar ve nedenleri yazar. Çıktı Windows dilindedir.

**Farklıysa:** Üst listede `S3` varsa klasik uyku kullanıyorsun. Plan listesinde yalnız "Dengeli" olması Modern Standby makinede olağandır.

### 2. Pil yıpranmasını hesapla

Rapor bulunduğun klasöre yazılır. Burada geçici klasöre, betiğin okuyabileceği XML biçiminde alınır. İçinde bilgisayar adı ve pilin seri numarası da vardır, dosyayı paylaşma.

Tahmin et: Pilin kaç döngü görmüş, yüzde kaçı gitmiş?

```powershell
$dosya = Join-Path $env:TEMP 'ders39-pil.xml'
try {
    powercfg /batteryreport /xml /output $dosya | Out-Null
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $dosya)) { 'Pil bulunamadı.' }
    else {
        $piller = @(([xml](Get-Content -LiteralPath $dosya -Raw)).BatteryReport.Batteries.Battery | Where-Object { $_ })
        if (-not $piller) { 'Pil bulunamadı.' }
        foreach ($p in $piller) {
            $tasarim = [double]$p.DesignCapacity; $dolu = [double]$p.FullChargeCapacity
            if ($tasarim -le 0) { 'Yıpranma denetlenemedi: tasarım değeri yok.'; continue }
            'Tasarım {0} mWh, tam şarj {1} mWh, döngü {2}' -f $tasarim, $dolu, $p.CycleCount
            'Yıpranma: %{0:N1}' -f ((1 - $dolu / $tasarim) * 100)
        }
    }
} finally { Remove-Item -LiteralPath $dosya -ErrorAction SilentlyContinue }
```

<details>
<summary>Beklenen çıktı</summary>

```text
Tasarım 84292 mWh, tam şarj 69985 mWh, döngü 141
Yıpranma: %17,0
```

</details>

**Farklıysa:** Masaüstünde "Pil bulunamadı." yazar. Eksi yıpranma da olabilir: yeni pil, tasarım değerinden fazlasını tutabilir. Döngü `0` ise üretici bu bilgiyi vermiyor olabilir.

İnsan gözüyle okumak için `/xml` yazma, HTML raporunda zaman içindeki kapasite geçmişi de vardır. Kapasite haftadan haftaya biraz oynar. Tek ölçüme değil, aylık gidişe bak.

### 3. Aynı hesabı Linux'ta yap

Çekirdek pili dosya olarak gösterir. Bazı piller enerjiyi (`energy_full`, mikrowatt saat), bazıları yükü (`charge_full`, mikroamper saat) yazar. İkisini birbirine bölme, hep aynı çifti kullan.

```bash
for d in /sys/class/power_supply/*/{energy,charge}_full_design; do
  [ -r "$d" ] && [ -r "${d%_design}" ] || continue
  tasarim="$(cat "$d")" dolu="$(cat "${d%_design}")"
  awk -v d="$tasarim" -v f="$dolu" \
    'BEGIN { if (d > 0) printf "Yıpranma: %%%.1f\n", (1 - f / d) * 100; else print "Denetlenemedi" }'
done
```

`${d%_design}` yolun sonundaki `_design` parçasını atar.

**Farklıysa:** Çıktı boşsa pil yoktur ya da kapasitesini bildirmiyordur. WSL sana sanal bir pil gösterir, kapasitesi gerçek değildir. Windows'taki sonuca güven.

### 4. Yük altında hıza bak

`PercentProcessorPerformance`, işlemcinin anma hızına göre ortalamasıdır: 100 anma hızı, üstü hızlanma. Blok bir çekirdeği on saniye çalıştırır, sonra kendisi durur.

Tahmin et: Yükte sayı artar mı, düşer mi?

```powershell
function Get-Hiz { (Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -Filter "Name='_Total'").PercentProcessorPerformance }
"Boşta: $(Get-Hiz)"
$yuk = Start-Job { $s = [Diagnostics.Stopwatch]::StartNew(); while ($s.Elapsed.TotalSeconds -lt 10) { } }
Start-Sleep -Seconds 4
"Yükte: $(Get-Hiz)"
$yuk | Wait-Job | Remove-Job
```

Tek doğru yanıt yoktur: güç planı, prizde olup olmaman ve çekirdek türleri sonucu değiştirir. Tek ölçüm ısınma kanıtı değildir. **Kısma nasıl anlaşılır?** Aynı ağır iş birkaç dakika sürerken hız önce yüksek, sonra düşük kalıyorsa ve fan sonuna kadar dönüyorsa ısıdan kuşkulan. İşlemci boşa çıkınca hızın düşmesi ise olağandır, güç tasarrufudur.

## Sıcaklığı okumak

Windows'ta işlemci sıcaklığını her makinede doğru veren yerleşik bir komut **yoktur**. Çok önerilen `MSAcpi_ThermalZoneTemperature` birçok makinede `Not supported` hatası verir, verdiğinde de işlemciyi değil kasadaki başka bir noktayı ölçüyor olabilir. Bu durumda "sıcaklık iyi" değil "denetlenemedi" yaz, üreticinin kendi aracına bak. NVIDIA ekran kartı üç kabukta da aynı komutla okunur: `nvidia-smi --query-gpu=temperature.gpu,clocks_event_reasons.hw_thermal_slowdown,clocks_event_reasons.sw_thermal_slowdown --format=csv`. Son iki sütunda `Active` görürsen kart o an ısı yüzünden yavaşlıyordur. Alan adını tanımayan eski sürücüde `nvidia-smi --help-query-gpu` listesine bak.

Linux'ta sıcaklık bölgeleri derecenin binde biriyle yazılır, `45000` 45 °C demektir:

```bash
grep -H . /sys/class/thermal/thermal_zone*/{type,temp} 2> /dev/null || echo 'Sıcaklık denetlenemedi.'
```

WSL'de "denetlenemedi" çıkar, sanal makine algılayıcıları görmez. Gerçek Linux'ta `lm-sensors` paketinin `sensors` komutu daha okunaklı bir liste verir. Güvenli sınır modele göre değişir, işlemcinin ya da kartın kendi belgesine bak.

## Uykuyu ne engelliyor?

Bir program, sürücü ya da servis "uyuma" isteği bırakabilir. Video oynatırken bu iyidir, unutulursa pil biter.

```bat
rem Yönetici gerekir (yalnızca okur, enerji raporu 60 saniye ölçer)
powercfg /requests
powercfg /waketimers
powercfg /energy /output "%TEMP%\enerji.html"
```

`/requests` altında bir ad görürsen önce o programı kapat. `/energy` ölçümünden önce açık programları kapat, raporun hata ve uyarılarını oku. Modern Standby makinede `powercfg /sleepstudy` (yönetici) uyku sırasında en çok neyin çalıştığını gösterir. İşin bitince raporu sil: `del "%TEMP%\enerji.html"`. Tersi de işine yarar. Uzun yedek sırasında Linux'un uyumasını engelle: `systemd-inhibit --what=sleep --why='Yedek' ./yedek.sh`. İş bitince engel kendiliğinden kalkar. SSH gibi uzak oturumda yetki isteyebilir.

## Güç planını değiştirme ve geri alma

Blok etkin planı saklar, yüksek başarım planına geçer, sen Enter'a basınca eskisine döner.

```powershell
# Sistemi değiştirir
$eski = [regex]::Match((powercfg /getactivescheme), '[0-9a-f-]{36}').Value
if (-not $eski) { throw 'Etkin güç planı okunamadı.' }
try {
    powercfg /setactive SCHEME_MIN
    powercfg /getactivescheme
    Read-Host 'İşini dene, geri almak için Enter'
} finally {
    powercfg /setactive $eski
    powercfg /getactivescheme
}
```

`SCHEME_MIN` "en az tasarruf" demektir. Listende o plan yoksa komut hata verebilir, etkin plana bak. Pencere yarıda kapandıysa ve önceki planın Dengeli idiyse `powercfg /setactive SCHEME_BALANCED` geri döndürür. Yüksek başarım tıkalı fanı düzeltmez, daha çok ısı üretir.

## Hız kazandıran kullanım

- Pil raporunu almadan bugünkü kapasite ve döngü (erişim reddedilirse yönetici terminalinde dene): `Get-CimInstance -Namespace root\wmi BatteryFullChargedCapacity` ve `BatteryCycleCount`.
- Prizde misin? `(Get-CimInstance -Namespace root\wmi BatteryStatus).PowerOnline`
- Ekran kartını iki saniyede bir izle: `nvidia-smi --query-gpu=temperature.gpu,power.draw --format=csv -l 2`. Çıkmak için `Ctrl + C`.

## Sık karşılaşılan sorunlar

- **`Win32_Battery` içinde kapasite boş:** Birçok makinede bu alanlar doldurulmaz. `EstimatedRunTime` içindeki `71582788` de süre değil, "prizdeyim, bilmiyorum" demektir. `powercfg` raporunu kullan.
- **`BatteryStaticData` "Generic failure" veriyor:** Pil sürücüsü bu sorguyu desteklemiyordur. Tasarım kapasitesini rapordan al.
- **Dizüstü ısınıyor, fan çok ses çıkarıyor:** Yatak ve battaniye üstünden kaldır, hava deliklerini aç, `Get-Process` ile yoran programı bul. Sürerse iç temizliği üreticinin servisine bırak.
- **Kasa ya da dokunmatik yüzey kabardı:** Pil şişmiş olabilir. Kullanmayı ve şarj etmeyi bırak, pili delme, sökmeye zorlama, yetkili servise götür.
- **Pil yüzde 80'de duruyor:** Üreticinin ya da Windows'un pil koruma sınırı açık olabilir. Arıza değildir.

## Kendini dene

1. Pilin tasarımda 50000 mWh, bugün 41000 mWh tutuyor. Yıpranma yüzde kaç? Göstergede kaç yazar?
2. `powercfg /lastwake` sonucunu olay günlüğüyle doğrula: System günlüğünde `Microsoft-Windows-Power-Troubleshooter` kaynağının 1 numaralı kaydı ne diyor?

## Betik görevin

- **Görev:** Pil sağlığını tek satırda özetle.
- **Dosya:** `scripts/hardware/battery-report.ps1` ve `.sh`
- **Gereksinimler:** Tasarım ve tam şarj kapasitesini, yıpranma yüzdesini, döngüyü yazar. Uyarı sınırı parametreyle değişir, varsayılanı 30. JSON çıktısı seçenektir. Seri numarası ve bilgisayar adı yazmaz. Hiçbir ayarı değiştirmez.
- **Bitti sayılması için:**
  1. Yüzde, `powercfg` HTML raporundaki iki sayıyla elle hesapladığına eşittir.
  2. Pilsiz makinede hata değil "pil yok" der ve belgelenmiş ayrı bir kodla çıkar.
  3. Okunamayan alan için `0` ya da "iyi" değil "denetlenemedi" yazar.
  4. Yarıda kesilse bile geçici klasörde rapor bırakmaz.

<details>
<summary>İpuçları</summary>

- Sıra: raporu al, pil var mı bak, sayıya çevir, sıfıra bölmeyi önle, hesapla, sınırla karşılaştır.
- PowerShell: `powercfg /batteryreport /xml`, `$LASTEXITCODE`, `[xml]`, `try` / `finally`, `ConvertTo-Json`.
- Bash: `/sys/class/power_supply/*/type`, `energy_full`, `charge_full`, `awk`. Linux'ta `cycle_count` için 0 ya da eksi değer "bilinmiyor" demektir.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [battery-report](../../scripts/hardware/battery-report.md).

---

- **Önceki:** [Disk sağlığı, bölüm ve bağlama](38-disk-sagligi-bolum.md)
- **Sonraki:** [Aygıtlar ve sürücüler](40-aygit-surucu.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
