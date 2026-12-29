---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 09. Koşullar ve döngüler

Bu dersin sonunda betiğin duruma göre karar verecek ve aynı işi listedeki her öğeye uygulayacak.

## Neden önemli?

8. dersteki betik her seferinde aynı satırları çalıştırır. Gerçek işlerde soru sorman gerekir: "Dosya var mı? Yoksa uyar." Yüz dosyan varsa yüz satır yazmak istemezsin. İlkini **koşul**, ikincisini **döngü** çözer.

> [!NOTE]
> CMD bloklarını `deneme.bat` gibi bir dosyaya kaydedip çalıştır. Döngü değişkeni dosyada `%%f`, elle yazarken `%f` olur. PowerShell ve Bash bloklarını doğrudan yapıştırabilirsin.

## Karşılaştırma

| Soru | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Metin aynı mı? | `if "%a%"=="evet"` | `if ($a -eq 'evet')` | `if [[ $a == evet ]]` |
| Metin farklı mı? | `if not "%a%"=="evet"` | `if ($a -ne 'evet')` | `if [[ $a != evet ]]` |
| Sayı eşit mi? | `if %n% EQU 5` | `if ($n -eq 5)` | `if [[ $n -eq 5 ]]` |
| Sayı büyük mü? | `if %n% GTR 5` | `if ($n -gt 5)` | `if [[ $n -gt 5 ]]` |
| Sayı küçük mü? | `if %n% LSS 5` | `if ($n -lt 5)` | `if [[ $n -lt 5 ]]` |
| Dosya veya klasör var mı? | `if exist "a.txt"` | `if (Test-Path a.txt)` | `if [[ -e a.txt ]]` |
| Yok mu? | `if not exist "a.txt"` | `if (-not (Test-Path a.txt))` | `if [[ ! -e a.txt ]]` |

CMD'de sayısal karşılaştırma (`EQU`, `GTR`, `LSS`) iki taraf da tırnaksız ve saf sayı olduğunda çalışır; `"%n%" GTR "5"` gibi tırnaklı yazım sayıları metin olarak karşılaştırır ve `"10" GTR "9"` yanlış çıkar. PowerShell'de `>` "büyüktür" değil, yönlendirmedir. Bash'te `[[ ]]` içinde `>` metinleri alfabe sırasıyla karşılaştırır, bu yüzden `[[ 10 > 9 ]]` yanlış çıkar. Sayılarda `-gt` kullan. Bash'te `[[ -f a ]]` yalnız dosyayı, `[[ -d a ]]` yalnız klasörü kabul eder. `[[` ile `]]` çevresindeki boşluklar zorunludur.

## Koşul yazma

Üç blok da aynı kararı verir: not dosyası varsa söyler, yoksa uyarır.

**CMD**

```bat
if exist "olmayan-not.txt" (
  echo Dosya var.
) else (
  echo Dosya yok.
)
```

**PowerShell**

```powershell
if (Test-Path 'olmayan-not.txt') {
  'Dosya var.'
} else {
  'Dosya yok.'
}
```

**Bash**

```bash
if [[ -e olmayan-not.txt ]]; then
  echo 'Dosya var.'
else
  echo 'Dosya yok.'
fi
```

CMD'de `) else (` aynı satırda durmalıdır.

## Döngü yazma

**for** listedeki her öğe için, **while** koşul doğru kaldığı sürece çalışır.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Her `.txt` için | `for %%f in (*.txt) do echo %%f` | `foreach ($f in Get-ChildItem *.txt) { $f.Name }` | `for f in *.txt; do echo "$f"; done` |
| 1'den 3'e say | `for /l %%i in (1,1,3) do echo %%i` | `foreach ($i in 1..3) { $i }` | `for i in {1..3}; do echo "$i"; done` |
| Koşul sürdükçe | Yok | `while ($n -gt 0) { ... }` | `while [[ $n -gt 0 ]]; do ...; done` |

`while` içinde koşulu değiştiren bir satır bulunmalı. Yoksa döngü bitmez, `Ctrl + C` ile durdurursun.

```powershell
$n = 3
while ($n -gt 0) {
  "Kalan: $n"
  $n = $n - 1
}
```

```bash
n=3
while [[ $n -gt 0 ]]; do
  echo "Kalan: $n"
  n=$((n - 1))
done
```

```text
Kalan: 3
Kalan: 2
Kalan: 1
```

## Uygulama

Bir klasördeki dosyaları uzantısına göre say. Klasörde iki `.txt`, bir `.log` var, `.csv` yok.

**CMD**

```bat
@echo off
mkdir "%TEMP%\ders09"
cd /d "%TEMP%\ders09"
echo x> bir.txt
echo x> "iki kelime.txt"
echo x> uc.log
for %%u in (txt log csv) do (
  echo %%u sayisi:
  dir /b "*.%%u" 2> NUL | find /c /v ""
)
cd ..
rmdir /s /q ders09
```

**PowerShell**

```powershell
New-Item -ItemType Directory "$env:TEMP\ders09"
Set-Location "$env:TEMP\ders09"
foreach ($ad in 'bir.txt', 'iki kelime.txt', 'uc.log') { Set-Content $ad 'x' }
foreach ($uzanti in 'txt', 'log', 'csv') {
  $dosyalar = @(Get-ChildItem -Filter "*.$uzanti")
  "${uzanti}: $($dosyalar.Count)"
}
Set-Location ..
Remove-Item ders09 -Recurse
```

`@( )` sonucu her zaman listeye çevirir, dosya yoksa sayı `0` olur. `$( )` metnin içinde küçük bir hesap yapmanı sağlar.

**Bash**

```bash
mkdir /tmp/ders09
cd /tmp/ders09
for ad in 'bir.txt' 'iki kelime.txt' 'uc.log'; do echo x > "$ad"; done
for uzanti in txt log csv; do
  sayi=0
  for dosya in *."$uzanti"; do
    if [[ -e $dosya ]]; then sayi=$((sayi + 1)); fi
  done
  echo "$uzanti: $sayi"
done
cd ..
rm -r ders09
```

PowerShell ve Bash çıktısı aynıdır, CMD sayıları alt satıra yazar:

```text
txt: 2
log: 1
csv: 0
```

Bash'teki `if [[ -e $dosya ]]` satırı önemlidir. Eşleşen dosya yoksa Bash kalıbı silmez, `*.csv` yazısını dosya adı gibi verir. Satırı çıkarırsan `csv: 1` görürsün.

## Hız kazandıran kullanım

- **Uzantıları önceden bilmeden say:** `Get-ChildItem -File | Group-Object Extension -NoElement` ya da `for f in *.*; do [[ -f $f ]] && echo "${f##*.}"; done | sort | uniq -c`. `${f##*.}` son noktaya kadar olan bölümü atar.
- **Dosyayı satır satır işle:** `while IFS= read -r satir; do echo "$satir"; done < liste.txt` ya da `foreach ($satir in Get-Content liste.txt) { $satir }`. `read -r satir` bir satırı değişkene okur, `IFS=` satır başındaki ve sonundaki boşlukları korur.
- **Başarıya göre devam et:** `komut1 && komut2` yalnız ilki başarılıysa ikincisini çalıştırır, `||` tersini yapar. CMD ve Bash'te vardır, PowerShell 5.1'de yoktur.

## Sık karşılaşılan sorunlar

- **Boşluklu dosya adı ikiye bölünüyor:** Bash'te değişkeni tırnağa al: `cp "$f" yedek/`. CMD'de `"%%f"` yaz.
- **CMD `was unexpected at this time` diyor:** Karşılaştırdığın değişken boş olabilir, iki tarafı da tırnağa al. İletide `%%f` geçiyorsa komut satırında tek `%` kullan.
- **CMD döngüsünde değişken hep eski değeri yazıyor:** `%n%` döngü başlamadan okunur. Betiğin başına `setlocal enabledelayedexpansion` ekle, döngü içinde `!n!` yaz.
- **PowerShell `"$uzanti: 2"` satırında hata veriyor:** `:` adın parçası sanılır. `"${uzanti}: 2"` yaz.
- **Koşul her zaman doğru çıkıyor:** PowerShell'de `=` atama yapar, karşılaştırma `-eq` iledir.

## Kendini dene

1. 1'den 10'a kadar sayıları gez, yalnız 7'den büyükleri yaz.
2. Sayım örneğinde aynı uzantılı bir alt klasör de sayılıyor mu? `arsiv.txt` adlı klasörle dene ve düzelt.

## Betik görevin

Betiği sen yazacaksın. Bu bir alıştırmadır, dosyaları kendi çalışma klasöründe tut.

- **Görev:** Bulunması gereken dosyaların yerinde olup olmadığını denetle.
- **Dosya:** `dosya-denetimi.ps1` ve `dosya-denetimi.sh`
- **Gereksinimler:** Dosya adları betiğin başında bir listede durur. Her ad için `VAR`, `BOŞ` veya `YOK` yazılır. Betik hiçbir dosyayı değiştirmez.
- **Bitti sayılması için:**
  - Dolu, boş ve eksik birer dosyayla üç durumu da doğru yazar.
  - Adında boşluk olan dosyada da çalışır.
  - Sonunda eksik dosya sayısını yazar.
  - Eksik yoksa çıkış kodu `0`, varsa `1` olur.

<details>
<summary>İpuçları</summary>

1. Listeyi başta tanımla. PowerShell: `$adlar = 'bir.txt', 'iki kelime.txt'`. Bash: `adlar=('bir.txt' 'iki kelime.txt')`, dolaşmak için `for ad in "${adlar[@]}"; do`. Tırnaklar boşluklu adı tek parça tutar. Döngüden önce sayacı sıfırla.
2. Önce "yok mu?" diye sor, sonra "boş mu?". Olmayan dosyanın boyutuna bakılamaz.
3. PowerShell'de `Test-Path` ve `Get-Item` nesnesinin `Length` alanına, Bash'te `[[ -e ]]` ve `[[ -s ]]` denetimlerine bak. `help test` listeyi açar.
4. Çıkış kodunu döngünün içinde değil, bütün dosyalara baktıktan sonra ver.

</details>

Döngü ve koşulun gerçek bir işte nasıl birleştiğini görmek için dosyaları türüne göre klasörlere ayıran hazır betiği oku: [organize-files](../../scripts/files/organize-files.md).

---

- **Önceki:** [İlk betiğin](08-ilk-betik.md)
- **Sonraki:** [Fonksiyon, parametre ve hata yönetimi](10-fonksiyon-hata.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md)
- **Tüm konular:** [Harita](../../MAP.md)
