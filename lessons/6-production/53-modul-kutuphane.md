---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 53. Modül ve ortak kütüphane

Bu dersin sonunda tekrar eden fonksiyonları ortak bir dosyaya taşıyacak, Bash'te `source`, PowerShell'de modülle güvenle yükleyecek ve betiğinin hangi sürümde çalıştığını denetleyeceksin.

## Neden önemli?

Günlük yazan fonksiyonu altı betiğe kopyaladın. Birinde tarih hatasını düzelttin, beşinde kaldı. Ortak dosyada düzeltme bir kez yapılır. Ama ortak dosya bozulursa altı betik birden bozulur. Bu yüzden kütüphane küçük, denenmiş ve az değişen koddan oluşur.

## Ne zaman ayırmalı?

- **Ayır:** Aynı kod üçüncü kez gerekiyorsa ve üçünde de aynı nedenle değişecekse.
- **Ayırma:** Yalnız benziyorsa. İki farklı işi tek fonksiyona sıkıştırmak ona sürekli yeni seçenek ekletir.
- **Bedelini bil:** Betik artık tek dosya olarak kopyalanamaz, kütüphanesiyle birlikte gider.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Ortak kodu yükle | `call "%~dp0lib\gunluk.bat"` | `Import-Module` ya da `. dosya.ps1` | `source dosya.sh` |
| Betiğin klasörü | `%~dp0` | `$PSScriptRoot` | `${BASH_SOURCE[0]}` ile bulunur |
| Yalnız bazılarını dışa aç | Yok | `Export-ModuleMember` | Yok, ad kuralı |

## Bash: source

`source`, dosyayı **bulunduğun kabukta** çalıştırır. Fonksiyonlar ve değişkenler sende kalır. Ayrı süreç açılmadığı için dosyadaki `exit` ya da `set -e` senin betiğini de etkiler.

Üç sorun ve çözümü:

1. **Klasör:** `source lib/gunluk.sh`, betiğin klasörüne değil bulunduğun klasöre bakar. `${BASH_SOURCE[0]}` okunan dosyanın yoludur, tam klasörü ondan bul.
2. **Ad çakışması:** Bütün adlar ortaktır. Kütüphanedeki her ada aynı ön eki ver: `gunluk_yaz`, `gunluk_hata`.
3. **Ana betik mi?** Çalıştırılan dosyada `${BASH_SOURCE[0]}` ile `$0` aynıdır, `source` ile yüklenende farklıdır. Denetim, dosyayı hem araç hem kütüphane yapar ve fonksiyonlarını iş başlamadan test etmeni sağlar.

**Okumadan önce sor:** `rapor.sh` dosyası `source` edildiğinde `main` fonksiyonunun çalışmasını hangi satır engeller?

```bash
d="$(mktemp -d)" && mkdir "$d/lib"
cat > "$d/lib/gunluk.sh" <<'EOF'
[[ -n ${GUNLUK_YUKLU:-} ]] && return 0
GUNLUK_YUKLU=1
gunluk_yaz() { printf '%s [%s] %s\n' "$(date +%H:%M:%S)" "$1" "$2" >&2; }
EOF
cat > "$d/rapor.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
klasor="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$klasor/lib/gunluk.sh"
selam() { echo "Merhaba, $1"; }
main() { gunluk_yaz BILGI 'başladı' 2>&1; selam "${1:-dünya}"; }
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
EOF
cd /
echo '--- çalıştırıldı'; bash "$d/rapor.sh" ali
echo '--- source edildi'; ( source "$d/rapor.sh"; selam test )
rm -r -- "$d"
```

İlkinde günlük satırı ve `Merhaba, ali` çıkar. İkincisinde `main` çalışmaz, yalnız çağırdığın `selam` yanıt verir. Örnek `/` klasöründen çalıştığı hâlde kütüphaneyi bulur. Kütüphanenin ilk satırı ikinci yüklemeyi atlar, `return` burada dosyayı okumayı bitirir.

Kütüphane yüklenince iş yapmasın, `exit` kullanmasın, kabuk ayarını değiştirmesin. Hatayı `return` koduyla bildirsin, çıkma kararını ana betik versin. Yukarıdaki `rapor.sh` ise `set -euo pipefail` satırını `source` eden kabuğa da taşır. Örnekte `( )` bu yüzden var. Testte de onu alt kabukta yükle.

## PowerShell: dot-source ve modül

**Dot-source** (`. .\ortak.ps1`) Bash'teki `source` gibidir: her fonksiyon ve değişken sana karışır. Kısa deneme ve test için yeter. Bash'teki "ana betik mi?" denetiminin karşılığı, fonksiyonlardan sonra ve asıl işten önce yazılan `if ($MyInvocation.InvocationName -eq '.') { return }` satırıdır. Test dosyası betiği dot-source eder, yavaş ya da ağa çıkan fonksiyonu aynı adla yeniden tanımlar ve gerisini dener.

**Modül** (`.psm1`) kendi alanında çalışır. İçindeki yardımcı fonksiyonlar ve `$script:` değişkenleri gizli kalır, yalnız dışa açtıkların görünür. Kütüphane için bunu seç.

- `Export-ModuleMember` dışa açılacak adları sayar. Yazmazsan bütün fonksiyonlar açılır, değişkenler açılmaz.
- **Bildirim dosyası** (`.psd1`) modülün kimliğidir: sürüm, yazar, desteklediği PowerShell, dışa açtıkları. `New-ModuleManifest` oluşturur. `RootModule` yazmazsan `.psm1` dosyan yüklenmez. 5.1 bu dosyayı UTF-16 yazar, Git de onu ikili sayıp farkını göstermez. Depoya eklemeden önce çevir: `(Get-Content a.psd1) | Set-Content a.psd1 -Encoding ASCII`.
- Klasör ve `.psd1` adı aynı olmalıdır, yoksa modül klasör yoluyla bulunmaz. `.psm1` adını `RootModule` belirler, onu da aynı tutmak okumayı kolaylaştırır.

**Okumadan önce sor:** Modül yüklendikten sonra `Format-Row` fonksiyonunun dışarıdan gizli kalmasını hangi satır sağlar?

```powershell
$d = Join-Path $env:TEMP 'ders53'
$m = Join-Path $d 'TslGunluk'
$null = New-Item -ItemType Directory -Force $m
@'
$script:Sayac = 0
function Format-Row([string]$Metin) { '{0:HH:mm:ss} {1}' -f (Get-Date), $Metin }
function Write-TslLog {
  [CmdletBinding()]
  param([Parameter(Mandatory = $true)][string]$Metin)
  $script:Sayac++
  Format-Row "[$script:Sayac] $Metin"
}
Export-ModuleMember -Function Write-TslLog
'@ | Set-Content (Join-Path $m 'TslGunluk.psm1') -Encoding UTF8
$bilgi = @{
  Path              = Join-Path $m 'TslGunluk.psd1'
  RootModule        = 'TslGunluk.psm1'
  ModuleVersion     = '1.0.0'
  Author            = 'ali'
  PowerShellVersion = '5.1'
  FunctionsToExport = 'Write-TslLog'
}
New-ModuleManifest @bilgi
Import-Module $bilgi.Path
Write-TslLog 'ilk'
Write-TslLog 'ikinci'
Get-Command -Module TslGunluk | Format-Table Name, Version
"Gizli fonksiyon görünüyor mu? $([bool](Get-Command Format-Row -ErrorAction SilentlyContinue))"
Remove-Module TslGunluk
Remove-Item $d -Recurse
```

Sayaç 1 ve 2 olur, tabloda yalnız `Write-TslLog` durur, son satır `False` yazar. `-Author` vermezsen dosyaya Windows kullanıcı adın yazılır.

Betiğinden yüklerken yolu `$PSScriptRoot` ile kur: `Import-Module (Join-Path $PSScriptRoot '..\lib\TslGunluk') -Force`. `-Force` yüklü eski kopyayı yeniler, geliştirirken gerekir.

### Onaylı fiiller ve modül yolu

PowerShell komutları `Fiil-İsim` biçimindedir ve fiiller listeden seçilir. Böylece kullanıcı adı tahmin edebilir: okuyan komut `Get`, sınayan `Test` ile başlar. Listeyi `Get-Verb` verir. Listede olmayan fiil çalışır ama `Import-Module` uyarı yazar. İsme kısa bir ön ek ekle (`TslLog`), başka modülle çakışmasın.

Yol vermeden `Import-Module TslGunluk` yazınca PowerShell `$env:PSModulePath` içindeki klasörlere bakar. Bu depoda modülü kurma, göreli yolla yükle. Çalışan betik, sistemde kurulu olana bağlı kalmaz.

## Sürüm ve taşınabilirlik

Yanlış sürümde yarıda bozulmak yerine baştan dur:

```powershell
#Requires -Version 5.1
"Sürüm $($PSVersionTable.PSVersion), tür $($PSVersionTable.PSEdition)"
if ($PSVersionTable.PSVersion.Major -ge 7) { 'Paralel yol' } else { 'Start-Job yolu' }
```

```bash
if (( BASH_VERSINFO[0] < 4 )); then echo 'Bash 4 ya da yenisi gerekir.' >&2; exit 2; fi
echo "Bash ${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"
```

`#Requires` betik dosyası başlamadan denetlenir, satırın yeri önemli değildir. Yalnız 7 için `#Requires -Version 7.0` yaz. `PSEdition` 5.1'de `Desktop`, 7'de `Core` olur.

| Konu | Dikkat |
| :--- | :--- |
| 5.1 ve BOM | 5.1, BOM işareti olmayan UTF-8 betiği eski kodlamayla okur, Türkçe harf bozulur. Bu depo BOM kabul etmez, `.ps1` iletilerini ASCII yaz. |
| 5.1 ve `Set-Content` | Varsayılan kodlama 7'den farklıdır. `-Encoding` değerini açık yaz. |
| `$IsWindows` | 5.1'de yoktur. `PSEdition` ile denetle. |
| 7 yazımı | `&&`, `??` ve `a ? b : c` 5.1'de sözdizimi hatasıdır. |
| macOS | Bash 3.2 gelir: `declare -A`, `mapfile` ve `wait -n` yoktur. |
| GNU farkı | `sed -i`, `date -d`, `stat -c` macOS'ta aynı çalışmaz. |

Destekleyeceğin sürümleri betik kartına yaz ve yalnız denediğini iddia et.

## Hız kazandıran kullanım

- `declare -F` yüklü Bash fonksiyonlarını listeler. `source` öncesi ve sonrası farkına bak.
- `Get-Command -Module TslGunluk` modülün verdiği komutları gösterir.
- `Test-ModuleManifest .\TslGunluk.psd1` bildirim dosyasını denetler.

## Sık karşılaşılan sorunlar

- **`source: No such file or directory`:** Yol çalışma klasörüne göre çözülmüş. `BASH_SOURCE` ile kur.
- **Modülü düzelttim, eski hâli çalışıyor:** `Import-Module ... -Force` yaz ya da yeni pencere aç.
- **Fonksiyon görünmüyor:** Hem `Export-ModuleMember` hem `FunctionsToExport` içinde olmalı.
- **`$PSScriptRoot` boş:** Satırı pencereye yapıştırmışsın. Yalnız dosyadan çalışırken dolar.
- **`source` sonrası pencere kapandı:** Dosyada `exit` ya da `set -e` var.

## Kendini dene

1. Bash örneğinde `if` satırının yerine yalnız `main "$@"` yaz ve yeniden çalıştır. `source` edilince ne değişti?
2. Modüldeki `Export-ModuleMember` satırını sil, `FunctionsToExport` kalsın. `Format-Row` göründü mü? Nedenini açıkla.
3. `Get-Verb | Group-Object Group` çalıştır. Silme ve denetleme için hangi fiiller var?

## Betik görevin

- **Görev:** 50. derste yazdığın günlük fonksiyonunu ortak kütüphaneye taşı ve yanına bir onay fonksiyonu ekle. Eski iki dosyayı sil.
- **Dosya:** `scripts/lib/common.sh` ve `scripts/lib/TslCommon/TslCommon.psm1`, `.psd1`
- **Gereksinimler:** İki fonksiyon verir. Günlük, 50. dersteki ölçütleri korur. Onay: soruyu sorar, `evet` ya da `hayır` döndürür, varsayılan yanıt "hayır"dır, otomasyon için soruyu atlatan bir seçeneği vardır. Yüklenince ekrana bir şey yazmaz ve ayar değiştirmez.
- **Bitti sayılması için:**
  1. Önceki betiklerinden biri kütüphaneyi kullanıyor, başka bir klasörden çağrılınca da çalışıyor.
  2. Girdi yoksa onay takılmıyor, "hayır" sayıyor. Bash'te `< /dev/null`, PowerShell'de `powershell -NonInteractive -File ...` ile dene. İkincisinde `Read-Host` hata fırlatır, onu yakala.
  3. İki kez yüklemek hata vermiyor.
  4. PowerShell'de yalnız iki komut dışa açık.

<details>
<summary>İpuçları</summary>

1. Önce kullanan betikte çağrının nasıl görünmesini istediğini yaz, sonra kütüphaneyi ona göre kur.
2. Bash: `read -r -p`, `return`, ön ek. PowerShell: `ShouldProcess`, `Read-Host`, `Export-ModuleMember`.
3. CI yalnız `.ps1` ve `.sh` dosyalarına bakıyor. `.psm1` için denetimi de genişlet.

</details>

---

- **Önceki:** [Güvenli betik yazma](52-guvenli-betik.md)
- **Sonraki:** [Depo yönetimi ve güvenli CI](54-depo-yonetimi.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
