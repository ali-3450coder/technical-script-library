---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 10. Fonksiyon, parametre ve hata yönetimi

Bu dersin sonunda betiğine dışarıdan değer verecek, yanlış girdiyi geri çevirecek, hatada durduracak ve önce prova yaptıracaksın.

## Neden önemli?

Kendin için yazdığın betiği arkadaşına verdin. Klasör adını yanlış yazdı ve betik yanlış yeri temizledi. Güvenli betik soruyu baştan sorar: değer geldi mi, doğru mu, iş başarılı oldu mu, gerçekten yapayım mı?

Konuyu dört küçük parçada öğreneceksin. PowerShell ve Bash parçalarını terminale yapıştırabilirsin. CMD parçalarını `deneme.bat` dosyasına kaydedip çalıştır, `exit /b` açık pencereyi kapatır.

## 1. Fonksiyon ve parametre

**Fonksiyon**, ad verdiğin komut grubudur. **Parametre**, fonksiyonun tanımında değeri bekleyen addır: `param([string]$Ad)` içindeki `$Ad`. **Argüman**, çağırırken verdiğin değerdir: `-Ad ali` içindeki `ali`. Bash ve CMD'de parametrenin adı yoktur, argümanı sırasıyla alırsın: `$1`, `%~1`. Buradaki yazım betik dosyasında da geçerlidir: `.\selam.ps1 -Ad ali`, `./selam.sh ali`, `selam.bat ali`.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| İlk değer | `%~1` | `param([string]$Ad)` | `$1` |
| Değer yoksa | `if "%~1"==""` | `$Ad = 'dünya'` | `${1:-dünya}` |
| Fonksiyonu çağır | `call :selam ali` | `Selam -Ad ali` | `selam ali` |

```bat
@echo off
call :selam ali
exit /b 0

:selam
echo Merhaba, %~1
exit /b 0
```

```powershell
function Selam {
  param([string]$Ad = 'dünya')
  "Merhaba, $Ad"
}
Selam
Selam -Ad ali
```

```bash
selam() {
  local ad="${1:-dünya}"
  echo "Merhaba, $ad"
}
selam
selam ali
```

PowerShell ve Bash önce `Merhaba, dünya`, sonra `Merhaba, ali` yazar. CMD'de `%~1` değerin çevresindeki tırnakları atar. Bash'te `local`, değişkeni fonksiyonun içinde tutar.

## 2. Girdi doğrulama

İşe başlamadan önce değeri denetle. PowerShell bunu parametrenin üstündeki kuralla yapar:

```powershell
function Show-FileCount {
  param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Klasor
  )
  @(Get-ChildItem $Klasor -File).Count
}
Show-FileCount -Klasor $env:WINDIR
```

`Mandatory` değeri zorunlu kılar. `ValidateScript` içindeki soru "hayır" derse fonksiyon hiç başlamaz. `$_`, o an işlenen değerdir: burada verilen klasör adı, aşağıdaki `catch` içinde yakalanan hata.

Bash ve CMD'de denetimi sen yazarsın:

```bash
dosya_say() {
  if [[ $# -ne 1 || ! -d $1 ]]; then
    echo 'Kullanım: dosya_say <var olan klasör>' >&2
    return 2
  fi
  find "$1" -maxdepth 1 -type f | wc -l
}
dosya_say /etc
```

`$#` gelen değerlerin sayısıdır. `>&2` iletiyi standart hataya gönderir. Fonksiyondan `return`, betikten `exit` ile çıkılır. Yanlış kullanım için `2` kodu yaygındır.

CMD'de denetim betiğin ilk satırlarında durur. Bu bloğu değersiz çalıştırınca uyarı alırsın:

```bat
@echo off
if "%~1"=="" echo Klasor yazmalisin.& exit /b 2
if not exist "%~1\" echo Klasor yok: %~1& exit /b 2
echo Klasor uygun.
```

## 3. Hatada durma

Kabuklar hata olunca çoğunlukla sonraki satıra geçer. Klasöre giremeyen betik, temizliği yanlış klasörde yapabilir. Hatayı yakala ya da betiği durdur.

```powershell
try {
  Get-Content 'yok.txt' -ErrorAction Stop
  'Bu satır çalışmaz.'
} catch {
  "Okunamadı: $($_.Exception.Message)"
}
```

`catch` yalnız işi durduran hatayı yakalar, `-ErrorAction Stop` hatayı bu türe çevirir. Betiğin tamamı için başa `$ErrorActionPreference = 'Stop'` yaz. `git` gibi dış programlarda ayrıca `$LASTEXITCODE` değerine bak.

Bash'te betiğin başına `set -euo pipefail` yazılır:

| Parça | Ne zaman durur? |
| :--- | :--- |
| `-e` | Bir komut başarısız olunca |
| `-u` | Tanımsız değişken kullanılınca |
| `-o pipefail` | Borunun herhangi bir halkası bozulunca, `-e` ile birlikte |

```bash
(
  set -euo pipefail
  cat yok.txt 2> /dev/null
  echo 'Bu satır çalışmaz.'
)
echo "Kod: $?"
```

Parantez, ayarı ayrı bir kabukta tutar. Onu açık terminale tek başına yazma, ilk hatada pencere kapanır. Çıktı `Kod: 1` olur.

CMD'de önemli komutun altına `if errorlevel 1 exit /b 1` yaz. "Kod 1 veya daha büyükse dur" demektir.

## 4. Prova modu

Prova modu, ne yapılacağını yazar ama yapmaz. PowerShell'de `SupportsShouldProcess` eklersen `-WhatIf` hazır gelir:

```powershell
function Clear-OldNote {
  [CmdletBinding(SupportsShouldProcess = $true)]
  param([Parameter(Mandatory = $true)][string]$Yol)
  if ($PSCmdlet.ShouldProcess($Yol, 'Sil')) { Remove-Item $Yol }
}
$dosya = "$env:TEMP\ders10.txt"
Set-Content $dosya 'deneme'
Clear-OldNote $dosya -WhatIf
Test-Path $dosya
Clear-OldNote $dosya
Test-Path $dosya
```

İlk `Test-Path` `True` yazar, çünkü prova dosyaya dokunmadı. İkincisi `False` yazar.

```bash
not_sil() {
  if [[ ${2:-} == --dry-run ]]; then
    echo "Prova: $1 silinecekti."
    return 0
  fi
  rm -- "$1"
}
dosya="$(mktemp)"
not_sil "$dosya" --dry-run
ls "$dosya"
not_sil "$dosya"
```

CMD'de hazır bir prova seçeneği yoktur. Aynı düzeni `if /i "%~2"=="/prova"` ile kurarsın.

Geri alınamayan işten önce **onay** da iste. `ShouldProcess` kullanan PowerShell fonksiyonuna `-Confirm` yazmak soruyu kendiliğinden getirir. Bash'te soruyu sen sorarsın:

```bash
onay() {
  local yanit
  read -r -p "$1 [e/H] " yanit || return 1
  [[ $yanit == [eE] ]]
}
if onay 'Silinsin mi?'; then echo 'Silinecek.'; else echo 'Vazgeçildi.'; fi
```

`read -p` soruyu yazar ve yanıtı bekler. Büyük `H`, boş yanıtın "hayır" sayıldığını gösterir.

[PowerShell şablonu](../../templates/script.ps1) bu parçaları birleştirir. Dosyayı aç; parametre, hata ayarı ve prova satırlarını bul. `Set-StrictMode` satırı Bash'teki `-u` gibi tanımsız değişkeni hata sayar.

## Uygulama

8. derste yazdığın `gunluk-ozet` betiğini geliştir. Her adımdan sonra çalıştır:

1. Sonucun yazılacağı dosyayı parametre olarak al. Verilmezse yalnız ekrana yaz.
2. Hedef klasör yoksa anlaşılır bir ileti yaz ve `2` koduyla çık.
3. Yazma başarısız olursa hatayı yakala ve `1` koduyla çık.
4. Prova modunda hangi dosyaya ne yazılacağını göster, dosyayı oluşturma.

## Hız kazandıran kullanım

- **Hazır doğrulama kuralları:** `[ValidateRange(1, 100)]` sayı aralığı, `[ValidateSet('ozet', 'tam')]` seçenek listesi ister. İkincisini `Tab` da tamamlar.
- **Betiğine yardım ekle:** `<# .SYNOPSIS ... #>` bölümünü `Get-Help .\betik.ps1` gösterir.

## Sık karşılaşılan sorunlar

- **`catch` çalışmıyor:** Komuta `-ErrorAction Stop` ekle.
- **`$1: unbound variable`:** `-u` açıkken değer verilmemiştir. `${1:-}` yaz.
- **`grep` bir şey bulamayınca betik duruyor:** Eşleşme yoksa kodu `1` olur. Bekliyorsan `grep ... || true` yaz.
- **`-WhatIf` verdiğin hâlde iş yapıldı:** Değişiklik `ShouldProcess` koşulunun dışındadır.

## Kendini dene

1. `Show-FileCount` ve `dosya_say` fonksiyonlarını olmayan bir klasörle çağır. İletileri karşılaştır.
2. Bash prova örneğinde `--dry-run` ilk sırada da kabul edilsin.

## Betik görevin

Betiği sen yazacaksın.

- **Görev:** PowerShell şablonunun Bash sürümünü hazırla.
- **Dosya:** `templates/script.sh`
- **Gereksinimler:** `--dry-run` ve `--help` seçeneklerini tanır, bilinmeyen seçeneği standart hataya yazar. Başında amacını anlatan açıklama bulunur.
- **Bitti sayılması için:**
  - Seçeneksiz çalışınca `Template OK.` yazar, kod `0` olur.
  - `--dry-run` ile sistemi değiştirmediğini yazıp çıkar.
  - `--yanlis` ile kullanım bilgisini yazar, kod `2` olur.
  - `bash -n templates/script.sh` hata göstermez.

<details>
<summary>İpuçları</summary>

1. Şablonu satır satır oku, her satırın Bash karşılığını yanına not et.
2. Sıra: shebang, açıklama, hata ayarı, kullanım fonksiyonu, seçenekleri okuma, prova, iş.
3. Seçenekler için `while`, `$#`, `case` ve `shift` komutlarına bak: `help case`, `help shift`. `case` bir değeri kalıplarla karşılaştırır: `case "$cevap" in evet) echo tamam ;; *) echo bilinmiyor ;; esac`. Buradaki `*` "kalan her şey" demektir. `shift` ilk argümanı atar, `$2` artık `$1` olur.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [Bash şablonu](../../templates/script.sh).

---

- **Önceki:** [Koşullar ve döngüler](09-kosul-dongu.md)
- **Sonraki:** [Kullanıcılar ve izinler](../2-security/11-kullanici-izin.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md)
- **Tüm konular:** [Harita](../../MAP.md)
