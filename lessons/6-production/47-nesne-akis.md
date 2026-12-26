---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 47. Nesne ve metin akışıyla çalışma

Bu dersin sonunda PowerShell'de nesneyi bozmadan taşıyacak, Bash'te her adı güvenle okuyacak ve boru hattına takılabilen kendi komutunu yazacaksın.

## Neden önemli?

Betiğin ekranda güzel görünüyor. Arkadaşın çıktısını başka komuta bağlayınca araya "İşlem başladı" yazısı karıştı ve hesap bozuldu. Ekrana bakan insan ile çıktıyı okuyan program farklı şey ister. İyi betik ikisine de doğru kanaldan konuşur.

## İki farklı akış

Bash borusundan **bayt** geçer. Satır, sütun ya da sayı yalnız iki programın anlaşmasıdır. PowerShell komutları arasında **nesne** geçer, alanın adı ve türü korunur.

| Soru | PowerShell | Bash |
| :--- | :--- | :--- |
| Alanı nasıl bulurum? | Adıyla: `$_.Length` | Yeriyle: `awk '{print $5}'` |
| Sayı mı, metin mi? | Tür nesnede yazar | Sen söylersin: `sort -n` |
| Öğe nerede biter? | Nesne sınırı bellidir | Satır sonunda ya da NUL'da |

CMD de metin taşır. `for /f` ile satır okur, nesnesi yoktur. PowerShell'den `git` gibi bir programa bağlanınca nesne yine metne döner.

## PowerShell: önce bak, sonra işle

Bir nesnenin neleri olduğunu tahmin etme, `Get-Member` ile sor. Kısa zincirler şu parçalardan kurulur:

| İş | Komut |
| :--- | :--- |
| Alanları gör | `Get-Service \| Get-Member -MemberType Properties` |
| Satır seç | `Where-Object { $_.Length -gt 1kb }` |
| Sütun seç | `Select-Object Name, Length` |
| Nesne değil, yalnız değeri al | `Select-Object -ExpandProperty Name` |
| Grupla | `Group-Object Extension` |
| Topla | `Measure-Object Length -Sum` |

**Hesaplanmış özellik**, nesnede olmayan bir sütunu sen eklersin. Bir ad ve bir ifade verirsin:

```powershell
$veri = @'
ad,ms
giris,120
arama,900
giris,80
'@ | ConvertFrom-Csv
$veri | Group-Object ad |
  Select-Object Name, Count, @{ Name = 'ToplamMs'; Expression = { ($_.Group | Measure-Object ms -Sum).Sum } } |
  Sort-Object ToplamMs -Descending
```

Sonuçta `arama` için 900, iki kez geçen `giris` için 200 görürsün. `$_.Group`, o gruba düşen satırların kendisidir. CSV'den gelen `ms` metindir, `Measure-Object` onu sayıya çevirir. `Sort-Object ms` ise metin sıralar, orada `{ [int]$_.ms }` yaz.

### Biçimlendirme en sonda

`Format-Table` tabloyu güzelleştirir ama nesneyi ekran talimatına çevirir. Ondan sonra gelen komut verini bulamaz:

```powershell
$k = [pscustomobject]@{ Ad = 'web'; Port = 80 }
"yanlış: $(($k | Format-Table | ConvertTo-Csv -NoTypeInformation)[0])"
"doğru:  $(($k | Select-Object Ad | ConvertTo-Csv -NoTypeInformation)[0])"
```

İlki `"ClassId2e4f51ef21dd47e99d3c952918aff9cd",...` diye başlar, ikincisi `"Ad"` yazar. Betiğin nesne versin, `Format-*` kararını onu çağırana bırak.

## Veri bir kanala, ileti öbürüne

| Ne yazıyorsun? | PowerShell | Bash | CMD |
| :--- | :--- | :--- | :--- |
| Sonuç | `Write-Output` ya da yalnız değer | `echo`, `printf` | `echo` |
| Hata | `Write-Error` | `echo '...' >&2` | `echo ... 1>&2` |
| İstenince ayrıntı | `Write-Verbose` | `[[ $ayrinti ]] && echo '...' >&2` | Yok |
| Yalnız ekrana | `Write-Host` | `echo '...' >&2` | `echo ... > con` |

```powershell
function Get-Yanlis { 'Başladı'; 42 }
function Get-Dogru { [CmdletBinding()] param() Write-Verbose 'Başladı'; 42 }
$y = Get-Yanlis; $d = Get-Dogru -Verbose
"yanlış: $(@($y).Count) öğe, doğru: $(@($d).Count) öğe"
```

`yanlış: 2 öğe, doğru: 1 öğe` çıkar. PowerShell'de yakalanmayan **her değer** sonuçtur, `return` yazmasan bile. İstemediğin değeri `$null = ...` ile at. `Write-Verbose` yalnız `-Verbose` verilince görünür.

Bu ayrım PowerShell'in içinde geçerlidir. CMD ya da Bash `powershell -File betik.ps1` çağırınca `Write-Host`, uyarı ve ayrıntı iletileri de standart çıktıya karışır. Dışarıdan çağrılacak betikte iletiyi `[Console]::Error.WriteLine('...')` ile yaz.

## Borudan girdi alan PowerShell komutu

`ValueFromPipeline`, borudaki her öğeyi parametreye bağlar. `begin` başta bir kez, `process` her öğe için, `end` sonda bir kez çalışır:

```powershell
function Measure-Yanlis { param([Parameter(ValueFromPipeline = $true)][int]$Sayi) "yanlış: $Sayi" }
function Measure-Dogru {
  param([Parameter(ValueFromPipeline = $true)][int[]]$Sayi)
  begin { $toplam = 0 }
  process { foreach ($s in $Sayi) { $toplam += $s } }
  end { "doğru: $toplam" }
}
1, 2, 3 | Measure-Yanlis; 1, 2, 3 | Measure-Dogru; Measure-Dogru -Sayi 1, 2, 3
```

`yanlış: 3`, sonra iki kez `doğru: 6` çıkar. Blok adı yazmazsan gövde `end` sayılır ve yalnız son öğeyi görür. `process` içindeki `foreach`, değerin borudan değil `-Sayi 1, 2, 3` diye dizi olarak verildiği durum içindir. Betik dosyasında da aynı üç blok `param` altına yazılır.

## Bash'te satır ve ad okumak

`while IFS= read -r satir` döngüsünü biliyorsun. İki eksiği var. Dosya satır sonuyla bitmiyorsa son satır atlanır. Dosya adında satır sonu varsa ad bölünür. İlkini `|| [[ -n $satir ]]` (`-n` "boş değil", `-z` "boş" demektir), ikincisini NUL ayırıcısı çözer. Aşağıdaki `$'...'` yazımında `\n` gerçek satır sonuna dönüşür. NUL, dosya adında bulunamayan tek bayttır (`/` ise klasör ayırır):

```bash
d=$(mktemp -d) && cd "$d"
touch 'bir.txt' $'iki\nsatır.txt'
yanlis=0; while IFS= read -r f; do yanlis=$((yanlis + 1)); done < <(find . -type f)
dogru=0; while IFS= read -r -d '' f; do dogru=$((dogru + 1)); done < <(find . -type f -print0)
echo "yanlış: $yanlis, doğru: $dogru"; cd / && rm -r -- "$d"
```

İki dosya için `yanlış: 3, doğru: 2` yazar. `-print0` adları NUL ile ayırır, `read -d ''` NUL'a kadar okur.

### Borudaki alt kabuk

Bash borunun her halkasını **alt kabukta** çalıştırır. Bu ayrı bir kopyadır, içinde değişen değişken dışarı dönmez:

```bash
n=0; printf 'a\nb\n' | while IFS= read -r s; do n=$((n + 1)); done
echo "yanlış: $n"
n=0; while IFS= read -r s; do n=$((n + 1)); done < <(printf 'a\nb\n')
echo "doğru:  $n"
false | cat; echo "borunun kodu: $?"
set -o pipefail; false | cat; echo "pipefail ile: $?"; set +o pipefail
```

Çıktı sırayla `0`, `2`, `0` ve `1` verir. Kod varsayılan olarak yalnız son halkanındır, `pipefail` bozulan halkayı da gösterir. `< <(...)` döngüyü ana kabukta tutar. Bedeli şudur: içindeki komutun hata kodunu `pipefail` görmez. Kod önemliyse çıktıyı önce geçici dosyaya al, sonra döngüye ver.

## Uygulama

Dosyadan ya da borudan okuyan küçük bir süzgeç yaz. Boş olmayan satırları sayar, sonucu standart çıktıya, iletiyi standart hataya verir.

```powershell
function Measure-Satir {
  [CmdletBinding()] param([Parameter(ValueFromPipeline = $true)][string]$Satir)
  begin { $n = 0; Write-Verbose 'Okunuyor' }
  process { if ($Satir.Trim()) { $n++ } }
  end { [pscustomobject]@{ Dolu = $n } }
}
'bir', '', 'iki' | Measure-Satir -Verbose | ConvertTo-Json -Compress
```

```bash
satir_say() {
  local n=0 s
  echo 'Okunuyor' >&2
  while IFS= read -r s || [[ -n $s ]]; do [[ $s == *[^[:space:]]* ]] && n=$((n + 1)); done < "${1:-/dev/stdin}"
  printf '{"Dolu":%d}\n' "$n"
}
printf 'bir\n\niki' | satir_say 2> /dev/null
```

İkisi de `{"Dolu":2}` verir. `${1:-/dev/stdin}`, dosya adı verilmezse borudan gelen girdiyi okur.

## Hız kazandıran kullanım

- **NUL ayırıcısını sona kadar taşı:** `find . -name '*.log' -print0 | sort -z | xargs -0 ls -l`.
- **Hangi halka bozuldu?** `echo "${PIPESTATUS[@]}"`, borudan hemen sonra her halkanın kodunu yazar.

## Sık karşılaşılan sorunlar

- **Boş satırda PowerShell bağlama hatası veriyor:** `Mandatory` metin parametresi boş değer almaz. `[AllowEmptyString()]` ekle.
- **`pipefail` açıkken `grep` betiği durduruyor:** Eşleşme yoksa `grep` 1 döner. Beklenen durumsa `{ grep x || true; }` yaz.
- **`while read` döngüsü ilk satırdan sonra bitiyor:** İçerideki `ssh` gibi bir komut aynı girdiyi yutuyor. Ona `< /dev/null` ver.

## Kendini dene

1. `Get-Process` çıktısına bellek değerini MB olarak veren bir sütun ekle ve en büyük beşi göster.
2. Alt kabuk örneğinde `n` değerini borudan vazgeçmeden döngünün hemen ardından yazdır. İpucu: `{ }`.

## Betik görevin

- **Görev:** Günlük satırlarını düzeyine göre say.
- **Dosya:** `scripts/system/log-summary.ps1` ve `scripts/system/log-summary.sh`
- **Gereksinimler:** Girdi dosyadan ya da borudan gelir. Satırlar `2026-01-05 10:00 HATA disk dolu` biçimindedir, üçüncü alan düzeydir. `HATA`, `UYARI`, `BILGI` sayılır, gerisi `DIGER` olur. Varsayılan çıktı metin, istenirse JSON'dur. İletiler sonuca karışmaz.
- **Bitti sayılması için:**
  1. Aynı veri dosyadan ve borudan verilince sonuç aynı.
  2. Satır sonuyla bitmeyen son satır sayılıyor, iletide geçen `HATA` sözcüğü yanlış sayılmıyor.
  3. JSON çıktısı hata iletisi varken bile `ConvertFrom-Json` ya da `jq` ile okunuyor.
  4. Boş girdide dört sayı da 0, olmayan dosyada çıkış kodu 2.

<details>
<summary>İpuçları</summary>

- PowerShell: iki parametre kümesi, `ValueFromPipeline`, `begin`, `process`, `end`, `[ordered]`, `ConvertTo-Json`.
- Bash: `read -r tarih saat duzey kalan`, `case`, `declare -A` ya da dört sayaç, `/dev/stdin`. Sıra: tek satırın düzeyi, sayaç, iki girdi yolu, en son JSON.

</details>

---

- **Önceki:** [Diziler ve karma tablolar](46-veri-yapilari.md)
- **Sonraki:** [Profesyonel komut arayüzü](48-komut-arayuzu.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
