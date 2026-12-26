---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 46. Diziler ve karma tablolar

Bu dersin sonunda bir listeyi öğelerini bölmeden taşıyacak, değerleri adıyla saklayacak ve bir komutun argümanlarını parça parça kuracaksın.

## Neden önemli?

Yedeklenecek üç klasörü tek değişkende `belgeler proje notlarim` diye tuttun. Biri `eski proje` olunca liste bozuldu, çünkü metinde öğenin nerede bittiği yazmaz. Önceki derste tırnağın tek değeri koruduğunu gördün. Çok değer için başka bir kap gerekir.

## Doğru kabı seç

| Soru | Kap | Örnek |
| :--- | :--- | :--- |
| Sıradaki hangisi? | **Dizi:** sıra numarasıyla erişilen liste | Klasör listesi |
| Bu adın değeri ne? | **Karma tablo:** adla erişilen değerler | Servis adından porta |
| Bu kaydın alanları ne? | **Nesne:** adlı özellikleri olan veri | Ad, boyut ve özetiyle bir dosya |

CMD'de bunların hiçbiri yoktur. `for %%a in (bir iki) do` sabit listede dolaşır, `set "port_web=80"` gibi adlar tabloyu taklit eder. Listeyle çalışacak betiği PowerShell ya da Bash ile yaz.

## Temel işlemler

| İş | PowerShell | Bash |
| :--- | :--- | :--- |
| Dizi oluştur | `$a = @('bir', 'iki')` | `a=(bir iki)` |
| İlk ve son öğe | `$a[0]`, `$a[-1]` | `"${a[0]}"`, `"${a[-1]}"` |
| Hepsi | `$a` | `"${a[@]}"` |
| Sayısı | `$a.Count` | `"${#a[@]}"` |
| Ekle | `$a += 'uc'` | `a+=(uc)` |
| Dosyanın satırlarından | `@(Get-Content a.txt)` | `mapfile -t a < a.txt` |
| Tablo oluştur | `$t = @{ web = 80 }` | `declare -A t=([web]=80)` |
| Ada göre yaz, oku | `$t['ssh'] = 22`, `$t['ssh']` | `t[ssh]=22`, `"${t[ssh]}"` |
| Ad var mı? | `$t.ContainsKey('ssh')` | `[[ -v t[ssh] ]]` |
| Adların hepsi | `$t.Keys` | `"${!t[@]}"` |

Numaralar 0'dan başlar. Tablo adları PowerShell'de büyük küçük harfe bakmaz, Bash'te bakar.

## Bash'te öğe sınırını korumak

`"${a[@]}"`, `"$@"` ile aynı kurala uyar: her öğe ayrı argüman kalır. Tırnağı kaldırınca sözcük bölme geri gelir.

```bash
klasorler=('eski proje' notlar)
klasorler+=('yeni proje')
echo "öğe: ${#klasorler[@]}"
printf 'yanlış [%s]\n' ${klasorler[@]}
printf 'doğru  [%s]\n' "${klasorler[@]}"
```

`öğe: 3` çıkar. `yanlış` beş satır, `doğru` üç satır yazar.

Komut çıktısını diziye alırken de aynı hata yapılır. `a=($(komut))` boşluktan böler ve `*` işaretini açar. `mapfile -t` satır satır okur, `-t` satır sonunu atar:

```bash
yanlis=($(printf 'eski proje\nnotlar\n'))
mapfile -t dogru < <(printf 'eski proje\nnotlar\n')
echo "yanlış: ${#yanlis[@]}, doğru: ${#dogru[@]}"
```

Sonuç `yanlış: 3, doğru: 2`. `< <(komut)` komutun çıktısını dosya gibi okutur, iki `<` arasındaki boşluk zorunludur. `komut | mapfile` neden çalışmaz, [sonraki derste](47-nesne-akis.md) göreceksin.

### İlişkisel dizi

Bash karma tabloya **ilişkisel dizi** der ve `declare -A` ister. Unutursan hata vermez, sessizce bozulur:

```bash
unset yanlis dogru
yanlis[web]=80; yanlis[ssh]=22
declare -A dogru
dogru[web]=80; dogru[ssh]=22
echo "yanlış: web=${yanlis[web]} öğe=${#yanlis[@]}"
echo "doğru:  web=${dogru[web]} öğe=${#dogru[@]}"
```

Önce `web=22 öğe=1`, sonra `web=80 öğe=2` çıkar. Sıradan dizide köşeli parantezin içi hesap sayılır. `web` ve `ssh` adlı değişken olmadığı için ikisi de `0` olur ve aynı yere yazılır.

> `mapfile` ve `declare -A` Bash 4 ile geldi. macOS'un kendi Bash'i 3.2'dir ve ikisini de tanımaz. `[[ -v t[ssh] ]]` ve eksi numaralı öğe için 4.3 kullan. Orada `while IFS= read -r` döngüsü kullan ya da betiğin başında `${BASH_VERSINFO[0]}` değerini denetle.

## PowerShell'de iki tuzak

### Tek öğe dizi değildir

Bir komut tek sonuç verirse PowerShell dizi değil, sonucun kendisini saklar. Hiç sonuç yoksa `$null` kalır. Betik iki dosyayla çalışır, bir dosyayla bozulur:

```powershell
$adlar = 'rapor.txt', 'not.txt', 'resim.png'
$yanlis = $adlar | Where-Object { $_ -like '*.png' }
$dogru = @($adlar | Where-Object { $_ -like '*.png' })
"yanlış: $($yanlis[0])"
"doğru:  $($dogru[0])"
```

`yanlış: r` çıkar, çünkü `[0]` dizinin değil metnin ilk harfini verdi. `@( )` sonucu kaç öğe olursa olsun diziye çevirir.

### += her seferinde kopyalar

Dizinin boyu sabittir. `+=` yeni bir dizi açıp eskisini içine kopyalar. Liste uzadıkça her ekleme pahalanır:

```powershell
$n = 5000
$ekle = Measure-Command { $a = @(); foreach ($i in 1..$n) { $a += $i } }
$liste = Measure-Command {
  $l = New-Object 'System.Collections.Generic.List[int]'
  foreach ($i in 1..$n) { $l.Add($i) }
}
$topla = Measure-Command { $b = foreach ($i in 1..$n) { $i } }
'+=: {0:N0} ms, List: {1:N0} ms, döngüden al: {2:N0} ms' -f $ekle.TotalMilliseconds, $liste.TotalMilliseconds, $topla.TotalMilliseconds
```

Bir denemede `+=` 1700, `List` 80, üçüncü yol 50 milisaniye sürdü. Süreler makineye göre değişir. `List[int]` büyüyebilen listedir, köşeli parantezde öğe türü yazar. En kısası üçüncü yoldur: döngünün çıktısını doğrudan değişkene al. PowerShell 7.5 `+=` işlemini hızlandırdı, 5.1'de sorun sürer. On öğe için `+=` yeterlidir.

## Tablo, kayıt ve splatting

```powershell
$ayar = [ordered]@{ ad = 'web'; port = 80 }
$ayar['durum'] = 'açık'
$kayit = [pscustomobject]$ayar
"tablo:  $((@{ ad = 'web'; port = 80 } | ConvertTo-Csv -NoTypeInformation)[0])"
"nesne:  $(($kayit | ConvertTo-Csv -NoTypeInformation)[0])"
$secenek = @{ Path = $env:WINDIR; Filter = '*.exe'; File = $true }
@(Get-ChildItem @secenek).Count -gt 0
```

- `@{ }` sırayı korumaz. Sıra önemliyse `[ordered]` yaz.
- Tablo aramak içindir, satır değildir. CSV'ye verirsen `"IsReadOnly","IsFixedSize"` gibi kabın kendi özelliklerini yazar. `[pscustomobject]` alanları özelliğe çevirir ve `"ad","port","durum"` elde edersin.
- **Splatting**, argümanları karma tablodan vermektir. `$secenek` değil `@secenek` yazılır. Anahtar parametre (`-File`) için değer `$true` olur. Koşula göre seçenek eklemek kolaylaşır: `if ($hepsi) { $secenek['Recurse'] = $true }`.

Bash'te aynı işi dizi yapar: `secenek=(-maxdepth 1 -type f)`, sonra `find . "${secenek[@]}"`.

## Uygulama

Dosyaları uzantısına göre tek geçişte say. Uzantıları önceden bilmen gerekmez: her uzantı tabloda bir addır.

```powershell
$sayi = @{}
foreach ($ad in 'a.txt', 'iki kelime.txt', 'b.log') {
  $uzanti = [IO.Path]::GetExtension($ad)
  if (-not $uzanti) { $uzanti = '(yok)' }
  $sayi[$uzanti] = $sayi[$uzanti] + 1
}
foreach ($k in $sayi.Keys | Sort-Object) { "$k $($sayi[$k])" }
```

```bash
declare -A sayi
for ad in 'a.txt' 'iki kelime.txt' 'b.log'; do
  if [[ $ad == *.* ]]; then uzanti=".${ad##*.}"; else uzanti='(yok)'; fi
  sayi["$uzanti"]=$(( ${sayi["$uzanti"]:-0} + 1 ))
done
for k in "${!sayi[@]}"; do echo "$k ${sayi["$k"]}"; done | sort
```

İkisi de `.log 1` ve `.txt 2` yazar. Olmayan ad PowerShell'de `$null` döner ve toplamada `0` sayılır, Bash'te bunu `:-0` sağlar. Uzantısız dosyalar `(yok)` altında toplanır (Bash ilişkisel dizisinde boş anahtar kullanılamaz). Tablonun sırası belirsiz olduğu için çıktıyı `sort` düzenler.

## Hız kazandıran kullanım

- **İki listenin farkı:** `Compare-Object $eski $yeni`. `=>` yalnız sağda, `<=` yalnız solda olandır. Sıralı dosyalarda `comm -3 a.txt b.txt`.
- **Diziyi birleştir, metni böl:** `$a -join ','` ve `'a,b' -split ','`. Bash: `IFS=, read -ra a <<< 'a,b'`. `<<<` sağındaki metni komuta girdi olarak verir.
- **Hızlı arama:** Her öğe için listeyi yeniden süzme. Bir kez ada göre tabloya koy, sonra tek adımda sor.

## Sık karşılaşılan sorunlar

- **`$a` yalnız ilk öğeyi veriyor:** Bash'te dizinin adı tek başına `${a[0]}` demektir. `"${a[@]}"` yaz.
- **Kopyayı değiştirdim, aslı da değişti:** PowerShell'de `$b = $a` karma tabloyu kopyalamaz, ikisi aynı tablodur. `$b = $a.Clone()` yaz.
- **Dolaşırken tablo değiştirilemiyor:** Önce adları diziye al: `foreach ($k in @($t.Keys))`.
- **Bash'te silinen öğenin yeri boş:** `unset 'a[1]'` numaraları kaydırmaz. `a=("${a[@]}")` ile yeniden diz.

## Kendini dene

1. Üç klasör adını diziye koy, biri boşluklu olsun. Yalnız var olanları ikinci bir diziye ekle.
2. `Get-ChildItem` çağrısını splatting ile yaz, `Recurse` seçeneğini bir değişkene bağla.

## Betik görevin

- **Görev:** Bir klasörün iki ayrı günde alınmış envanterini karşılaştır.
- **Dosya:** `scripts/files/inventory-diff.ps1` ve `scripts/files/inventory-diff.sh`
- **Gereksinimler:** Girdi: başlığı `yol,ozet` olan eski ve yeni CSV. Her fark `EKLENEN`, `SILINEN` ya da `DEGISEN` sözcüğü ve yolla yazılır. Değerler tırnaksızdır, içlerinde virgül yoktur. Yolda boşluk olabilir. Girdi dosyaları değişmez.
- **Bitti sayılması için:**
  1. Bir eklenen, bir silinen, bir değişen ve bir aynı kalan satırda tam üç fark yazıyor.
  2. Tek satırlık ve yalnız başlıklı envanterde de doğru.
  3. İki sürüm aynı farkları buluyor. Satır sırası farklı olabilir.
  4. Fark yoksa kod 0, varsa 1, dosya okunamıyorsa 2.

<details>
<summary>İpuçları</summary>

- PowerShell: `Import-Csv`, karma tablo, `ContainsKey`, `Sort-Object`. Bash: `declare -A`, `IFS=, read -r yol ozet`, `[[ -v ]]`, `sort`.
- Sıra: eskiyi yoldan özete giden tabloya al. Yenide dolaş: tabloda yoksa eklendi, özeti farklıysa değişti. Eskide olup yenide olmayan silindi.

</details>

---

- **Önceki:** [Tırnak, kaçış ve genişletme](45-tirnak-genisletme.md)
- **Sonraki:** [Nesne ve metin akışıyla çalışma](47-nesne-akis.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
