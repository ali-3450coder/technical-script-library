---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 51. Performans ve paralel çalışma

Bu dersin sonunda betiğinin nerede zaman kaybettiğini ölçecek, gereksiz işi kaldıracak ve bekleyen işleri sınırlı sayıda yan yana yürüteceksin.

## Neden önemli?

Yüz adresi sırayla denetleyen betik, her yanıtı iki saniye beklerse üç dakikadan uzun sürer. Bilgisayar bu sürenin neredeyse tamamında boş durur. Ama yavaşlığın nedeni her zaman beklemek değildir. Önce nedeni bul, sonra çözümü seç.

## Önce ölç

Tahminle hızlandırma çoğunlukla yanlış satırı değiştirir. Sıra şudur: ölç, en yavaş bölümü bul, tek şeyi değiştir, yeniden ölç. Sonucun aynı kaldığını da denetle.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Süre ölç | Yok, önce ve sonra `echo %TIME%` | `Measure-Command { ... }` | `time komut` |
| Arka planda başlat | `start /b komut` | `Start-Job { ... }` | `komut &` |
| Bitmesini bekle | Yok | `Wait-Job` | `wait` |
| Sınırlı paralellik | Yok | `ForEach-Object -Parallel` (yalnız 7) | `xargs -P 4` |

CMD, başlattığı işlerin çıkış kodlarını toplayamaz. Bu iş için diğer iki kabuğu kullan.

Bash'te `time` üç süre verir: `real` duvar saatidir, `user` ve `sys` işlemcinin harcadığı süredir. `real` büyük, diğer ikisi küçükse betik bekliyordur ve paralellik işe yarar. `user` büyükse önce işi azalt.

## Gereksiz işi kaldır

**Bash, döngüde süreç başlatma.** `grep`, `cut`, `awk` ayrı programlardır. Döngünün her turunda birini çağırırsan her satır için yeni bir süreç açılır. Oysa bu araçlar bütün dosyayı tek geçişte okuyabilir.

```bash
d="$(mktemp -d)" && cd "$d"
for ((i = 1; i <= 1000; i++)); do echo "kullanici$i,$((i % 7))"; done > kayit.csv
her_satirda() {
  local n=0 satir
  while IFS= read -r satir; do [[ $(cut -d, -f2 <<< "$satir") == 3 ]] && n=$((n + 1)); done < kayit.csv
  echo "her satırda süreç: $n"
}
tek_gecis() { awk -F, '$2 == 3 { n++ } END { print "tek geçiş: " n + 0 }' kayit.csv; }
time her_satirda
time tek_gecis
cd / && rm -r -- "$d"
```

İki yol da 143 bulur. Denediğimiz makinede ilki yaklaşık 1 saniye, ikincisi 5 milisaniye sürdü. Senin sayıların farklı olur, önemli olan aradaki kattır.

Aynı nedenle küçük bir dosyayı değişkene `$(cat ayar.txt)` yerine `$(< ayar.txt)` ile oku. Bash dosyayı kendisi açar, `cat` süreci başlamaz.

**PowerShell, dizi ve kaynakta süzme.** Dizinin boyu sabittir. PowerShell 5.1'de `+=` her seferinde yeni bir dizi açıp bütün öğeleri kopyalar. Döngünün çıktısını doğrudan değişkene ver:

```powershell
function Measure-Ms([scriptblock]$Is) { [math]::Round((Measure-Command $Is).TotalMilliseconds) }
$adet = 10000
$null = Get-ChildItem $env:windir\System32   # disk önbelleğini ısıt
"+= ile ekleme     : $(Measure-Ms { $a = @(); foreach ($i in 1..$adet) { $a += $i } }) ms"
"döngüyü atama     : $(Measure-Ms { $a = foreach ($i in 1..$adet) { $i } }) ms"
"ForEach-Object    : $(Measure-Ms { $a = 1..$adet | ForEach-Object { $_ } }) ms"
"Where-Object süzme: $(Measure-Ms { Get-ChildItem $env:windir\System32 | Where-Object Name -like '*.exe' }) ms"
"-Filter ile süzme : $(Measure-Ms { Get-ChildItem $env:windir\System32 -Filter *.exe }) ms"
```

Windows PowerShell 5.1'de bir ölçüm sırayla 7055, 30, 283, 703 ve 82 milisaniye verdi.

- `foreach`, bellekteki listeyi hızlı dolaşır. `ForEach-Object` öğeleri birer birer alır, bu yüzden büyük bir dosyayı belleğe sığdırmadan işler. Küçük listede farkı düşünme, okunur olanı seç.
- `-Filter`, süzmeyi dosya sistemine yaptırır. `Where-Object` ise önce her dosya için nesne üretir.
- PowerShell 7.5 `+=` işlemini hızlandırdı. Betiğin 5.1'de de çalışacaksa döngüyü atamayı sürdür.

## Bash ile paralel çalışma

`xargs -P 4`, aynı anda en çok dört süreç çalıştırır. `-0` girdiyi boş (NUL) karakterden böler, boşluklu ad tek parça kalır. `-n1` her sürece bir argüman verir.

```bash
denetle() { sleep 1; echo "$1 tamam"; }
export -f denetle
time printf '%s\0' web posta 'dosya sunucusu' yedek |
  xargs -0 -n1 -P4 bash -c 'denetle "$1"' _
```

Dört saniyelik iş yaklaşık bir saniyede biter, satırların sırası her seferinde değişebilir. Değer, `bash -c` metninin içine değil sonuna argüman olarak verildi. Nedeni [sonraki derste](52-guvenli-betik.md). `export -f` fonksiyonu yeni Bash süreçlerine geçirir. Süreçlerden biri 1-125 arası bir kodla biterse `xargs` 123 koduyla çıkar, hangisinin bozulduğunu söylemez.

`&` komutu arka plana gönderir, `$!` onun süreç numarasını verir. Tek başına `wait` hepsini bekler ama hataları yutar ve 0 döndürür. Çıkış kodu için numarayla bekle:

```bash
denetle() { sleep 0.3; [[ $1 != posta ]]; }
declare -A isler=()
for ad in web posta yedek; do denetle "$ad" & isler[$ad]=$!; done
for ad in "${!isler[@]}"; do wait "${isler[$ad]}" || echo "$ad başarısız, kod $?"; done
```

Bu döngü yüz ad gelirse yüz süreç açar. `wait -n` herhangi bir işin bitmesini bekler ve onun kodunu verir. Bash 4.3 ister. Böylece biri bitmeden yenisi başlamaz:

```bash
denetle() { sleep "0.$1"; (( $1 % 4 != 0 )); }
d="$(mktemp -d)"
sinir=3 suren=0
for no in 1 2 3 4 5 6 7 8; do
  if (( suren >= sinir )); then wait -n || true; suren=$((suren - 1)); fi
  { kod=0; denetle "$no" || kod=$?; echo "$kod" > "$d/$no"; } & suren=$((suren + 1))
done
wait
echo "Hata sayısı: $( { grep -Lx 0 "$d"/* || true; } | wc -l )"
rm -r -- "$d"
```

4 ve 8 başarısız olur, sonuç 2'dir. `grep -Lx 0`, içinde yalnız `0` yazan satır bulunmayan dosyaları listeler. `wait -n` burada yalnız yer açar, sonucu her iş kendi dosyasına yazar. Kodu doğrudan `wait -n` ile sayma: Bash 5.2'de çok hızlı biten iş kaçabilir ve `wait -n` 127 verir.

## PowerShell ile paralel çalışma

`Start-Job` her iş için ayrı bir PowerShell süreci açar. 5.1'de de vardır, ama başlangıcı ağırdır: kısa işlerde sıralı çalışmaktan yavaş kalır. İş dışarıdaki değişkenleri görmez, değeri `-ArgumentList` ile ver.

```powershell
$sinir = 2
$isler = @()
foreach ($ad in 'web', 'posta', 'yedek') {
  $suren = @($isler | Where-Object State -eq 'Running')
  if ($suren.Count -ge $sinir) { $null = $suren | Wait-Job -Any }
  $isler += Start-Job -Name $ad -ArgumentList $ad -ScriptBlock {
    param($Ad)
    Start-Sleep -Seconds 1
    [pscustomobject]@{ Ad = $Ad; Tamam = ($Ad -ne 'posta') }
  }
}
$sonuc = $isler | Wait-Job | Receive-Job
$isler | Remove-Job
$sonuc | Format-Table Ad, Tamam
```

`Tamam` sütununda yalnız `posta` için `False` görürsün. `Remove-Job` yazmazsan biten işler oturumda durur.

**Yalnız PowerShell 7:** `$bekle = 1; 1..6 | ForEach-Object -Parallel { Start-Sleep $using:bekle; "is $_" } -ThrottleLimit 3`. Yeni süreç açmaz, aynı süreçte ayrı çalışma alanları kullanır. Sınırın varsayılanı 5'tir, dıştaki değişken `$using:` ile okunur.

## Karışan çıktı ve yarış durumu

Yarış durumu, sonucun işlerin sırasına bağlı kalmasıdır. Yirmi iş aynı dosyadaki sayıyı okuyup bir artırırsa çoğu aynı eski değeri okur:

```bash
d="$(mktemp -d)" && cd "$d"
echo 0 > sayac
for no in {1..20}; do
  { n="$(< sayac)"; sleep 0.1; echo "$((n + 1))" > sayac; echo tamam > "sonuc.$no"; } &
done
wait
echo "Ortak dosya: $(< sayac)"
echo "Ayrı dosyalar: $(cat sonuc.* | wc -l)"
cd / && rm -r -- "$d"
```

Ortak dosyada 20 yerine 1 ya da ona yakın bir sayı kalır, ayrı dosyalarda 20 sonuç vardır. **Her iş kendi sonucunu yazsın, birleştirmeyi en son tek süreç yapsın.** Ortak kaynak şartsa [49. dersteki](49-saglam-betik.md) kilidi kullan. Uzun çıktılar ekranda da birbirine karışabilir, aynı kural onu da çözer.

## Ne zaman paralel yapılmaz?

- **İşler aynı diski dolduruyorsa.** Özellikle dönen diskte birçok büyük kopya birbirini yavaşlatır.
- **Servisin istek sınırı varsa.** Paralel istek 429 kodunu hızlandırır. Sınırı küçük tut, başkasının sunucusunu yük altında bırakma.
- **İş çok kısaysa.** Süreci başlatmak işten uzun sürer.

Sınır için 4 ile başla, ölç, süre düşmeyince artırmayı bırak. İşlemci yoğun işte çekirdek sayısı iyi bir üst sınırdır: `nproc`, PowerShell'de `$env:NUMBER_OF_PROCESSORS`.

## Hız kazandıran kullanım

- `TIMEFORMAT='%R sn'` Bash'teki `time` çıktısını tek sayıya indirir.
- `find . -name '*.sh' -print0 | xargs -0 -n1 -P4 bash -n` bütün betiklerin sözdizimini yan yana denetler.

## Sık karşılaşılan sorunlar

- **`wait: pid ... is not a child of this shell`:** İşi `$( )` ya da boru hattı içinde, yani alt kabukta başlatmışsın. Aynı kabukta başlat ve bekle.
- **`Start-Job` içinde değişken boş:** `-ArgumentList` ya da `$using:ad` ile geçir.
- **`-Parallel` için `Parameter set cannot be resolved`:** PowerShell 5.1'desin. `Start-Job` kullan.

## Kendini dene

1. `xargs` örneğini `-P1`, `-P2` ve `-P4` ile ölç. Süreyi önce tahmin et.
2. `wait -n` örneğinde hangi numaranın başarısız olduğunu da yazdır. İpucu: numara dosyanın adındadır.
3. `Start-Job` örneğinde beklemeyi 100 milisaniyeye indir ve sıralı döngüyle karşılaştır. Hangisi kazandı, neden?

## Betik görevin

- **Görev:** Bir listedeki adresleri ya da sunucuları sınırlı paralellikle denetle.
- **Dosya:** `scripts/network/bulk-check.ps1` ve `.sh`
- **Gereksinimler:** Yalnız izinli olduğun adresleri içeren listeyi dosyadan okur, boş satırı ve `#` ile başlayanı atlar. Paralellik sınırı ve zaman aşımı seçenektir, sınırın makul bir üst değeri vardır. Metin ve JSON çıktı verir. Hepsi başarılıysa 0, biri başarısızsa 1, yanlış kullanımda 2 ile çıkar. PowerShell sürümü 5.1'de çalışır.
- **Bitti sayılması için:**
  1. Sınır 4 iken süre, sınır 1'e göre belirgin düşüyor ve aynı anda en çok 4 iş görünüyor.
  2. Aynı liste, sınır ne olursa olsun aynı sırada ve aynı sonuçla raporlanıyor.
  3. Yanıt vermeyen adres diğerlerini durdurmuyor.
  4. `Ctrl+C` sonrasında çalışan iş ve geçici dosya kalmıyor.

<details>
<summary>İpuçları</summary>

1. 28. dersteki `service-status` mantığını tek adresi denetleyen bir fonksiyona indir, sonra çoğalt. Her işe sıra numarası ver. Sonucu numarayla sakla, en son sıraya göre birleştir.
2. Bash: `mktemp -d`, `trap`, `wait -n`, `curl --max-time`. PowerShell: `Start-Job`, `Wait-Job -Any`, `Receive-Job`, `finally`.
3. Betikte `&` ile başlayan iş `Ctrl+C` sinyalini yok sayar. Her `$!` değerini bir dizide tut, `trap` ile çalışan temizlikte önce `kill` ile onları durdur. PowerShell'de süren işi `Remove-Job -Force` durdurup siler.

</details>

---

- **Önceki:** [Hata ayıklama ve günlük tutma](50-hata-ayiklama.md)
- **Sonraki:** [Güvenli betik yazma](52-guvenli-betik.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
