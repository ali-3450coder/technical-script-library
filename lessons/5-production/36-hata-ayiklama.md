---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, production]
---

# 36. Hata ayıklama ve günlük tutma

Bu dersin sonunda bir hatanın yerini tahminle değil kanıtla bulacak, sen yokken olanları okunur bir günlükten izleyeceksin.

## Neden önemli?

Betik yanlış sonuç veriyor. Rastgele bir satırı değiştirip yeniden çalıştırırsan bazen düzelir, ama nedenini bilmediğin hata geri döner. **Hata ayıklama**, hatanın yerini ve nedenini adım adım bulmaktır. Araçlar değişir, yöntem değişmez.

## Yöntem

1. **Yeniden üret.** Hatayı her seferinde çıkaran en kısa komutu ve girdiyi bul.
2. **Beklenti ile sonucu yaz.** "Çalışmıyor" değil, "3 bekliyorum, 0 geliyor".
3. **Daralt.** Ortadaki bir noktada değerlere bak. Orada doğruysa hata sonrasında, yanlışsa öncesindedir. Her bakışta alanın yarısı elenir.
4. **Varsayımı sına.** "Bu değişken boş" diyorsan yazdır. Her denemede tek şeyi değiştir.
5. **Nedeni düzelt.** Belirtiyi gizleyen `2> /dev/null` ya da boş `catch` düzeltme değildir.
6. **Test ekle.** Hatayı üreten girdi, 30. dersteki gibi kalıcı bir teste dönüşsün.

Hata iletisini önce **baştan** oku: dosya, satır numarası, neden. Sonraki iletiler çoğunlukla ilkinin sonucudur.

## Araçlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Çalıştırmadan sözdizimi | Yok | `Parser` (30. ders) | `bash -n betik.sh` |
| Satırları izle | `@echo off` satırını kaldır | `Set-PSDebug -Trace 1` | `bash -x betik.sh` |
| Yalnız bir bölümü izle | `echo on`, `echo off` | `Set-PSDebug -Trace 1`, `-Off` | `set -x`, `set +x` |
| Hatanın yeri | Yok | `$Error[0].ScriptStackTrace` | `trap '...' ERR` |
| Bir satırda dur | `pause` | `Set-PSBreakpoint` | `read -r -p 'Devam: '` |

CMD'de izlenen satırlar değişkenlerin değeriyle görünür. Pencere hemen kapanıyorsa betiği çift tıklamadan, açık bir CMD penceresinden çalıştır.

## Bash: izleme ve ERR

`-x` her komutu, genişletmeden sonraki hâliyle standart hataya yazar. Satır başındaki `+` işareti `PS4` değişkeninden gelir. Tek tırnakla yazarsan her satırda yeniden hesaplanır ve satır numarasını gösterebilir:

```bash
d=$(mktemp -d) && cd "$d"
cat > ozet.sh <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "Hata: satır $LINENO, kod $?, komut: $BASH_COMMAND" >&2' ERR
PS4='+ satır $LINENO: '
satir_say() {
  local adet; adet="$(wc -l < "$1")"
  echo "$1: $adet"
}
echo x > var.txt
set -x
satir_say var.txt
set +x
ls yok.txt 2> /dev/null
echo 'Bu satır çalışmaz.'
EOF
bash ozet.sh 2> iz.txt || echo "Kod: $?"
cat iz.txt
cd / && rm -r -- "$d"
```

```text
var.txt: 1
Kod: 2
+ satır 11: satir_say var.txt
+ satır 6: local adet
++ satır 6: wc -l
+ satır 6: adet=1
+ satır 7: echo 'var.txt: 1'
+ satır 12: set +x
Hata: satır 13, kod 2, komut: ls yok.txt 2> /dev/null
```

`++`, komutun `$( )` içinde çalıştığını gösterir. İzi dosyaya almak normal çıktıdan ayırır. `trap ... ERR`, `-e` ile aynı istisnalara uyar: `if` ve `||` içinde sessiz kalır. `-E` olmazsa fonksiyonların içindeki hatada çalışmaz.

## PowerShell: hatanın izi ve kesme noktası

`$Error` listesinde en yeni hata `$Error[0]` olur. `ScriptStackTrace`, hataya hangi çağrılarla gelindiğini gösterir, hatanın yeri en üsttedir. **Kesme noktası**, betiğin durup sana değerleri gösterdiği yerdir:

```powershell
$f = "$env:TEMP\ders36.ps1"
@'
function Get-Ortalama($Sayilar) {
  $toplam = 0
  foreach ($s in $Sayilar) { $toplam += $s }
  $toplam / $Sayilar.Count
}
Get-Ortalama 4, 8
Get-Ortalama @()
'@ | Set-Content $f
$nokta = Set-PSBreakpoint -Script $f -Line 4 -Action {
  Write-Host "satır 4: toplam=$toplam, adet=$($Sayilar.Count)"
}
try { & $f } catch {
  "Satır $($Error[0].InvocationInfo.ScriptLineNumber): $($Error[0].Exception.Message)"
  $Error[0].ScriptStackTrace
}
$nokta | Remove-PSBreakpoint; Remove-Item $f
```

İkinci çağrıda `toplam=0, adet=0` görürsün: neden, boş listede sıfıra bölmedir. Hata 4. satırda çıktı, ama düzeltme girdiyi denetlemektir.

`-Action` yazmazsan betik o satırda durur ve `[DBG]` istemi açılır. `s` sonraki satıra gider, `c` sürdürür, `k` çağrı yığınını gösterir, `q` bırakır. `$toplam` yazınca değerini görürsün. Betiğin içine yazılan `Wait-Debugger` aynı istemi açar. Bunlar etkileşimlidir. İş bitince o satırı sil, yoksa zamanlanmış görev orada bekler.

Kalıcı ayrıntılar için `Write-Verbose` ve `Write-Debug` yaz. Normalde görünmezler. `CmdletBinding` olan betikte `-Verbose` ilkini açar. `-Debug` ikincisini açar, ama 5.1'deki etkileşimli kullanımda her iletide onay sorar. Sormadan görmek için `$DebugPreference = 'Continue'` yaz.

## Uygulama: hatayı sen bul

Üç betik de hata iletisi vermez, ama sonuç yanlıştır. Yöntemi uygula: beklentiyi yaz, izle, nedeni bir cümleyle söyle, düzelt. Yanıtı sonra aç.

**1. Bash.** Beklenen `Toplam: 3`, gelen `Toplam: 0`.

```bash
toplam=0
printf '1\n2\n' | while read -r sayi; do toplam=$((toplam + sayi)); done
echo "Toplam: $toplam"
```

**2. PowerShell.** 9'dan büyük değer sayısı 1 olmalı, 0 geliyor.

```powershell
$f = New-TemporaryFile
Set-Content $f '10', '7'
"Büyük: $(@(Get-Content $f | Where-Object { $_ -gt 9 }).Count)"
Remove-Item $f
```

**3. CMD.** Beklenen `Sayi: 2`, gelen `Sayi: 1`.

```bat
set "SAYI=1"
if "%SAYI%"=="1" (
  set "SAYI=2"
  echo Sayi: %SAYI%
)
```

<details>
<summary>Yanıtlar</summary>

1. Borunun sağındaki döngü alt kabukta çalışır, `toplam` dışarı dönmez. `bash -x` artışı gösterir, son satırda 0 görünür. Döngüyü `done < <(printf '1\n2\n')` ile besle.
2. Dosyadan gelen değer metindir. Karşılaştırmanın türünü soldaki belirler, `'10'` alfabe sırasında `'9'` değerinden küçüktür. `$_.GetType().Name` bunu gösterir. `[int]$_ -gt 9` yaz.
3. Parantezli blok çalışmadan önce bütünüyle okunur, `%SAYI%` o anda 1 olur. `setlocal enabledelayedexpansion` ve `!SAYI!` kullan.

</details>

## Günlük tutma

Günlük, sen yokken olanın kaydıdır. İyi bir satır üç soruyu yanıtlar: ne zaman, ne kadar önemli, ne oldu?

```text
2026-12-25T09:00:01+03:00 BILGI yedek basladi kaynak=/home/ali/belgeler
2026-12-25T09:00:07+03:00 HATA hedefe yazilamadi kod=1
```

Bu yazım, saat farkı (`+03:00`) aynı kaldıkça metin olarak da doğru sıralanır. Farklı saat dilimlerinden ya da yaz saatine geçen makinelerden günlük topluyorsan UTC yaz: `date -u +%Y-%m-%dT%H:%M:%SZ`. Düzeyler genelde `AYRINTI`, `BILGI`, `UYARI`, `HATA` olur. Eşiği `BILGI` yapınca `AYRINTI` satırları yazılmaz. Günlük ileti sayılır, ekrana yazılacaksa standart hataya gider.

| Parça | PowerShell | Bash |
| :--- | :--- | :--- |
| Zaman damgası | `Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'` | `date +%Y-%m-%dT%H:%M:%S%:z` |
| Dosyaya ekle | `Add-Content -Encoding UTF8` | `>> dosya` |
| Ayrıca ekrana | `[Console]::Error.WriteLine()` | `tee -a dosya >&2` |
| Sistem günlüğüne | `Write-EventLog` (yalnız 5.1, kaynak kaydı yönetici ister) | `logger -t yedek -p user.err 'ileti'` |
| Oturumun tamamı | `Start-Transcript`, `Stop-Transcript` | `script` |

`logger` kaydını `journalctl -t yedek` ile okursun. `Start-Transcript` yazdığın komutları ve ekrandakileri kaydeder. 5.1'de `git` gibi bir programın doğrudan ekrana yazdığı satır eksik kalabilir, `git status | Out-Host` yazınca kaydolur.

- **Sır yazma.** Parola, anahtar ve kişisel veriyi günlüğe koyma. `set -x`, `Set-PSDebug` ve transcript değerleri açıkça yazar. Sır kullanan bölümden önce izlemeyi kapat.
- **Büyümeyi sınırla.** Her gün eklenen dosya sonunda diski doldurur. Linux'ta `logrotate` kullan ya da betik başlarken boyuta bak, sınırı aştıysa dosyayı `gunluk.1` yap ve yenisine başla.
- **Satırı koru.** Dışarıdan gelen metindeki satır sonunu boşlukla değiştir, yoksa sahte bir günlük satırı oluşabilir.

## Hız kazandıran kullanım

- Betiğe dokunmadan satır numaralı iz: `PS4='+$LINENO: ' bash -x betik.sh 2> iz.txt`. `root` hesabında `PS4` ortamdan alınmaz, betiğe yaz.
- Hangi değişiklik bozdu? `git bisect`, geçmişi ikiye bölerek hatayı getiren commit'i bulur.

## Sık karşılaşılan sorunlar

- **İzde değişken boş görünüyor:** Hata o satırda değil, değerin atandığı yerdedir. Geriye doğru git.
- **Elle çalışıyor, görevde çalışmıyor:** Ortam farklıdır. Betiğin başında klasörü, hesabı ve `PATH` değerini günlüğe yaz.
- **İzleme açılınca hata kayboluyor:** Zamanlamaya bağlı bir yarış durumu olabilir. 35. dersteki kilide bak.

## Kendini dene

1. `ozet.sh` içindeki `-E` harfini sil, `satir_say` fonksiyonunu olmayan dosyayla çağır. `trap` ne yapıyor?
2. Üç bozuk betikten biri için hatayı yakalayan bir test yaz. Düzeltmeden önce kalmalı, sonra geçmeli.

## Betik görevin

- **Görev:** Bütün betiklerinde kullanacağın günlük fonksiyonunu yaz.
- **Dosya:** `scripts/lib/gunluk.ps1` ve `scripts/lib/gunluk.sh`. 39. derste bunu ortak kütüphaneye taşıyacaksın.
- **Gereksinimler:** Düzey ve ileti alır. Satırı zaman damgasıyla dosyaya, istenirse ekrana yazar. En düşük düzey ve dosya yolu ayarlanabilir. Dosya sınırı aşınca eskisini tek yedek olarak saklar.
- **Bitti sayılması için:**
  1. Ekran açıkken bile betiğin standart çıktısında yalnız veri vardır.
  2. Eşik `UYARI` iken `BILGI` satırı hiçbir yere yazılmaz.
  3. İçinde satır sonu olan ileti günlükte tek satırdır, Türkçe harfler bozulmaz.
  4. Günlük klasörü yoksa ne olacağı yardımda yazılıdır ve öyle davranır.

<details>
<summary>İpuçları</summary>

- Bash: `printf`, `date`, `case`, `declare -A`, `source`. PowerShell: `ValidateSet`, `Add-Content`, `[Console]::Error.WriteLine`, `Move-Item`.
- Sıra: düzeyi sayıya çevirip eşiğe bak, biçimlendir, boyuta bak, dosyaya yaz, ekrana yaz.

</details>

---

- **Önceki:** [Sağlam betik: temizlik, kilit, yeniden deneme](35-saglam-betik.md)
- **Sonraki:** [Performans ve paralel çalışma](37-paralel-performans.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
