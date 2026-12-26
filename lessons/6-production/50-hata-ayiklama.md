---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 50. Hata ayıklama ve günlük tutma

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

`-x` her komutu, genişletmeden sonraki hâliyle standart hataya yazar. Adımları aynı terminalde sırayla çalıştır.

**1. İzle.** **Tahmin:** Üç komutluk fonksiyon kaç iz satırı bırakır?

```bash
d=$(mktemp -d) && cd "$d"
cat > ozet.sh <<'EOF'
satir_say() {
  local adet; adet="$(wc -l < "$1")"
  echo "$1: $adet"
}
satir_say "$1"
EOF
echo x > var.txt
PS4='+ satır $LINENO: ' bash -x ozet.sh var.txt 2> iz.txt; cat iz.txt
```

<details><summary>Beklenen</summary>

```text
var.txt: 1
+ satır 5: satir_say var.txt
+ satır 2: local adet
++ satır 2: wc -l
+ satır 2: adet=1
+ satır 3: echo 'var.txt: 1'
```

`++`, komutun `$( )` içinde çalıştığını gösterir. Satır başını `PS4` belirler, tek tırnak her satırda yeniden hesaplatır. **Farklıysa:** Satır numarası yoksa `root` hesabındasın, `PS4` satırını betiğe yaz.

</details>

**2. Hatanın yerini yazdır.** Önce olmayan dosyayı ver, sonra `ERR` tuzağını ekle. **Tahmin:** İlk çağrının çıkış kodu kaç?

```bash
bash ozet.sh yok.txt; echo "Kod: $?"
cat > siki.sh <<'EOF'
set -Eeuo pipefail
trap 'echo "Hata: satır $LINENO, kod $?, komut: $BASH_COMMAND" >&2' ERR
EOF
cat ozet.sh >> siki.sh
bash siki.sh yok.txt; echo "Kod: $?"
```

<details><summary>Beklenen</summary>

İlki dosyayı bulamaz ama `yok.txt: ` yazıp `Kod: 0` ile biter, son `echo` başarılıdır. İkincisi `Kod: 1` ile durur ve iki satır yazar, biri `$( )` içinden, biri dışından: `Hata: satır 4, kod 1, komut: wc -l < "$1"`.

</details>

**3. Bilerek boz.** `-E` harfini kaldır. **Tahmin:** Betik yine durur mu, yer bilgisi gelir mi?

```bash
sed -i 's/-Eeuo/-euo/' siki.sh; bash siki.sh yok.txt; echo "Kod: $?"
cd / && rm -r -- "$d"
```

<details><summary>Beklenen</summary>

`Kod: 1` ile durur ama `Hata:` satırı yoktur. `-E` olmazsa tuzak fonksiyonların içindeki hatada çalışmaz. Tuzak `-e` ile aynı istisnalara uyar: `if` ve `||` içinde `-E` olsa da sessiz kalır.

</details>

## PowerShell: hatanın izi ve kesme noktası

`$Error` listesinde en yeni hata `$Error[0]` olur. `ScriptStackTrace`, hataya hangi çağrılarla gelindiğini gösterir, hatanın yeri en üsttedir.

**1. Yerini bul.** **Tahmin:** Hata hangi satırda çıkar, nedeni hangi satırdadır?

```powershell
$f = "$env:TEMP\ders50.ps1"
@'
function Get-Ortalama($Sayilar) {
  $toplam = 0
  foreach ($s in $Sayilar) { $toplam += $s }
  $toplam / $Sayilar.Count
}
Get-Ortalama 4, 8
Get-Ortalama @()
'@ | Set-Content $f
try { & $f } catch { $_.Exception.Message; $_.ScriptStackTrace }
```

**2. Değerlere bak.** **Kesme noktası**, betiğin durup sana değerleri gösterdiği yerdir. `-Action` durmadan yazdırır:

```powershell
$nokta = Set-PSBreakpoint -Script $f -Line 4 -Action { Write-Host "toplam=$toplam, adet=$($Sayilar.Count)" }
try { & $f } catch { "Satır $($_.InvocationInfo.ScriptLineNumber) durdu." }
$nokta | Remove-PSBreakpoint; Remove-Item $f
```

<details><summary>Beklenen (iki adım)</summary>

Önce `6`, sıfıra bölme iletisi ve en üstte `line 4` olan iz. Sonra `toplam=12, adet=2` ve `toplam=0, adet=0`. Hata 4. satırda çıktı, nedeni 7. satırdaki boş liste. Düzeltme girdiyi denetlemektir.

</details>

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
| Zaman damgası | `Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'` | `date +%Y-%m-%dT%H:%M:%S%:z` (GNU) |
| Dosyaya ekle | `Add-Content -Encoding UTF8` | `>> dosya` |
| Ayrıca ekrana | `[Console]::Error.WriteLine()` | `tee -a dosya >&2` |
| Sistem günlüğüne | `Write-EventLog` (yalnız 5.1, kaynak kaydı yönetici ister) | `logger -t yedek -p user.err 'ileti'` |
| Oturumun tamamı | `Start-Transcript`, `Stop-Transcript` | `script` |

macOS/BSD `date` komutu `%:z` yerine iki noktasız `%z` (`+0300`) destekler; her yerde aynı yazım için UTC (`date -u +%Y-%m-%dT%H:%M:%SZ`) kullan. `logger` kaydını `journalctl -t yedek` ile okursun. `Start-Transcript` yazdığın komutları ve ekrandakileri kaydeder. 5.1'de `git` gibi bir programın doğrudan ekrana yazdığı satır eksik kalabilir, `git status | Out-Host` yazınca kaydolur.

- **Sır yazma.** Parola, anahtar ve kişisel veriyi günlüğe koyma. `set -x`, `Set-PSDebug` ve transcript değerleri açıkça yazar. Sır kullanan bölümden önce izlemeyi kapat.
- **Büyümeyi sınırla.** Her gün eklenen dosya sonunda diski doldurur. Linux'ta `logrotate` kullan ya da betik başlarken boyuta bak, sınırı aştıysa dosyayı `gunluk.1` yap ve yenisine başla.
- **Satırı koru.** Dışarıdan gelen metindeki satır sonunu boşlukla değiştir, yoksa sahte bir günlük satırı oluşabilir.

## Hız kazandıran kullanım

- Yalnız kuşkulu bölümü izle: `set -x; komut; set +x`. Kalan çıktı temiz kalır.
- Hangi değişiklik bozdu? `git bisect`, geçmişi ikiye bölerek hatayı getiren commit'i bulur.

## Sık karşılaşılan sorunlar

- **İzde değişken boş görünüyor:** Hata o satırda değil, değerin atandığı yerdedir. Geriye doğru git.
- **Elle çalışıyor, görevde çalışmıyor:** Ortam farklıdır. Betiğin başında klasörü, hesabı ve `PATH` değerini günlüğe yaz.
- **İzleme açılınca hata kayboluyor:** Zamanlamaya bağlı bir yarış durumu olabilir. 49. dersteki kilide bak.

## Kendini dene

1. `siki.sh` içinde `satir_say` çağrısını `if satir_say "$1"; then echo tamam; fi` yap, olmayan dosya ver. Neden `tamam` yazıyor?
2. Üç bozuk betikten biri için hatayı yakalayan bir test yaz. Düzeltmeden önce kalmalı, sonra geçmeli.

## Betik görevin

- **Görev:** Bütün betiklerinde kullanacağın günlük fonksiyonunu yaz.
- **Dosya:** `scripts/lib/gunluk.ps1` ve `scripts/lib/gunluk.sh`. 53. derste bunu ortak kütüphaneye taşıyacaksın.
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

- **Önceki:** [Sağlam betik: temizlik, kilit, yeniden deneme](49-saglam-betik.md)
- **Sonraki:** [Performans ve paralel çalışma](51-paralel-performans.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
