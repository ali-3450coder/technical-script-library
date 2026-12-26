---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 48. Profesyonel komut arayüzü

Bu dersin sonunda betiğin, onu hiç görmemiş birinin yalnız yardım metnini okuyarak kullanabileceği bir komuta dönüşecek.

## Neden önemli?

Betiğini altı ay sonra yeniden açtın. Hangi değer önce geliyordu? `--json` var mıydı? Yanlış yazarsan bir şey siler mi? İyi komut bu soruları kaynak kodunu okutmadan yanıtlar. Çünkü bütün iyi komutlar aynı sözleşmeye uyar.

## Komutun sözleşmesi

| Söz | Neden? |
| :--- | :--- |
| `--help` ya da `Get-Help` çalışır, hiçbir şeyi değiştirmez | Kullanıcı önce buna bakar |
| Seçeneklerin güvenli varsayılanı vardır | En kısa yazım zarar vermez |
| Yanlış girdide iş başlamadan durur | Yarım iş kalmaz |
| Veri standart çıktıya, ileti standart hataya gider | Çıktı boru hattında temiz kalır |
| Çıkış kodlarının anlamı yazılıdır | Çağıran betik karar verebilir |

Çoğu komutta üç kod yeter: `0` iş yapıldı, `1` girdi doğruydu ama iş başarısız oldu, `2` yanlış kullanım (bilinmeyen seçenek, eksik ya da geçersiz değer). Özel bir durumun varsa 3 ve sonrasını kullan, yardım metnine yaz. Bash'te 126 ve üstünü verme: 126 çalıştırılamadı, 127 komut bulunamadı, 128 ve üstü çoğunlukla sinyalle bitti demektir.

## Bash: kısa ve uzun seçenekler

Yalnız `-u log` gibi kısa seçenekler yetiyorsa Bash'in yerleşik `getopts` komutu işi görür:

```bash
oku() {
  local OPTIND=1 OPTARG harf uzanti=txt ayrinti=0
  while getopts 'u:v' harf; do
    case "$harf" in u) uzanti="$OPTARG" ;; v) ayrinti=1 ;; *) return 2 ;; esac
  done
  shift "$((OPTIND - 1))"
  echo "uzanti=$uzanti ayrinti=$ayrinti klasor=${1:-.}"
}
oku -vu log raporlar
```

`u:` "u değer alır" demektir. Bilinmeyen seçenekte ve eksik değerde iletiyi `getopts` yazar, `harf` `?` olur, sen `2` döndürürsün. `OPTIND` sıradaki argümanın numarasıdır, `shift` okunanları atar. `-vu` gibi birleşik yazımı da çözer, ama `--uzanti` gibi uzun adları tanımaz.

Uzun seçenekte argümanları kendin gezersin: `$1` değerine bak, işle, `shift` ile at, bitene kadar sürdür. Aşağıdaki blok tam bir komut oluşturur ve dener. **Okumadan önce sor:** `--` satırı olmasaydı `-eski` klasörü hangi `case` dalına düşerdi?

```bash
d=$(mktemp -d) && cd "$d"
cat > dosya-say.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
usage() {
  cat <<'YARDIM'
Kullanım: dosya-say.sh [seçenekler] [--] [klasör]
  -u, --uzanti AD   Sayılacak uzantı (varsayılan: txt)
      --json        Sonucu JSON olarak yazar
  -h, --help        Bu yardımı gösterir
Çıkış kodu: 0 başarılı, 1 sayılamadı, 2 yanlış kullanım
YARDIM
}
yanlis() { echo "Hata: $1. Yardım için --help yaz." >&2; exit 2; }
uzanti=txt json=0 konum=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -u|--uzanti) [[ $# -ge 2 ]] || yanlis "$1 değer ister"; uzanti="$2"; shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; konum+=("$@"); break ;;
    -*) yanlis "bilinmeyen seçenek: $1" ;;
    *) konum+=("$1"); shift ;;
  esac
done
[[ ${#konum[@]} -le 1 ]] || yanlis 'en çok bir klasör verilir'
[[ $uzanti =~ ^[a-zA-Z0-9]+$ ]] || yanlis "geçersiz uzantı: $uzanti"
klasor="${konum[0]:-.}"
[[ -d $klasor ]] || yanlis "klasör yok: $klasor"
cd -- "$klasor"
sayi="$(find . -maxdepth 1 -type f -name "*.$uzanti" -print0 | tr -cd '\0' | wc -c)"
if [[ $json -eq 1 ]]; then printf '{"uzanti":"%s","dosya":%d}\n' "$uzanti" "$sayi"; exit 0; fi
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then renk=$'\e[32m' kapat=$'\e[0m'; else renk='' kapat=''; fi
printf '%s: %s%d%s dosya\n' "$uzanti" "$renk" "$sayi" "$kapat"
EOF
mkdir -- -eski && touch ./-eski/bir.txt ./-eski/iki.txt
bash dosya-say.sh -- -eski
bash dosya-say.sh --json -- -eski
bash dosya-say.sh --yanlis || echo "Kod: $?"
cd / && rm -r -- "$d"
```

Sırayla `txt: 2 dosya`, `{"uzanti":"txt","dosya":2}` ve hata iletisinin ardından `Kod: 2` görürsün.

`--`, "seçenekler bitti, kalan her şey addır" demektir. Olmasaydı `-eski` klasörü seçenek sanılırdı. `[[ $# -ge 2 ]]` denetimi de değersiz bırakılan `--uzanti` için gerekir.

## İnsan için, makine için

İnsan hizalı satır, birim ve renk ister. Başka bir betik ise değişmeyen alan adları ister. İkisini aynı metne sığdırma, makine için `--json` ekle. Örnekte uzantı yalnız harf ve rakam olduğu için `printf` ile JSON yazmak güvenlidir. Tırnak ya da `\` içerebilen dosya adı gibi değerlerde JSON'u `jq -n --arg` kursun.

Bash'te `[[ -t 1 ]]`, standart çıktı bir terminale bağlıysa doğrudur. Çıktı boruya ya da dosyaya gidiyorsa renk kodu yazma, yoksa dosyada `[32m` gibi parçalar kalır. `NO_COLOR` ortam değişkeni boş değilse kullanıcı hiçbir programdan renk istemiyordur.

PowerShell'de komut metin değil **nesne** döndürmelidir. Çağıran onu `Format-Table` ile okur, `ConvertTo-Json` ile makineye verir. `[Console]::IsOutputRedirected`, sürecin çıktısı yönlendirildiyse `True` verir, PowerShell içindeki boruyu göstermez.

## PowerShell: sözleşme param içinde

Bash'te elle yazdığın denetimlerin çoğu burada tanımdır. **Okumadan önce sor:** `-Hepsi` ve `-GunOnce` neden aynı çağrıda birlikte kabul edilmez?

```powershell
function Remove-EskiRapor {
  <#
  .SYNOPSIS
    Bir klasördeki eski .log dosyalarını siler.
  .PARAMETER GunOnce
    Bu kadar günden eski dosyaları seçer.
  .EXAMPLE
    Remove-EskiRapor -Klasor C:\Raporlar -GunOnce 30 -WhatIf
  #>
  [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'Yas')]
  param(
    [Parameter(Mandatory)][ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })][string]$Klasor,
    [Parameter(ParameterSetName = 'Yas')][ValidateRange(1, 3650)][int]$GunOnce = 30,
    [Parameter(Mandatory, ParameterSetName = 'Hepsi')][switch]$Hepsi
  )
  $sinir = if ($Hepsi) { [datetime]::MaxValue } else { (Get-Date).AddDays(-$GunOnce) }
  foreach ($d in Get-ChildItem -LiteralPath $Klasor -Filter *.log -File | Where-Object LastWriteTime -le $sinir) {
    if ($PSCmdlet.ShouldProcess($d.FullName, 'Sil')) {
      Remove-Item -LiteralPath $d.FullName -Confirm:$false
      [pscustomobject]@{ Dosya = $d.Name; Bayt = $d.Length }
    }
  }
}
$k = (New-Item -ItemType Directory "$env:TEMP\ders48").FullName
Set-Content "$k\bugun.log" 'x'
(Get-Help Remove-EskiRapor).Synopsis
Remove-EskiRapor -Klasor $k -Hepsi -WhatIf
Remove-EskiRapor -Klasor $k -Hepsi -Confirm:$false | ConvertTo-Json -Compress
try { Remove-EskiRapor -Klasor $k -Hepsi -GunOnce 5 } catch { 'Birlikte verilemez.' }
Remove-Item $k -Recurse
```

- **Parametre kümesi**, birlikte kullanılmayacak parametreleri ayırır. `-Hepsi` ile `-GunOnce` birlikte verilince iş başlamadan hata çıkar.
- **ConfirmImpact** işin etkisini bildirir. Onay sorusu, bu değer `$ConfirmPreference` düzeyine eşit ya da ondan yüksekse çıkar. O ayarın varsayılanı `High` olduğundan `High` kendiliğinden sorar, `Medium` yalnız `-Confirm` ile sorar. Zamanlanmış görev yanıt veremez, orada `-Confirm:$false` yaz.
- **Yorum tabanlı yardım** `Get-Help Remove-EskiRapor -Full` ile görünür. Betik dosyasında aynı blok en başa yazılır.
- **Çıkış kodu:** Betik `powershell -File` ile çağrılınca `param` denetimine takılan değer `1` koduyla biter, `2` ile değil. Bash sürümüyle aynı kod gerekiyorsa değeri gövdede denetleyip `exit 2` yaz. Seçtiğin davranışı yardıma ekle.

## Uygulama

Aynı döngüyü CMD'de kur. Bloğu `deneme.bat` dosyasına kaydet:

```bat
@echo off
call :oku /uzanti log raporlar
call :oku /yanlis
echo Kod: %errorlevel%
exit /b 0

:oku
set "UZANTI=txt" & set "KLASOR=."
:sonraki
if "%~1"=="" echo uzanti=%UZANTI% klasor=%KLASOR%& exit /b 0
set "ILK=%~1"
if /i "%ILK%"=="/uzanti" (
  if "%~2"=="" >&2 echo Hata: /uzanti deger ister& exit /b 2
  set "UZANTI=%~2"& shift & shift & goto sonraki
)
if "%ILK:~0,1%"=="/" >&2 echo Bilinmeyen secenek: %ILK%& exit /b 2
set "KLASOR=%ILK%"& shift & goto sonraki
```

Sonra `:oku` bölümüne `/yardim` ekle: kullanım satırını yazsın ve `0` ile bitsin. Bilinmeyen seçenek satırından önce durmalıdır, neden? `/?` burada kullanılamaz: `call :oku /?` senin bölümünü değil, `call` komutunun kendi yardımını açar.

## Hız kazandıran kullanım

- Bir PowerShell komutunun yazımını tek bakışta gör: `Get-Command Remove-Item -Syntax`. Her satır bir parametre kümesidir.
- Renk denetimini sına: `bash betik.sh | cat -v` çıktısında `^[[` görünmemeli.

## Sık karşılaşılan sorunlar

- **Betik `$2: unbound variable` ile duruyor:** Değer isteyen seçenek sonda kalmış. `shift 2` öncesinde `$#` denetle.
- **Bash döngüsü bitmiyor:** `case` dallarından birinde `shift` yok.
- **`Get-Help` yalnız yazımı gösteriyor:** Yardım bloğu ile fonksiyon arasında birden çok boş satır var ya da `.SYNOPSIS` noktası eksik.

## Kendini dene

1. `dosya-say.sh` komutuna `--uzanti=log` yazımını ekle. İpucu: `case` kalıbı `--uzanti=*`, değer `${1#*=}`.
2. `Remove-EskiRapor` içindeki etkiyi `Medium` yap. `-Confirm` yazmadan onay soruyor mu?

## Betik görevin

- **Görev:** Önceki derslerde yazdığın bir betiğe bu sözleşmeyi uygula.
- **Dosya:** Seçtiğin betiğin `.ps1` ve `.sh` sürümleri
- **Gereksinimler:** Yardım metni seçenekleri, varsayılanları, bir örneği ve çıkış kodlarını içerir. Makine için JSON çıktısı vardır. Dosya ya da sistem değiştiriyorsa prova ve onay vardır. Eski çağrı biçimi bozulmaz.
- **Bitti sayılması için:**
  1. Betiği bilmeyen biri yalnız yardımı okuyarak çalıştırır.
  2. Bash sürümü bilinmeyen seçenekte ve eksik değerde `2` ile çıkar, standart çıktısı boştur.
  3. JSON çıktısı, hata iletisi varken bile ayrıştırılır.
  4. Boruya verilen çıktıda renk kodu yoktur.

<details>
<summary>İpuçları</summary>

- Önce yardım metnini yaz, kodu ona uydur. Bash: `while`, `case`, `shift`, `[[ -t 1 ]]`. PowerShell: `CmdletBinding`, `ValidateSet`, `ShouldProcess`, `Get-Help`.
- Standart çıktıyı ayrı sınamak için hatayı at: `betik --yanlis 2> /dev/null`.

</details>

---

- **Önceki:** [Nesne ve metin akışıyla çalışma](47-nesne-akis.md)
- **Sonraki:** [Sağlam betik: temizlik, kilit, yeniden deneme](49-saglam-betik.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
