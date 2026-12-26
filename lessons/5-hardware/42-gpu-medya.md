---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, hardware]
---

# 42. Ekran kartını çalıştırma

Bu dersin sonunda ekran kartının ne yaptığını ölçecek, bir videoyu dönüştürüp kesecek ve aynı işi işlemciyle ekran kartında yarıştıracaksın.

## Neden önemli?

Telefonundan aldığın 4 GB'lık videoyu küçülteceksin. Bir program bunu yarım saatte, diğeri üç dakikada yapıyor. Hızlı olan ekran kartını kullanıyor. Ama çıkan dosya aynı kalitede mi? Bunu tahmin etmek yerine ölçeceksin.

## İçeride ne oluyor?

İşlemcide (CPU) az sayıda güçlü çekirdek vardır. Her biri farklı ve dallanan işi hızlı yapar. Ekran kartında (GPU) binlerce basit çekirdek vardır. Hepsi **aynı işlemi** farklı veriye uygular.

```text
CPU:  [çekirdek] [çekirdek] ... 8-24 tane, her biri ayrı iş
GPU:  [][][][][][][][][][][][] ... binlerce, hepsi aynı iş
      + NVENC, NVDEC              yalnız video yazan ve okuyan devreler
      + VRAM                      kartın kendi belleği
```

Bir resmin iki milyon pikselini aydınlatmak GPU işidir, pikseller birbirini beklemez. Bir betiğin satırları sırayla çalışır, kart onu hızlandırmaz. Veri önce VRAM'e taşınır. İş küçükse taşıma, kazancı yer.

Üç ayrı katmanı karıştırma:

| Katman | Görevi | Nasıl anlarsın? |
| :--- | :--- | :--- |
| Sürücü | Sistemin kartla konuşmasını sağlar, hepsi buna dayanır | `nvidia-smi` çalışıyor |
| CUDA | Programların NVIDIA çekirdeklerinde genel hesap yapmasını sağlar | Program "CUDA" ile derlenmiş |
| Donanım kodlayıcı | Çekirdeklerden ayrı bir devredir, video sıkıştırır | `ffmpeg` içinde `h264_nvenc` çalışıyor |

`nvidia-smi` çıktısındaki CUDA sürümü, **sürücünün desteklediği en yüksek** sürümdür. Geliştirme araçlarının kurulu olduğunu göstermez.

## Kartı izleme

`nvidia-smi` NVIDIA sürücüsüyle gelir ve üç kabukta aynıdır:

```powershell
nvidia-smi --query-gpu=name,driver_version,temperature.gpu,utilization.gpu,memory.used,memory.total --format=csv
nvidia-smi dmon -s u -c 3
```

```text
name, driver_version, temperature.gpu, utilization.gpu [%], memory.used [MiB], memory.total [MiB]
NVIDIA GeForce RTX 4060 Laptop GPU, 621.47, 42.52, 3 %, 528 MiB, 8188 MiB
```

- `--query-gpu` alanları seçer, `--format=csv,noheader,nounits` betik için sade sayı verir. Bütün alanlar: `nvidia-smi --help-query-gpu`.
- `-l 2` iki saniyede bir yineler, `Ctrl + C` ile durur. `dmon -c 3` üç ölçümden sonra kendiliğinden biter.
- `sm` ya da `utilization.gpu`, çekirdeklerde **iş bulunan zamanın** yüzdesidir, kartın gücünün ne kadarının kullanıldığı değildir. Video kodlarken bu sayı düşük kalabilir. O zaman `enc` ve `dec` sütunlarına bak.
- Yalın `nvidia-smi`, kartı kullanan süreçleri de listeler. Windows'ta süreç başına bellek çoğunlukla `N/A` olur. Bu "sıfır" değil, "okunamadı" demektir.

### AMD, Intel ve WSL

`nvidia-smi` yalnız NVIDIA içindir. Windows'ta bütün markalar için ortak sayaç vardır:

```powershell
Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion
Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine |
    Sort-Object UtilizationPercentage -Descending |
    Select-Object -First 5 Name, UtilizationPercentage | Format-Table -Wrap
```

`Name` içindeki `pid_` süreci, `engtype_3D` ya da `engtype_VideoEncode` kartın hangi bölümünün çalıştığını söyler. `Win32_VideoController` içindeki `AdapterRAM` alanına güvenme, 32 bitlik olduğu için 8 GB'lık kartı 4 GB gösterir.

Linux'ta AMD sürücüsü kullanımı dosyaya yazar: `cat /sys/class/drm/card*/device/gpu_busy_percent`. Intel için `intel_gpu_top` ayrıca kurulur. Bu dersteki süreler yalnız NVIDIA kart için geçerlidir.

**WSL**, Windows'taki NVIDIA sürücüsünü kullanır. WSL'e **ayrı Linux ekran kartı sürücüsü kurma**, çalışan bağlantıyı bozar. Araç PATH'te yoksa tam yolunu yaz: `/usr/lib/wsl/lib/nvidia-smi`. Burada bazı alanlar okunamayabilir.

## ffmpeg ile video

Bir `.mp4` dosyası kutudur. **Medya kapsayıcısı** (mp4, mkv) kutunun kendisi, **kodek** (H.264, AAC) içindeki görüntünün ve sesin sıkıştırma yöntemidir. **Bit hızı**, saniyede harcanan veridir ve boyutu belirler: 4 Mbit/sn x 60 sn / 8 = 30 MB.

Kutuyu değiştirmek saniye sürer ve kayıp yaratmaz. Kodeği değiştirmek görüntüyü baştan sıkıştırır: uzun sürer ve kalite düşer.

```powershell
# Sistemi değiştirir
winget install --id Gyan.FFmpeg -e
```

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt install ffmpeg
```

Kaldırmak için `winget uninstall --id Gyan.FFmpeg -e` ya da `sudo apt remove ffmpeg`. Kurulumdan sonra yeni terminal aç.

## Uygulama

Kendi videon gerekmez, ffmpeg yapay görüntü üretir. Boş bir klasör aç. Adımları aynı terminalde sırayla çalıştır.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Aç | `mkdir "%TEMP%\ders42" && cd /d "%TEMP%\ders42"` | `Set-Location (New-Item -ItemType Directory -Force "$env:TEMP\ders42")` | `d=$(mktemp -d) && cd "$d"` |
| En sonda sil | `cd /d "%TEMP%" && rmdir /s /q ders42` | `Set-Location $env:TEMP; Remove-Item ders42 -Recurse` | `cd / && rm -r -- "$d"` |

Bundan sonraki `ffmpeg` ve `ffprobe` satırları üç kabukta aynıdır.

**1. Üret ve tanı.** 10 saniyelik görüntü ve ses. `-qp 0` kayıpsız demektir. Sence dosyada kaç akış var?

```powershell
ffmpeg -v error -n -f lavfi -i testsrc2=size=1280x720:rate=30:duration=10 -f lavfi -i sine=duration=10 -c:v libx264 -preset ultrafast -qp 0 -c:a aac kaynak.mp4
ffprobe -v error -show_entries stream=codec_type,codec_name,width,height -show_entries format=duration,size,bit_rate -of default=noprint_wrappers=1 kaynak.mp4
```

<details>
<summary>Beklenen</summary>

İki akış: `h264` görüntü, `aac` ses. Süre 10 saniye, boyut 20 MB, bit hızı 16 Mbit/sn dolayında. Farklıysa: "Unknown encoder" iletisi, ffmpeg'in `libx264` olmadan derlendiğini söyler.

</details>

**2. Kutuyu değiştir.** `-c copy` akışları olduğu gibi taşır. Boyut ne kadar değişir? İkinci satır ne yapar?

```powershell
ffmpeg -v error -n -i kaynak.mp4 -c copy kutu.mkv
ffmpeg -v error -n -i kaynak.mp4 -c copy kutu.mkv
```

<details>
<summary>Beklenen</summary>

İlki bir saniyeden kısa sürer, boyut neredeyse aynıdır. İkincisi `already exists. Exiting.` yazar ve dosyaya dokunmaz. `-n` üzerine yazmayı yasaklar, `-y` sormadan üzerine yazar. Dikkat: ffmpeg 8.1 bu durumda da **0** koduyla çıktı. Betiğinde hedefin varlığını önceden kendin denetle.

</details>

**3. Kes ve sesi ayır.** 2,5'inci saniyeden başlayan 3 saniye. Hangi dosya büyük olur, neden?

```powershell
ffmpeg -v error -n -ss 2.5 -i kaynak.mp4 -t 3 -c copy hizli.mp4
ffmpeg -v error -n -ss 2.5 -i kaynak.mp4 -t 3 -c:v libx264 -crf 23 -c:a aac kesin.mp4
ffmpeg -v error -n -i kaynak.mp4 -vn -c:a copy ses.m4a
```

<details>
<summary>Beklenen</summary>

`hizli.mp4` 11 MB, `kesin.mp4` 1,2 MB dolayında. Video her kareyi tam saklamaz: tam kare (**anahtar kare**) arada bir gelir, gerisi yalnız farktır. `-c copy` önceki anahtar kareden başlamak zorundadır, fazlalığı dosyada kalır ve bazı oynatıcılarda görünür. Kareye tam oturan kesim yeniden kodlama ister. `-vn` görüntüyü atar, ses hiç bozulmaz.

</details>

**4. Yarıştır.** Aynı bit hızı, biri işlemci biri kart. Önce süreyi tahmin et. CMD'de `Measure-Command` yoktur, satırdaki `-v error` yerine `-benchmark` yazıp sondaki `rtime` değerini oku. Bash'te satırın başına `time` yaz.

```powershell
(Measure-Command { ffmpeg -v error -n -i kaynak.mp4 -an -c:v libx264 -b:v 3M cpu.mp4 }).TotalSeconds
(Measure-Command { ffmpeg -v error -n -i kaynak.mp4 -an -c:v h264_nvenc -b:v 3M gpu.mp4 }).TotalSeconds
Get-ChildItem cpu.mp4, gpu.mp4 | Select-Object Name, Length
```

**5. Kaliteyi ölç.** SSIM, videonun asıl kaynağa benzerliğidir, 1 birebir aynı demektir. Önce ölçülen, sonra kaynak yazılır:

```powershell
ffmpeg -hide_banner -nostats -i cpu.mp4 -i kaynak.mp4 -lavfi ssim -f null -
ffmpeg -hide_banner -nostats -i gpu.mp4 -i kaynak.mp4 -lavfi ssim -f null -
```

<details>
<summary>Beklenen</summary>

Bu makinede ölçülen (20 iş parçacıklı işlemci, dizüstü RTX 4060). Seninki farklı çıkar:

| Kodlayıcı | Süre | Boyut | SSIM |
| :--- | ---: | ---: | ---: |
| `libx264` | 5,3 sn | 3,78 MB | 0,9953 |
| `h264_nvenc` | 1,2 sn | 4,29 MB | 0,9950 |

Kart dört kat hızlı bitti. Ama aynı hedef bit hızına karşın %14 fazla yer harcadı ve kalitesi az da olsa düşük kaldı. Hız bedava gelmedi.

`SSIM` ile başlayan satırın sonundaki `All:` değerine bak. Farklıysa: "Cannot load nvcuda.dll" ya da "No capable devices" kartın ya da sürücünün kodlayıcıyı sunmadığını söyler.

</details>

**6. Temizle.** Tablodaki silme komutunu çalıştır.

## Sonucu doğru yorumlama

Yalnız süreyi karşılaştırmak yanıltır. Kodlayıcılar aynı bit hızında aynı kaliteyi vermez, `-crf 23` ile `-cq 23` de aynı kalite demek değildir. Adil karşılaştırmada birini sabit tut: aynı boyutta kaliteyi ya da aynı kalitede boyutu ölç.

- Yapay görüntü gerçek filme benzemez. Kararı kendi videondan aldığın 10-20 saniyeyle ver, gözünle de bak. İnsan gözüne SSIM'den daha yakın olan VMAF, `libvmaf` ile derlenmiş ffmpeg ister.
- Arşivlenecek video için yavaş ve verimli `libx264`, canlı yayın ve hızlı önizleme için kart uygundur.

Kodlayıcı adı markaya göre değişir: NVIDIA `h264_nvenc`, AMD `h264_amf`, Intel `h264_qsv`, Linux'ta AMD ve Intel için `h264_vaapi`. `ffmpeg -encoders` **derlenmiş** olanları listeler, kartında çalışacağını göstermez. Gerçek sınama bir saniyelik denemedir:

```powershell
ffmpeg -v error -f lavfi -i testsrc2=duration=1 -c:v h264_nvenc -f null -
"Kod: $LASTEXITCODE"
```

`0` çalışıyor demektir. Betiğin bu sınamayla karar verebilir.

## Hız kazandıran kullanım

- `ffmpeg -hwaccel cuda -hwaccel_output_format cuda -i a.mp4 -c:v h264_nvenc b.mp4` okumayı da kartta yapar, kareler VRAM'den çıkmaz.
- `h264_nvenc` için `-preset p7` kaliteyi, `p1` hızı öne alır.
- `ffprobe -v error -show_streams -of json a.mp4` betikte okunacak JSON verir.

## Sık karşılaşılan sorunlar

- **`nvidia-smi` bulunamadı:** NVIDIA kartı ya da sürücüsü yok. Kartın adını `Win32_VideoController` ile, Linux'ta `lspci` ile denetle.
- **Linux'ta Bash döngüsü ilk videodan sonra duruyor:** ffmpeg standart girdiyi okuyup dosya listesini yutar. `-nostdin` ekle.
- **Oynatıcı görüntüyü açmıyor:** Renk biçimi alışılmadık olabilir. `-pix_fmt yuv420p` ekle.

## Kendini dene

1. 90 dakikalık bir filmi 700 MB'a sığdırmak için toplam bit hızı kaç olmalı? Sesin 128 kbit/sn payını çıkar.
2. İkinci bir terminalde `nvidia-smi dmon -s u -c 10` çalışırken 60 saniyelik bir kaynağı kartla kodla. `sm` ile `enc` nasıl değişti?

## Betik görevin

- **Görev:** Bir klasördeki videoları toplu dönüştür.
- **Dosya:** `scripts/media/batch-convert.ps1` ve `.sh`
- **Gereksinimler:** Kaynak ve hedef klasör dışarıdan verilir. Prova modu her dosya için ne yapılacağını yazar, hiçbir dosya oluşturmaz. Kart kodlayıcısı gerçekten çalışıyorsa kullanılır, yoksa `libx264` seçilir ve bu yazılır. Kaynak silinmez, var olan hedefin üzerine yazılmaz.
- **Bitti sayılması için:**
  1. Boşluklu ve Türkçe adlı dosyalar dönüşüyor.
  2. Bozuk bir dosya raporda hata olarak görünüyor, diğerleri sürüyor, çıkış kodu 0 değil.
  3. Yarıda kesince hedefte gerçek adını taşıyan yarım video kalmıyor.
  4. İkinci çalıştırma bitmiş dosyaları atlıyor ve kaynakla hedefin süresini karşılaştırıyor.

<details>
<summary>İpuçları</summary>

- Sıra: araçları denetle, kodlayıcıyı bir saniyelik testle seç, listeyi çıkar, provaysa yaz ve bitir, değilse geçici ada kodla, `ffprobe` ile süreyi doğrula, adını değiştir.
- Geçici dosyanın uzantısı `.mp4` kalsın, yoksa ffmpeg medya kapsayıcısını adından anlayamaz.
- PowerShell: `Get-ChildItem -File`, `SupportsShouldProcess`, `$LASTEXITCODE`. Bash: `find -print0`, `read -d ''`, `-nostdin`.

</details>

---

- **Önceki:** [Sistem onarımı](41-sistem-onarimi.md)
- **Sonraki:** [Yerel yapay zekâ](43-yerel-yapay-zeka.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
