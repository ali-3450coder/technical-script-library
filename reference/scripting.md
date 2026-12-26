---
tags: [rehber]
---

# Betik yazma

Betik yazarken unuttuğun yazımı bul: değişken, koşul, döngü, girdi, hata ve çıktı.

## Temel yazım

CMD sütunu `.bat` dosyası içindir. Açık pencerede `%%f` yerine `%f` yazılır.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Değer sakla | `set "ad=ali"` | `$ad = 'ali'` | `ad='ali'` |
| Değeri kullan | `"%ad%"` | `"$ad"` | `"$ad"` |
| Özelliği metne koy | Yok | `"$($dosya.Length) bayt"` | Yok |
| Komutun sonucunu sakla | `for /f "delims=" %%s in ('komut') do set "s=%%s"` | `$s = komut` | `s="$(komut)"` |
| Dosya varsa | `if exist "a.txt"` | `if (Test-Path -LiteralPath 'a.txt')` | `if [[ -e a.txt ]]; then` |
| Sayı karşılaştır | `if %n% gtr 5` | `if ($n -gt 5)` | `if (( n > 5 )); then` |
| Dosyalarda dolaş | `for %%f in (*.txt) do` | `foreach ($f in Get-ChildItem *.txt)` | `for f in ./*.txt; do` |
| Satır satır oku | `for /f "usebackq delims=" %%s in ("a.txt") do` | `foreach ($s in Get-Content a.txt)` | `while IFS= read -r s; do ... done < a.txt` |

CMD'de `for /f` boş satırları ve `;` ile başlayan satırları atlar. Komut birden çok satır yazarsa değişkende yalnız sonuncusu kalır.

## Diziler ve karma tablolar

| Ne yapmak istiyorsun? | PowerShell | Bash |
| :--- | :--- | :--- |
| Dizi oluştur | `$a = @('bir', 'iki')` | `a=(bir iki)` |
| Öğe ekle | `$a += 'uc'` | `a+=(uc)` |
| Öğe sayısı | `$a.Count` | `${#a[@]}` |
| Hepsini argüman ver | `komut @a` | `komut "${a[@]}"` |
| Ada göre sakla | `$t = @{ web = 80 }` | `declare -A t=([web]=80)` |
| Ada göre oku | `$t['web']` | `${t[web]}` |

`declare -A` Bash 4 ister. macOS ile gelen Bash 3.2'de yoktur.

## Girdi ve arayüz

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| İlk argüman | `%~1` | `param([string]$Ad)` | `$1` |
| Bütün argümanlar | `%*` | `$args` (aktarırken `@args`) | `"$@"` |
| Varsayılan değer | `if "%~1"=="" set "ad=ali"` | `param([string]$Ad = 'ali')` | `ad="${1:-ali}"` |
| Zorunlu girdi | `if "%~1"=="" exit /b 2` | `[Parameter(Mandatory)]` | `[[ $# -ge 1 ]] \|\| exit 2` |
| Betiğin klasörü | `%~dp0` | `$PSScriptRoot` | `"$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"` |
| Çıkış kodu ver | `exit /b 1` | `exit 1` | `exit 1` |
| Son çıkış kodu | `%ERRORLEVEL%` | `$LASTEXITCODE` | `$?` |

`$LASTEXITCODE` yalnız programların ve betiklerin kodunu tutar. Cmdlet'in başarılı olup olmadığını `$?` söyler. `$args`, `[CmdletBinding()]` kullanıldığında doldurulmaz.

## Hata, temizlik ve ileti

| Ne yapmak istiyorsun? | PowerShell | Bash |
| :--- | :--- | :--- |
| Hatada dur | `$ErrorActionPreference = 'Stop'` | `set -euo pipefail` |
| Hatayı yakala | `try { ... } catch { ... }` | `if ! komut; then ... fi` |
| Çıkarken temizle | `try { ... } finally { ... }` | `trap 'rm -rf -- "$gecici"' EXIT` |
| Geçici dosya | `$g = New-TemporaryFile` | `gecici="$(mktemp)"` |
| Geçici klasör | `New-Item -ItemType Directory (Join-Path $env:TEMP ([guid]::NewGuid()))` | `gecici="$(mktemp -d)"` |
| Hata iletisi yaz | `[Console]::Error.WriteLine('ileti')` | `echo 'ileti' >&2` |
| Zaman aşımı | `$is = Start-Job { ... }; if (-not (Wait-Job $is -Timeout 10)) { Stop-Job $is }` | `timeout 10 komut` |

Windows PowerShell 5.1'de `Stop` ayarı `git` gibi bir programın hata kodunu yakalamaz. Programdan sonra `$LASTEXITCODE` değerine bak.

## Denetleme

| Ne yapmak istiyorsun? | PowerShell | Bash |
| :--- | :--- | :--- |
| Adım adım izle | `Set-PSDebug -Trace 1`, kapat: `-Off` | `bash -x betik.sh` |
| Çalıştırmadan sözdizimine bak | `[scriptblock]::Create((Get-Content -Raw -Encoding UTF8 betik.ps1))` | `bash -n betik.sh` |
| Statik analiz | `Invoke-ScriptAnalyzer betik.ps1` | `shellcheck betik.sh` |
| Süre ölç | `Measure-Command { ... }` | `time komut` |

`Invoke-ScriptAnalyzer` ve `shellcheck` ayrıca kurulur. Windows PowerShell 5.1'de UTF-8 betikler için `Get-Content` komutuna `-Encoding UTF8` eklenir.

## Bu konunun dersleri

- [08. İlk betiğin](../lessons/1-basics/08-ilk-betik.md)
- [09. Koşullar ve döngüler](../lessons/1-basics/09-kosul-dongu.md)
- [10. Fonksiyon, parametre ve hata yönetimi](../lessons/1-basics/10-fonksiyon-hata.md)
- [30. Betikleri test etme ve CI](../lessons/4-workflow/30-test-ci.md)
- [33. PowerShell 7 ile 5.1 yan yana](../lessons/4-workflow/33-powershell-7.md)
- [34. Zsh ile hızlı terminal](../lessons/4-workflow/34-zsh.md)
- [35. Her yerde çalışan sh betiği](../lessons/4-workflow/35-tasinabilir-sh.md)
- [45. Tırnak, kaçış ve genişletme](../lessons/6-production/45-tirnak-genisletme.md)
- [46. Diziler ve karma tablolar](../lessons/6-production/46-veri-yapilari.md)
- [47. Nesne ve metin akışıyla çalışma](../lessons/6-production/47-nesne-akis.md)
- [48. Profesyonel komut arayüzü](../lessons/6-production/48-komut-arayuzu.md)
- [49. Sağlam betik: temizlik, kilit, yeniden deneme](../lessons/6-production/49-saglam-betik.md)
- [50. Hata ayıklama ve günlük tutma](../lessons/6-production/50-hata-ayiklama.md)
- [51. Performans ve paralel çalışma](../lessons/6-production/51-paralel-performans.md)
- [52. Güvenli betik yazma](../lessons/6-production/52-guvenli-betik.md)
- [53. Modül ve ortak kütüphane](../lessons/6-production/53-modul-kutuphane.md)
- [55. Bitirme projesi: betiğini yayımla](../lessons/6-production/55-bitirme-projesi.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
