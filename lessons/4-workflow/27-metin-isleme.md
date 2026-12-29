---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 27. İleri metin işleme

Bu dersin sonunda metinde desen arayacak, CSV'den sütun seçip toplam alacak ve birçok dosyayı önizleyerek değiştireceksin.

## Neden önemli?

Elli ayar dosyasında eski sunucu adı geçiyor. Hepsini elle açmak uzun, körlemesine değiştirmek tehlikeli. Doğru sıra şudur: bul, önizle, yedekle, değiştir, doğrula.

## Düzenli ifade

Düzenli ifade (regex), sabit bir kelime yerine bir desen tarif eder.

| Desen | Anlamı | Örnek |
| :--- | :--- | :--- |
| `^` ve `$` | Satır başı ve sonu | `^hata` satır `hata` ile başlar |
| `.` | Herhangi bir karakter | `k.t` hem `kat` hem `kot` bulur |
| `[0-9]` | Kümeden bir karakter | Bir rakam |
| `*` | Öncekinden sıfır ya da daha çok | `ab*` |
| `+` | Öncekinden en az bir | `[0-9]+` |
| `{4}` | Tam dört kez | `[0-9]{4}` yıl gibi |
| `(a\|b)` | Biri ya da diğeri | `(hata\|uyari)` |
| `\.` | Noktanın kendisi | `example\.com` |

Son satırdaki ters bölü önemlidir. `example.com` deseni `exampleXcom` metnini de bulur.

`findstr /r` yalnız `^ $ . [ ] *`, kelime sınırı için `\<` ve `\>`, bir de işaretin kendisi için `\` tanır. `+`, `{4}` ve `|` yoktur.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Desenle ara | `findstr /n /r "^2026" a.log` | `Select-String '^2026' a.log` | `grep -nE '^2026' a.log` |
| Yalnız eşleşeni al | Yok | `(Select-String '[0-9]+' a.log -AllMatches).Matches.Value` | `grep -oE '[0-9]+' a.log` |
| Metin uyuyor mu? | Yok | `'port 8080' -match '[0-9]+'` | `[[ 'port 8080' =~ [0-9]+ ]]` |
| Ekranda değiştir | Yok | `(Get-Content a.log) -replace 'eski','yeni'` | `sed 's/eski/yeni/g' a.log` |
| Sütun seç | `for /f` | `Import-Csv a.csv \| Select-Object ad` | `awk -F, '{print $1}' a.csv` |

Bu komutların hiçbiri dosyayı değiştirmez, sonucu ekrana yazar. PowerShell'de `-match` başarılıysa bulunan metin `$Matches[0]` içindedir. PowerShell'de `Select-String`, `-match` ve `-replace` büyük küçük harfe bakmaz, `grep` ve `sed` bakar. Aynı davranış için `Select-String -CaseSensitive`, `-cmatch` ve `-creplace` kullan.

`sed 's/eski/yeni/g'` dört parçadır: `s` değiştir, `eski` desen, `yeni` yerine gelecek, `g` satırdaki hepsi.

## Uygulama 1: CSV'den sütun ve toplam

`adet` ile `fiyat` sütunlarını çarpıp toplayacaksın. İki satır var: 3 x 10 ve 2 x 25. **Tahmin:** Toplam kaç, ekrana kaç ürün satırı gelir?

**CMD:** Bu bloğu `toplam.cmd` adıyla kaydedip çalıştır. Pencereye doğrudan yazarsan `%%a` yerine `%a` kullan. `set /a` yalnız tam sayı hesaplar.

```bat
cd /d %TEMP%
echo urun,adet,fiyat> satis.csv
echo kalem,3,10>> satis.csv
echo defter,2,25>> satis.csv
set toplam=0
for /f "skip=1 tokens=1-3 delims=," %%a in (satis.csv) do (
    echo %%a %%b
    set /a toplam+=%%b*%%c > nul
)
echo Toplam: %toplam%
del satis.csv
```

**PowerShell**

```powershell
Set-Location $env:TEMP
Set-Content satis.csv 'urun,adet,fiyat', 'kalem,3,10', 'defter,2,25'
$satirlar = Import-Csv satis.csv
$satirlar | Select-Object urun, adet
$toplam = 0; foreach ($s in $satirlar) { $toplam += [int]$s.adet * [int]$s.fiyat }
"Toplam: $toplam"
Remove-Item satis.csv
```

**Bash**

```bash
d=$(mktemp -d) && cd "$d"
printf 'urun,adet,fiyat\nkalem,3,10\ndefter,2,25\n' > satis.csv
awk -F, 'NR > 1 { print $1, $2 }' satis.csv
awk -F, 'NR > 1 { toplam += $2 * $3 } END { print "Toplam:", toplam }' satis.csv
cd / && rm -r -- "$d"
```

<details><summary>Beklenen</summary>

İki ürün satırı ve üçünde de `Toplam: 80`. **Farklıysa:** Başlık satırı da hesaba girmiş olabilir, `skip=1` ya da `NR > 1` koşuluna bak.

</details>

`awk` satırı sütunlara böler: `-F,` ayırıcı, `$1` ilk sütun, `NR > 1` başlığı atla, `END` dosya bitince çalışır. CMD'de `for /f` dosyayı satır satır okur: `skip=1` başlığı atlar, `delims=,` virgülden böler, `tokens=1-3` ilk üç sütunu sırayla `%%a`, `%%b` ve `%%c` içine koyar.

**Bilerek boz.** Ürün adına virgül koy. **Tahmin:** 3 x 10 için `awk` yine 30 mu der?

```bash
printf '"Kalem, mavi",3,10\n' | awk -F, '{ print "Sütun 2:", $2; print "Toplam:", $2 * $3 }'
```

<details><summary>Beklenen</summary>

`Sütun 2:  mavi"` ve `Toplam: 0`. Sütunlar kaydı, sayı olmayan metin sıfır sayıldı ve hiçbir hata çıkmadı. `awk -F,` ve `for /f` tırnağı tanımaz, `Import-Csv` tanır. Böyle dosyada PowerShell ya da bir CSV kütüphanesi kullan.

</details>

## Uygulama 2: Toplu değiştirme

İki ayar dosyasında `eski.example.com` adını değiştireceksin. CMD'nin yerleşik değiştirme komutu yok, orada `findstr` ile ara, değiştirmeyi PowerShell'e bırak. Bir kabuk seç, adımları aynı pencerede sırayla çalıştır.

### 1. Kur

```powershell
$d = Join-Path $env:TEMP 'ders27'; New-Item -ItemType Directory -Force $d | Out-Null; Set-Location $d
Set-Content a.conf 'sunucu=eski.example.com', 'port=8080'
Set-Content b.conf 'sunucu=eski.example.com', 'port=9090'
$desen = 'eski\.example\.com'; $yeni = 'yeni.example.com'
```

```bash
d=$(mktemp -d) && cd "$d"
printf 'sunucu=eski.example.com\nport=8080\n' > a.conf
printf 'sunucu=eski.example.com\nport=9090\n' > b.conf
```

### 2. Önizle

**Tahmin:** Kaç satır değişecek, `port` satırları görünecek mi?

```powershell
Get-ChildItem *.conf | Select-String $desen | ForEach-Object {
    '{0}:{1}  {2}  ->  {3}' -f $_.Filename, $_.LineNumber, $_.Line, ($_.Line -replace $desen, $yeni)
}
```

```bash
for f in *.conf; do
    sed 's/eski\.example\.com/yeni.example.com/g' "$f" | diff "$f" - || true
done
```

<details><summary>Beklenen</summary>

İki satır, `port` yok. PowerShell'de `-f`, soldaki `{0}`, `{1}` yerlerine sağdaki değerleri sırayla koyar:

```text
a.conf:1  sunucu=eski.example.com  ->  sunucu=yeni.example.com
b.conf:1  sunucu=eski.example.com  ->  sunucu=yeni.example.com
```

Bash'te `<` eski, `>` yeni satırdır. **Farklıysa:** Beklemediğin satır varsa sonraki adıma geçme, deseni daralt.

</details>

### 3. Yedekle, değiştir, doğrula

**Tahmin:** Klasörde kaç dosya olacak?

```powershell
Get-ChildItem *.conf | Where-Object { Select-String -Pattern $desen -LiteralPath $_.FullName -Quiet } | ForEach-Object {
    Copy-Item $_.FullName "$($_.FullName).yedek"
    $metin = [IO.File]::ReadAllText($_.FullName)
    [IO.File]::WriteAllText($_.FullName, ($metin -replace $desen, $yeni))
}
Select-String 'example' *.conf; (Get-ChildItem).Count
```

```bash
sed -i.yedek 's/eski\.example\.com/yeni.example.com/g' ./*.conf
grep -n 'example' ./*.conf; ls
```

<details><summary>Beklenen</summary>

İki `yeni.example.com` satırı ve dört dosya: iki `.conf`, iki `.yedek`. **Farklıysa:** Yedeği geri kopyala, ikinci adıma dön.

</details>

### 4. Bilerek boz, sonra temizle

`eski-example.com` başka bir addır, değişmemeli. **Tahmin:** Noktaların önündeki `\` olmazsa desen onu bulur mu?

```powershell
'eski-example.com' -match $desen; 'eski-example.com' -match 'eski.example.com'
Set-Location ..; Remove-Item $d -Recurse
```

```bash
for p in 'eski\.example\.com' 'eski.example.com'; do echo 'eski-example.com' | grep -c "$p"; done
cd / && rm -r -- "$d"
```

<details><summary>Beklenen</summary>

PowerShell `False`, `True`. Bash `0`, `1`. İkinci desendeki yalın nokta herhangi bir karakterle eşleşti. Önizleme bu hatayı dosyaya dokunmadan gösterir.

</details>

PowerShell 5.1'de `Get-Content` ile `Set-Content` BOM'suz UTF-8 dosyadaki Türkçe harfleri bozabilir, `ReadAllText` ve `WriteAllText` bu yüzden kullanıldı. Bu yöntem dosya başındaki BOM işaretini siler. BOM'lu dosyada `WriteAllText` çağrısına üçüncü değer olarak `(New-Object Text.UTF8Encoding $true)` ekle. Dosyan UTF-8 değilse önce kopyasında dene. Git deposunda başlamadan `git status` temiz olsun, sonunda `git diff` oku.

## Hız kazandıran kullanım

- `grep -rlE 'desen' .` yalnız dosya adlarını verir.
- `awk '{ say[$1]++ } END { for (k in say) print say[k], k }' a.log` ilk sütundaki tekrarları sayar.
- `'2026-01-05' -replace '(\d+)-(\d+)-(\d+)', '$3.$2.$1'` PowerShell'de tarihi `05.01.2026` yapar. Parantezler yakalar, `$1` geri çağırır.

## Sık karşılaşılan sorunlar

- **Desen fazla şey buluyor:** Noktayı `\.` yaz, `^` ve `$` ile sınırla.
- **`$1` boş geliyor:** PowerShell'de çift tırnak `$1` değerini değişken sanır. Deseni ve yeni metni tek tırnakla yaz.
- **`sed: unknown option to s`:** Metinde `/` var. Ayırıcıyı değiştir: `sed 's|/eski|/yeni|g'`.
- **macOS'ta `sed -i` farklı davranıyor:** Bu dersteki `-i.yedek` yazımı orada da çalışır.

## Kendini dene

1. CSV'ye üçüncü bir ürün ekle ve en pahalı ürünü yazdır.
2. Bir metinde `2026-01-05` biçimindeki bütün tarihleri bul.
3. `10.0.0.1` adresini arayan bir desen yaz. `10.0.0.12` satırını bulmasın.

## Betik görevin

- **Görev:** Bir klasördeki dosya adlarında verilen metni toplu olarak değiştir.
- **Dosya:** `scripts/files/bulk-rename.ps1` ve `.sh`
- **Gereksinimler:** Girdi: klasör, aranan metin, yeni metin. Varsayılan davranış yalnız önizleme, gerçek değişiklik için ayrı bir seçenek ve onay. Hedef ad zaten varsa ya da iki dosya aynı adı alacaksa hiçbir dosyaya dokunmadan 1 koduyla çık.
- **Bitti sayılması için:**
  1. Önizleme eski ve yeni adı yan yana gösteriyor, dosyalar değişmiyor.
  2. Boşluklu dosya adı doğru çalışıyor.
  3. Ad çakışmasında hiçbir dosya kaybolmuyor.
  4. Eşleşme yoksa bunu söylüyor ve hata vermiyor.

<details>
<summary>İpuçları</summary>

- PowerShell: `Get-ChildItem -File`, `Rename-Item`, `-WhatIf`, `Group-Object`, `Test-Path`.
- Bash: `for`, `${ad//eski/yeni}`, `mv -n`, `[ -e ]`, değişkenleri çift tırnakla yaz.
- Sıra: önce bütün eski ve yeni ad çiftlerini listele, sonra çakışma ara, sonra önizle, en son değiştir.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [bulk-rename](../../scripts/files/bulk-rename.md).

---

- **Önceki:** [Terminalini hızlandırma](26-terminal-ayarlari.md)
- **Sonraki:** [JSON ve web servisleri](28-json-api.md)
- **Hızlı rehber:** [Metin ve arama](../../reference/text.md)
- **Tüm konular:** [Harita](../../MAP.md)
