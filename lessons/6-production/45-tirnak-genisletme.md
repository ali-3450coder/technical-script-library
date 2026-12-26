---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 45. Tırnak, kaçış ve genişletme

Bu dersin sonunda kabuğun yazdığın satırı programa vermeden önce neye çevirdiğini bilecek ve en zor dosya adlarında bile bozulmayan komut yazacaksın.

## Neden önemli?

Betiğin aylarca çalıştı. Bir gün klasöre `eski rapor.txt` geldi ve `rm $dosya` satırı `eski` ile `rapor.txt` adlı iki ayrı dosyayı silmeye kalktı. Silme komutu doğruydu. Yanlış olan, kabuğun ona ne verdiğiydi.

## Kabuk önce çevirir, sonra çalıştırır

Program yazdığın satırı görmez. Kabuk satırdan bir **argüman listesi** çıkarır ve onu verir. Soru hep şudur: "Program kaç argüman aldı, her biri ne?" Bunu gösteren küçük bir araç yaz:

```bash
goster() { printf '%s argüman:' "$#"; for a in "$@"; do printf ' [%s]' "$a"; done; echo; }
ad='eski rapor.txt'
goster $ad; goster "$ad"; goster '$ad'
```

Çıktı `2 argüman: [eski] [rapor.txt]`, `1 argüman: [eski rapor.txt]` ve `1 argüman: [$ad]` olur. Tırnak programa gitmedi, yalnız kabuğa sınırı gösterdi.

## Bash'in genişletme sırası

**Genişletme**, kabuğun `$ad` ya da `*.txt` yerine gerçek değeri koymasıdır. Sırası sabittir:

1. Süslü parantez: `{1..3}`, `1 2 3` olur.
2. Soldan sağa birlikte: `~`, değişken `$ad`, hesap `$((2 + 3))`, komut sonucu `$(date)`.
3. **Sözcük bölme:** tırnaksız sonuç boşluk, sekme ve satır sonundan ayrılır.
4. Dosya adı: tırnaksız `*` ve `?` eşleşen adlara dönüşür.
5. Tırnaklar atılır.

`{1..$n}` çalışmaz, çünkü 1. adımda `$n` henüz açılmamıştır. Tırnaksız değişken ise değeri yerleştikten sonra 3. ve 4. adımdan da geçer: içindeki boşluk böler, içindeki `*` dosya adlarına dönüşür.

Çift tırnak `$` işaretini, `$(...)` ifadesinin eski yazımı olan ters tırnağı ve kaçış karakteri `\` işaretini açık bırakır; `~`, süslü parantez, bölme ve joker kapanır. Tek tırnak hepsini kapatır. Kural kısadır: **değişkeni ve `$(...)` ifadesini hep çift tırnağa al.** Atamada (`a=$b`) ve `[[ ]]` içinde bölme zaten olmaz.

## Bütün argümanlar: "$@"

Betiğe gelenleri başka komuta aktarırken yalnız bir yazım sınırları korur:

```bash
goster() { printf '%s argüman:' "$#"; for a in "$@"; do printf ' [%s]' "$a"; done; echo; }
aktar() { goster $*; goster "$*"; goster "$@"; }
aktar 'eski rapor.txt' not.txt
```

Sırayla `3`, `1` ve `2 argüman` yazar. Tırnaksız `$*` böler, `"$*"` hepsini tek metinde birleştirir, `"$@"` geldiği gibi verir. Tırnaksız `$@` de `$*` gibi böler. `"$*"` yalnız ileti yazarken işe yarar.

## Değişkenin parçasını almak

Bash değeri okurken düzenleyebilir. `yol=/veri/rapor.2026.txt` için:

| Yazım | Yaptığı iş | Sonuç |
| :--- | :--- | :--- |
| `${ad:-yok}` | Tanımsız ya da boşsa bunu ver | `yok` |
| `${yol##*/}` | Baştan, son `/` dahil at | `rapor.2026.txt` |
| `${yol%/*}` | Sondan, son `/` ve sonrasını at | `/veri` |
| `${yol%.*}` | Son uzantıyı at: `mv -- "$f" "${f%.txt}.md"` | `/veri/rapor.2026` |

`#` baştan, `%` sondan siler. Tek işaret en kısa, çift işaret en uzun eşleşmeyi alır. Desen jokerdir, düzenli ifade değildir. Uzantı yoksa `${yol%.*}` yanlış noktayı bulabilir: `/veri.d/not` için `/veri` verir. Önce `${yol##*/}` ile adı ayır.

## Tire ile başlayan ad

Tırnak bu sorunu çözmez. `-n` adlı dosya programa yine `-n` diye ulaşır ve program onu seçenek sanır. `--`, "bundan sonrası seçenek değil" demektir:

```bash
d=$(mktemp -d) && cd "$d"
echo 'merhaba' > ./-n
echo "yanlış: [$(cat "-n" < /dev/null)]"
echo "doğru:  [$(cat -- "-n")]"
cd / && rm -r -- "$d"
```

Çıktı `yanlış: []` ve `doğru:  [merhaba]` olur. `cat ./-n` de doğru çalışırdı. Her program `--` tanımaz, `./` ise dosya yollarında hep çalışır. Döngüyü de `for f in ./*` diye yaz. PowerShell komutlarında da `--` vardır: `Write-Output -- -ad`.

## PowerShell'de tırnak

PowerShell değişkeni açtıktan sonra **bölmez**: `Get-Item $ad` boşluklu adla çalışır. Oradaki tuzaklar başkadır.

```powershell
$k = Get-Item $env:WINDIR
"Yanlış: $k.Name"
"Doğru: $($k.Name)"
'Tek tırnakta $k açılmaz, tırnağın kendisi iki kez yazılır: Ali''nin'
@"
{ "klasor": "$($k.Name)", "ham": "`$k" }
"@
Write-Output 2+2
Write-Output (2+2)
```

- Çift tırnak yalnız değişkeni açar, `.Name` bölümünü düz metin sayar. Özellik için `$( )` gerekir. İlk satır `Yanlış: C:\WINDOWS.Name` gibi çıkar.
- **Kaçış karakteri** ters tek tırnaktır (backtick): `` `$ `` işaretin kendisi, `` `n `` yeni satır, `` `t `` sekmedir.
- **Here-string** `@"` ile satır sonunda açılır, satır başındaki `"@` ile kapanır, kapatanın önünde boşluk olamaz. İçindeki tırnaklar olduğu gibi kalır. `@'` ve `'@` ise değişkeni de açmaz.
- `Write-Output 2+2` ekrana `2+2` yazar. Komut adından sonra **argüman kipi** başlar, orada `+` düz karakterdir. Parantez **ifade kipine** döndürür ve sonuç `4` olur.

### Programlara tırnak geçirmek

Windows PowerShell 5.1, `curl.exe` gibi programa giden değerin **içindeki** çift tırnağı korumaz. Alan taraftaki sonucu gör:

```powershell
$dosya = Join-Path $env:TEMP 'goster45.ps1'
Set-Content $dosya '"$($args.Count) argüman: [$($args -join "] [")]"' -Encoding UTF8
$json = '{"ad":"ali"}'
powershell -NoProfile -ExecutionPolicy Bypass -File $dosya $json
powershell -NoProfile -ExecutionPolicy Bypass -File $dosya ($json -replace '"', '\"')
powershell -NoProfile -ExecutionPolicy Bypass -File $dosya --% "{\"ad\":\"ali veli\"}"
Remove-Item $dosya
```

Alıcı sırayla `{ad:ali}`, `{"ad":"ali"}` ve `{"ad":"ali veli"}` görür. İlkinde JSON bozuldu. `\"` çoğu programın anladığı kaçıştır, ama değerde boşluk da varsa 5.1 onu yine bölebilir. 5.1 boş argümanı da (`''`) hiç göndermez. `--%`, satırın kalanını yorumlamadan gönderir. Ondan sonra `$ad` açılmaz, yalnız `%TEMP%` biçimindeki ortam değişkenleri açılır. En sağlamı değeri hiç satıra koymamaktır: dosyaya yaz, `curl.exe --data '@govde.json'` ile ver.

PowerShell 7.3 bunu düzeltti: gömülü tırnak ve boş argüman korunur. Windows'ta `cmd.exe`, `find.exe`, `sqlcmd.exe`, `.bat`, `.cmd` ve `.vbs` gibi birkaç çağrı eski davranışta kalır. `\"` eklenmiş eski betik 7.3 ve sonrasında fazladan ters bölü gönderir, ayarı `$PSNativeCommandArgumentPassing` tutar.

## CMD'de kaçış

CMD'de `^` sonraki işaretin özel anlamını kaldırır, ama çift tırnak içinde düz karakterdir ve ekrana yazılır. Betikte `%` yazmak için `%%` gerekir. Bloğu `.bat` dosyası olarak çalıştır:

```bat
@echo off
setlocal enabledelayedexpansion
echo Tom ^& Jerry
set n=0
for %%i in (1 2 3) do (
  set /a n+=1 > nul
  echo Yanlis: %n%  Dogru: !n!
)
```

`%n%` bütün parantezli blok okunurken bir kez açılır ve üç satırda da `0` kalır. `!n!` **gecikmeli genişletmedir**, satır çalışırken okunur ve `1 2 3` verir. Bedeli var: bu ayar açıkken metindeki `!` işaretleri kaybolur. Adında `!` olabilen dosyaları işlerken ayarı kapat.

## Uygulama

Zor adlı dosyalar oluştur, yanlış ve doğru yazımı karşılaştır. İkinci blokta tuzak köşeli parantezdir.

```bash
d=$(mktemp -d) && cd "$d"
touch -- 'iki kelime.txt' '-n.txt' "ali'nin * notu.txt"
yanlis=0; for f in $(ls); do yanlis=$((yanlis + 1)); done
dogru=0; for f in ./*; do [[ -e $f ]] && dogru=$((dogru + 1)); done
echo "yanlış: $yanlis, doğru: $dogru"
cd / && rm -r -- "$d"
```

```powershell
$d = New-Item -ItemType Directory -Force (Join-Path $env:TEMP 'ders45')
[IO.File]::WriteAllText("$d\not[1].txt", 'x')
"yanlış: $(Test-Path "$d\not[1].txt")"
"doğru:  $(Test-Path -LiteralPath "$d\not[1].txt")"
Remove-Item -LiteralPath $d -Recurse
```

Bash `yanlış: 8, doğru: 3` yazar. `$(ls)` boşluklardan bölündü, addaki `*` da üç dosya adına açıldı. PowerShell önce `False`, sonra `True` verir: `[1]` joker sayılınca `not1.txt` arandı. Kesin adı hep `-LiteralPath` ile ver.

## Hız kazandıran kullanım

- **Çalıştırmadan gör:** `echo rm -- $dosya` yerine `printf '[%s]\n' rm -- $dosya` yaz. Argüman sınırları köşeli parantezle görünür.
- **Zorunlu değişken:** `rm -r -- "${hedef:?hedef boş}"/gecici`, `hedef` boşsa komutu hiç çalıştırmaz.

## Sık karşılaşılan sorunlar

- **`"~/notlar"` bulunamadı:** Tırnak `~` genişletmesini kapatır. `"$HOME/notlar"` yaz.
- **Seçenekleri tek değişkende tuttum, tırnaklayınca bozuldu:** `"-l -a"` tek argümandır. Çözüm tırnağı kaldırmak değil, dizi kullanmaktır. [Sonraki ders](46-veri-yapilari.md) bunu anlatır.

## Kendini dene

1. `x='*'` tanımla. `echo $x` ile `echo "$x"` neden farklı? Hangi adım çalıştı?
2. PowerShell'de `"Toplam: $liste.Count"` satırını düzelt. Bash'te `/veri/arsiv.tar.gz` yolundan yalnız `arsiv` bölümünü iki adımda çıkar.

## Betik görevin

- **Görev:** Başka betikleri bozabilecek dosya adlarını raporla. Hiçbir adı değiştirme.
- **Dosya:** `scripts/files/name-check.ps1` ve `scripts/files/name-check.sh`
- **Gereksinimler:** Girdi: bir klasör. Alt klasörler de taranır. Her sorunlu ad için neden ve yol yazılır: boşluk, tırnak, baştaki tire, joker işareti (`* ? [ ]`). Bir adda birden çok neden olabilir.
- **Bitti sayılması için:**
  1. Yukarıdaki zor adların hepsi doğru nedenle, birer kez raporlanıyor. Windows `*`, `?` ve `"` içeren ada izin vermez, onları Bash'te dene.
  2. Adı `-n` olan klasör argüman verilince de çalışıyor.
  3. Sorun yoksa çıkış kodu 0, varsa 1, klasör yoksa 2.
  4. Taramadan önceki ve sonraki dosya listesi aynı.

<details>
<summary>İpuçları</summary>

- Bash: `shopt -s globstar dotglob nullglob` ile `./**`, `${yol##*/}`, `[[ $ad == *' '* ]]`, `case`. `printf '%q\n' "$f"` adı kaçışlarıyla yazar.
- PowerShell: `Get-ChildItem -LiteralPath ... -Recurse -Force`, `-match`, `.StartsWith('-')`, `.Contains("'")`.
- Desende `[` ve `*` işaretinin kendisini aramak için kaçış gerekir. Sıra: girdi denetimi, tek adı sınayan fonksiyon, dolaşma, sayaç, çıkış kodu.

</details>

---

- **Önceki:** [Kapsayıcılar ve kaynak sınırı](../5-hardware/44-kapsayici-kaynak.md)
- **Sonraki:** [Diziler ve karma tablolar](46-veri-yapilari.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
