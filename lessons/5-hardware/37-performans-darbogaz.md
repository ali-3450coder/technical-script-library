---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, hardware]
---

# 37. Yavaşlığın nedenini bulma

Bu dersin sonunda yavaşlığın işlemciden mi, bellekten mi, diskten mi geldiğini ölçecek ve kendi oluşturduğun yükle kanıtlayacaksın.

## Neden önemli?

Bir program ağır çalışıyor, Görev Yöneticisi işlemci için %5 diyor. "İşlemci boş, sorun başka yerde" demek kolaydır. Oysa 20 mantıksal işlemcili bir makinede %5, bir çekirdeğin tamamen dolduğu anlamına gelebilir. Sayıyı görmek yetmez, ne saydığını bilmek gerekir.

## Darboğaz, kullanım ve kuyruk

Bir iş işlemciyi, belleği, diski, ağı ve ekran kartını kullanır. Bunlardan işi en çok bekleteni toplam süreyi belirler. Ona **darboğaz** denir. Başka bir parçayı hızlandırmak süreyi neredeyse hiç değiştirmez.

```text
Kasa A: kasiyer hep dolu, bekleyen yok       kullanım %100, kuyruk 0   sorun yok
Kasa B: kasiyer hep dolu, 12 kişi bekliyor   kullanım %100, kuyruk 12  darboğaz
Kasa C: kasiyer boş, müşteri cüzdan arıyor   kullanım %5,   kuyruk 0   iş başka yerde bekliyor
```

**Kullanım**, parçanın meşgul olduğu sürenin oranıdır, yüksek olması tek başına kötü değildir. **Kuyruk**, sıra bekleyen iştir. Yavaşlığı insan burada hisseder.

| Kaynak | Windows'ta bak | Linux'ta bak |
| :--- | :--- | :--- |
| İşlemci | `PercentProcessorTime`, `ProcessorQueueLength` | `vmstat` içinde `us`, `sy`, `r` |
| Bellek | `AvailableMBytes`, `PercentCommittedBytesInUse` | `free` içinde `available`, `vmstat` içinde `si`, `so` |
| Disk | `PercentIdleTime`, `CurrentDiskQueueLength` | `iostat -xz` içinde `r_await`, `w_await`, `aqu-sz` |
| Ağ | `Win32_PerfFormattedData_Tcpip_NetworkInterface` | `ip -s link` |

CMD'de bu değerler için dilden bağımsız bir araç yoktur, PowerShell kullan. İnternetteki örneklerin çoğu `Get-Counter` kullanır. Onun sayaç adları Windows diline göre değişir, İngilizce örnek Türkçe Windows'ta hata verebilir. CIM sınıflarının adları her dilde aynıdır. Ekran kartını `nvidia-smi` ölçer. Ağ için önce [20. dersteki](../3-sysadmin/20-ag-teshisi.md) testlere bak.

## Tek ölçüm yanıltır

Yük saniyeden saniyeye değişir. Doğrusu **örneklemedir**: eşit aralıklarla ölç, en düşük, ortalama ve en yüksek değeri yaz. Aynı ölçümü sorun **yokken** de al. Karşılaştıracağın sayı internetteki bir eşik değil, kendi makinenin sakin hâlidir. Araçların ilk satırı da tuzaktır. `vmstat` ve `iostat` ilk raporda, açılıştan beri geçen sürenin ortalamasını verir. Kararı ikinci rapordan başlat.

## Uygulama

Yükleri sen başlatırsın, hepsi en geç 8 saniye sonra kendiliğinden biter. Önce açık işini kaydet. Bash'te `&` ile başlayan işler için terminalin yazdığı `[1] 1234` gibi satırlar olağandır.

### 1. Sakin hâli örnekle

**Tahmin et:** Hiçbir şey yapmazken işlemci kullanımın kaç olur, hep aynı mı kalır?

```powershell
$ornek = 1..5 | ForEach-Object {
  $c = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
  $s = Get-CimInstance Win32_PerfFormattedData_PerfOS_System
  $b = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
  $d = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'"
  Start-Sleep -Seconds 1
  [pscustomobject]@{ Islemci = $c.PercentProcessorTime; Sira = $s.ProcessorQueueLength
    BosMB = $b.AvailableMBytes; DiskBos = $d.PercentIdleTime; DiskSira = $d.CurrentDiskQueueLength }
}
$ornek | Format-Table
$ornek | Measure-Object Islemci -Minimum -Average -Maximum | Format-Table Minimum, Average, Maximum
```

```bash
vmstat 1 5
```

<details><summary>Beklenen çıktı</summary>

```text
Islemci Sira BosMB DiskBos DiskSira
------- ---- ----- ------- --------
     21    1  2912      98        0
     23    0  2752      98        0
     40    0  2862      98        0
```

Beş ölçümün üçü burada. En düşük 21, ortalama 28,2, en yüksek 40 çıktı. Tek ölçüm alsaydın bunlardan birine inanacaktın. Ölçen komutun kendisi de işlemci kullanır.

`vmstat` sütunları: `r` çalışan ya da işlemci bekleyen, `b` girdi çıktı (çoğunlukla disk) bekleyen süreç sayısıdır. `us` programların, `sy` çekirdeğin (kernel) harcadığı süredir. `id` boş, `wa` disk beklenirken boş kalan işlemcidir. `si` ve `so` diskteki takas alanından belleğe ve bellekten takasa taşınan veridir.

</details>

### 2. Bir çekirdeği doldur

**Tahmin et:** Tek iş parçacıklı bir program bir çekirdeği tam doldurursa toplam kullanım kaç puan artar?

```powershell
$adet = (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
$is = '$son = (Get-Date).AddSeconds(8); while ((Get-Date) -lt $son) { }'
$yuk = Start-Process powershell -WindowStyle Hidden -PassThru -ArgumentList '-NoProfile', '-Command', $is
try {
  Start-Sleep -Seconds 2
  $p = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter "IDProcess=$($yuk.Id)"
  "Çekirdek ölçüsü: %$($p.PercentProcessorTime), makine ölçüsü: %$($p.PercentProcessorTime / $adet)"
} finally {
  if (-not $yuk.HasExited) { $yuk.Kill() }
  "Yük kapandı: $($yuk.WaitForExit(3000))"
}
```

```bash
yuk() { local son=$((SECONDS + 6)); while ((SECONDS < son)); do :; done; }
yuk & p=$!
top -b -d 2 -n 2 -p "$p" | tail -1
kill "$p"; wait "$p" || echo "Yük kapandı, kod: $?"
```

<details><summary>Beklenen çıktı</summary>

```text
Çekirdek ölçüsü: %88, makine ölçüsü: %4.4
Yük kapandı: True
   1149 ali       20   0    4764   2064   1780 R  97.0   0.0   0:02.15 bash
Yük kapandı, kod: 143
```

`PerfProc_Process` ve `top` bir mantıksal işlemciyi 100 sayar. Dördünü dolduran süreç 400 gösterir. Görev Yöneticisi bütün makineyi 100 sayar, karşılaştırmak için mantıksal işlemci sayısına böl. Program tek işlemcide sınıra dayanmışken makine boş görünür.

</details>

**Farklıysa:** `top` ilk raporu yanıltır, `-n 2` iki rapor alır, `tail -1` ikincisini seçer. `ps` içindeki `%cpu` ise sürecin açıldığından beri ortalamasıdır. Yükün iki güvencesi var: `finally` ölçüm hata verse de onu kapatır, içindeki süre sınırı terminal kapansa bile bitirir.

### 3. Kuyruk oluştur (Bash)

**Tahmin et:** İşlemci sayısının iki katı kadar yük başlatırsan `r` ve `us` ne gösterir?

```bash
yuk() { local son=$((SECONDS + 5)); while ((SECONDS < son)); do :; done; }
for ((i = 0; i < $(nproc) * 2; i++)); do yuk & done
vmstat 1 4
grep some /proc/pressure/cpu
wait
uptime
```

<details><summary>Beklenen çıktı</summary>

```text
 r  b   swpd   free   buff  cache   si   so    bi    bo   in   cs us sy id wa st gu
42  0      0 6155096  54252 1298544    0    0 10174  2601 1600    0  1  0 98  0  0  0
40  0      0 6161408  54260 1298572    0    0     0    84 6253 8798 88 12  0  0  0  0
some avg10=10.32 avg60=1.87 avg300=0.94 total=12622566
 03:07:38 up 10 min,  1 user,  load average: 0.41, 0.44, 0.37
```

İlk `vmstat` satırı açılıştan beri ortalamadır, bu yüzden `us` 0 görünür. `us` ve `sy` toplamı 100'de durur, daha yükseğe çıkamaz. Fazlalığı yalnız kuyruk anlatır: `r`, işlemci sayısının iki katıdır.

`/proc/pressure`, bir kaynağı beklerken geçen süreyi yüzde olarak verir. `some`, en az bir işin beklediği süredir. `avg10` son 10 saniyenin ortalamasıdır. Makinenin büyüklüğünü hesaba katman gerekmez, "sıra var mı?" sorusuna doğrudan yanıttır. `uptime` sonundaki yük ortalaması ağır tepki verir. Linux'ta disk bekleyen işleri de sayar: ortalama yüksek ama işlemci boşsa diske bak.

</details>

### 4. Önceliği değiştir

Darboğaz işlemciyse ve iş acele değilse onu kapatmak yerine önceliğini düşür. Öncelik yalnız **sıra varken** işe yarar. Linux'ta değerin adı nice'tır: -20 en öncelikli, 19 en az öncelikli.

**Tahmin et:** Aynı mantıksal işlemciyi paylaşan iki işten birine `nice` 10 verirsen süreyi nasıl bölüşürler?

```bash
taskset -c 0 timeout 5 bash -c 'while :; do :; done' &
taskset -c 0 nice -n 10 timeout 5 bash -c 'while :; do :; done' &
sleep 4
ps -C bash -o pid,ni,%cpu,args | grep 'while'
wait
```

<details><summary>Beklenen çıktı</summary>

`NI` 0 olan %85,5, 10 olan %9,2 aldı, yaklaşık dokuza bir. `taskset -c 0` ikisini de aynı işlemciye sabitler. Yoksa ayrı işlemcilere dağılırlar ve fark görünmez.

</details>

Çalışan sürecin değerini `renice -n 10 -p PID` değiştirir. Normal kullanıcı önceliği düşürebilir, geri yükseltmek yetki ister. PowerShell karşılığı `$yuk.PriorityClass = 'BelowNormal'` satırıdır, 2. adımdaki `try` içinde dene. `High` ve `RealTime` verme: belgeye göre ikincisi fareyi ve disk yazmayı bile aksatabilir.

## Karar tablosu

| Gördüğün | Darboğaz | İlk adım |
| :--- | :--- | :--- |
| Toplam yüksek, sıra uzun | İşlemci | En çok kullanan süreci bul, önceliğini düşür ya da kapat |
| Toplam düşük, bir süreç 100 | Tek iş parçacığı | Daha çok çekirdek çözmez, işi böl ya da programın ayarına bak |
| Boş bellek az, `si` ve `so` sürekli sıfırdan büyük | Bellek | Disk yoğun görünse de neden bellektir, büyük süreçleri kapat |
| `BosMB` az, taahhüt oranı 100'e yakın | Bellek | Büyük süreçleri kapat, kalıcıysa bellek ekle |
| Disk boş süresi 0'a yakın, sıra var | Disk | Yazan süreci bul, [disk sağlığına](38-disk-sagligi-bolum.md) bak |
| Ekran kartı 100, işlemci rahat | Ekran kartı | Çözünürlüğü ya da iş boyutunu düşür |
| Hepsi boş, iş yine yavaş | Ağ ya da başka bir program | Programın neyi beklediğini ara |

**Taahhüt oranı** (`PercentCommittedBytesInUse`), programlara söz verilen belleğin, fiziksel bellek ile takas dosyasının toplamına oranıdır. Bulguyu kanıtlamak için **tek şeyi** değiştir ve yeniden ölç. Şüpheli süreci kapattın, örnekler düzeldiyse neden büyük olasılıkla odur. Üç şeyi birden değiştirirsen hangisinin işe yaradığını bilemezsin.

## Hız kazandıran kullanım

- En çok işlemci kullanan beş süreç (100, bir mantıksal işlemcidir): `Get-CimInstance Win32_PerfFormattedData_PerfProc_Process | Where-Object Name -notin '_Total', 'Idle' | Sort-Object PercentProcessorTime -Descending | Select-Object -First 5 Name, IDProcess, PercentProcessorTime`
- Diskin bekleme süresi, `sysstat` paketiyle: `iostat -xzy 2 3`. `-y`, açılıştan beri olan ilk raporu atlar.
- Ekran kartını izle: `nvidia-smi --query-gpu=utilization.gpu,memory.used --format=csv -l 1`. Çıkmak için `Ctrl+C`.

## Sık karşılaşılan sorunlar

- **`AvgDisksecPerRead` hep 0:** CIM'in biçimlenmiş sınıfı bu alanı tam saniye verir, milisaniyeler kaybolur. Diskin hızlı olduğunu göstermez. Boş süreye ve sıraya bak.
- **`wa` düşük ama iş diski bekliyor:** Bekleyen tek süreç ancak bir işlemciyi "disk bekliyor" durumunda tutar, 20 işlemcide en çok %5 eder. `b` sütununa ve `/proc/pressure/io` dosyasına bak.
- **`%util` 100 ama disk yavaş değil:** SSD birçok isteği aynı anda işler. Meşgul olması dolduğu anlamına gelmez, bekleme süresine (`r_await`, `w_await`) bak.
- **WSL'de her şey boş, bilgisayar yavaş:** WSL Windows süreçlerini görmez, Windows'ta ölç.

## Kendini dene

1. 2. adımdaki yükü iki kopya başlat. Toplam kullanım kaç puan arttı? İkisini de kapattığını kanıtla.
2. Önce `findmnt -T "$HOME"` ile ev klasörünün gerçekten diske bağlı olduğunu doğrula (`/tmp` çoğu sistemde `tmpfs` olarak bellekte durur). Ardından `d="$(mktemp -d "$HOME/ders37.XXXXXX")"` ile açtığın klasöre girip (`cd "$d"`) `timeout 5 dd if=/dev/zero of=yuk.bin bs=64k count=4000 oflag=dsync` ile yaz, aynı anda `vmstat 1 4` çalıştır, sonra çıkıp klasörü sil (`cd / && rm -r -- "$d"`). `oflag=dsync` her parçanın diske inmesini bekletir. `b` ve `wa` ne gösterdi?
3. Yük ortalaması 8 olan iki makineden biri 4, diğeri 32 işlemcili. Hangisi rahat, neden?

## Betik görevin

- **Görev:** Belirli süre örnek alıp darboğaz adayını sayılarıyla yaz.
- **Dosya:** `scripts/hardware/bottleneck-sampler.ps1` ve `.sh`
- **Gereksinimler:** Örnek sayısı ve aralığı dışarıdan verilir. İşlemci, bellek ve disk için en düşük, ortalama ve en yüksek değeri yazar. En çok işlemci kullanan üç süreci gösterir. Salt okur, süreç kapatmaz, öncelik değiştirmez. Okunamayan kaynağa `denetlenemedi` der.
- **Bitti sayılması için:**
  1. Sakin makinede "belirgin darboğaz yok" der.
  2. 2. ve 3. adımdaki yükler sürerken işlemciyi gösterir, tek çekirdeğin dolmasını toplam doluluktan ayırır.
  3. `vmstat` ya da `iostat` ilk raporu sonuca karışmaz.
  4. `Ctrl+C` ile kesilince arkada süreç kalmaz.

<details><summary>İpuçları</summary>

- PowerShell: 1. adımdaki nesne ve `Measure-Object`. Dört CIM sorgusu bir saniyeyi geçebilir, aralığı buna göre hesapla.
- Bash: `vmstat 1 N` çıktısını `awk` ile oku, ilk veri satırını atla, sütunları başlıktaki adıyla bul.
- Kararı ayrı fonksiyona koy ki sahte sayılarla sınayabilesin.

</details>

---

- **Önceki:** [Donanım envanteri](36-donanim-envanteri.md)
- **Sonraki:** [Disk sağlığı, bölüm ve bağlama](38-disk-sagligi-bolum.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
