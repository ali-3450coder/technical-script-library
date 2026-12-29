---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 30. Betikleri test etme ve CI

Bu dersin sonunda betiğindeki yazım hatasını çalıştırmadan bulacak, davranışını testle doğrulayacak ve bu denetimleri her değişiklikte otomatik çalıştıracaksın.

## Neden önemli?

Betiğini düzelttin, elle denedin, çalıştı. Bir hafta sonra küçük bir değişiklik eski bir özelliği bozdu ve kimse fark etmedi. Test, bugün doğru olanın yarın da doğru kaldığını her seferinde kontrol eder.

## Üç denetim

| Denetim | Sorduğu soru | Göremediği |
| :--- | :--- | :--- |
| Sözdizimi | Terminal bu dosyayı okuyabiliyor mu? | Yanlış sonuç, olmayan komut |
| Statik analiz | Bilinen riskli kalıp var mı? | Betiğin amacı |
| Test | Bu girdide beklenen sonuç çıkıyor mu? | Yazmadığın durumlar |

Ucuz olandan başla: önce sözdizimi, sonra analiz, sonra test. **CI** ise bunları her PR'da temiz bir makinede kendiliğinden çalıştırır.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sözdizimi | Yok | `Parser` (aşağıda) | `bash -n betik.sh` |
| Statik analiz | Yok | `Invoke-ScriptAnalyzer betik.ps1` | `shellcheck betik.sh` |
| Test | Yok | `Invoke-Pester` | `bats test.bats` |
| Çıkış kodunu gör | `echo %ERRORLEVEL%` | `$LASTEXITCODE` | `echo $?` |

CMD'nin yerleşik sözdizimi denetimi ve test aracı yoktur. CMD'de betiği deneme girdisiyle çalıştırıp `%ERRORLEVEL%` değerine bakarsın.

`bash -n` ve PowerShell `Parser` kurulum istemez. Diğerlerini ders sonunda kurabilirsin.

## Uygulama 1: Kurulumsuz denetim

Kapanmayan bir blok yaz ve betiği çalıştırmadan yakala.

**PowerShell**

```powershell
$dosya = Join-Path $env:TEMP 'bozuk.ps1'
Set-Content $dosya 'if ($true) { "merhaba"'
$hatalar = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($dosya, [ref]$null, [ref]$hatalar)
"Hata sayisi: $(@($hatalar).Count)"
$hatalar | ForEach-Object { 'Satir {0}: {1}' -f $_.Extent.StartLineNumber, $_.Message }
Remove-Item $dosya
```

**Bash**

```bash
d=$(mktemp -d) && cd "$d"
echo 'if true; then echo merhaba' > bozuk.sh
if bash -n bozuk.sh; then echo "gecti"; else echo "kaldi"; fi
echo 'if true; then echo merhaba; fi' > bozuk.sh
if bash -n bozuk.sh; then echo "gecti"; else echo "kaldi"; fi
cd / && rm -rf "$d"
```

PowerShell `Hata sayisi: 1` ve satır numarasını yazar. İletinin dili Windows diline göre değişir. Bash ilk denemede `unexpected end of file` ve `kaldi`, ikincide `gecti` yazar. Bu denetim betiği çalıştırmaz, içindeki silme komutu da çalışmaz.

## Uygulama 2: Geçen ve kalan test

Test üç adımdır: hazırla, çalıştır, karşılaştır. Önce doğru işlevi sına, sonra beklenen değeri bilerek boz. Hiç kalmayan bir test, hatayı yakaladığını kanıtlamaz.

**PowerShell**

```powershell
function Get-DiskDurumu([int]$BosYuzde) {
    if ($BosYuzde -lt 10) { 'uyari' } else { 'iyi' }
}
function Test-Esit($Ad, $Beklenen, $Gelen) {
    if ($Beklenen -eq $Gelen) { "GECTI $Ad" }
    else { "KALDI $Ad (beklenen: $Beklenen, gelen: $Gelen)"; $script:kalan++ }
}
$kalan = 0
Test-Esit 'az yer uyari verir' 'uyari' (Get-DiskDurumu 5)
Test-Esit 'sinir deger iyidir' 'iyi' (Get-DiskDurumu 10)
Test-Esit 'bilerek yanlis' 'uyari' (Get-DiskDurumu 50)
"Kalan test: $kalan"
```

**Bash**

```bash
disk_durumu() { if [ "$1" -lt 10 ]; then echo uyari; else echo iyi; fi; }
kalan=0
esit() {
    if [ "$2" = "$3" ]; then echo "GECTI $1"
    else echo "KALDI $1 (beklenen: $2, gelen: $3)"; kalan=$((kalan + 1)); fi
}
esit 'az yer uyari verir' uyari "$(disk_durumu 5)"
esit 'sinir deger iyidir' iyi "$(disk_durumu 10)"
esit 'bilerek yanlis' uyari "$(disk_durumu 50)"
echo "Kalan test: $kalan"
```

İki terminalde de aynı sonucu görmelisin:

```text
GECTI az yer uyari verir
GECTI sinir deger iyidir
KALDI bilerek yanlis (beklenen: uyari, gelen: iyi)
Kalan test: 1
```

`$script:kalan++` fonksiyonun içinden, dışarıdaki `$kalan` değişkenini bir artırır. `script:` yazılmazsa fonksiyon kendi kopyasını değiştirir. Bash'teki `[ ]`, `[[ ]]` denetiminin eski ve daha taşınabilir biçimidir, içindeki değişkenleri tırnağa almak gerekir.

Gerçek test dosyası kalan test varsa `exit 1` ile bitmelidir. CI başarıyı ekrandaki yazıdan değil, çıkış kodundan anlar.

Şimdi aynısını kendi betiklerinden biriyle yap. En çok hata sınırlarda çıkar: boş girdi, tam sınır değeri, boşluklu dosya adı, olmayan dosya.

## Test araçları

Araçlar aynı işi hazır komutlarla ve düzenli raporla yapar.

### Pester

Windows PowerShell 5.1 ile eski Pester 3.4 gelir. `Get-Module -ListAvailable Pester` sürümü gösterir. Aşağıdaki test onunla çalışır:

```powershell
$klasor = Join-Path $env:TEMP 'pester-deneme'
New-Item -ItemType Directory $klasor | Out-Null
@'
Describe 'Toplama' {
    It 'iki sayiyi toplar' { 2 + 3 | Should Be 5 }
    It 'bilerek kalir' { 2 + 3 | Should Be 6 }
}
'@ | Set-Content "$klasor\Toplama.Tests.ps1"
$sonuc = Invoke-Pester $klasor -PassThru
"Gecen: $($sonuc.PassedCount), kalan: $($sonuc.FailedCount)"
Remove-Item $klasor -Recurse
```

Sonunda `Gecen: 1, kalan: 1` görmelisin. Pester 5 ve sonrasında yazım `Should -Be 5` olur, eski yazım hata verir. İnternetteki örneklerin çoğu yeni yazımı kullanır, önce sürümüne bak.

### PSScriptAnalyzer, shellcheck ve bats

```powershell
# Sistemi değiştirir
Install-Module PSScriptAnalyzer -Scope CurrentUser
```

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt install shellcheck bats
```

Kaldırmak için `Uninstall-Module PSScriptAnalyzer` ve `sudo apt remove shellcheck bats`. Sonra `Invoke-ScriptAnalyzer betik.ps1` ve `shellcheck betik.sh` çalıştır. Shellcheck her uyarıya `SC2086` gibi bir kod verir. Bu kod, tırnaksız değişkenin boşlukta bölüneceğini söyler. Uyarıyı susturmadan önce nedenini oku.

Bir bats testi şöyle görünür:

```text
@test "olmayan dosyada hata verir" {
  run ./betik.sh yok.txt
  [ "$status" -eq 1 ]
}
```

`run` çıkış kodunu `$status`, ekrana yazılanı `$output` içine alır.

## GitHub Actions

Actions, `.github/workflows/` altındaki dosyaları okur. Bu deponun [lint.yml](../../.github/workflows/lint.yml) dosyasından bir parça:

```yaml
on:
  pull_request:
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - name: Check shell syntax
        run: find scripts templates -type f -name '*.sh' -print0 | xargs -0 -r -n1 bash -n
```

- `on`: Ne zaman çalışacak?
- `runs-on`: Hangi temiz makinede?
- `steps`: Sırayla hangi komutlar? Biri 0 dışında kod verirse iş kırmızı olur.

`checkout` deponun içeriğini makineye alır. Boşlukla girinti önemlidir, sekme kullanılmaz. Anahtarı bu dosyaya yazma. Başkasının hazır `uses:` adımını eklemeden önce kaynağını kontrol et.

## Hız kazandıran kullanım

- `bash -x betik.sh` her satırı çalıştırmadan önce ekrana yazar, hatanın yerini bulursun. Değişken değerleri de görünür, sır varsa çıktıyı paylaşma.
- `find scripts -name '*.sh' -print0 | xargs -0 -n1 bash -n` bütün betikleri tek seferde denetler.
- `gh run view --log-failed` yalnız başarısız CI adımının çıktısını gösterir.

## Sık karşılaşılan sorunlar

- **Yerelde geçiyor, CI'da kalıyor:** CI Linux'ta çalışır. Dosya adında büyük küçük harf, CRLF ve kurulu olmayan program en sık nedenlerdir.
- **`Permission denied`:** Betiğin çalıştırma izni Git'e kaydedilmemiş. `git update-index --chmod=+x betik.sh` ile ekle.
- **Pester `Should Be` satırında hata veriyor:** Sürümün 5 ya da daha yeni, `Should -Be` yaz.
- **Test bazen geçiyor, bazen kalıyor:** Saat, ağ ya da başka testten kalan dosyaya bağlı olabilir. Her test kendi klasörünü açsın ve silsin.

## Kendini dene

1. `Get-DiskDurumu` içindeki `-lt` işaretini `-le` yap. Hangi test kaldı ve neden?
2. Betiklerinden birinde var olmayan dosya girdisi için çıkış kodunu denetleyen bir test yaz.
3. lint.yml içinde ekrandaki metni de denetleyen adımı bul.

## Betik görevin

- **Görev:** Bu deponun CI dosyasına Linux betikleri için statik analiz adımı ekle.
- **Dosya:** `.github/workflows/lint.yml`
- **Gereksinimler:** `scripts/` ve `templates/` altındaki bütün `.sh` dosyalarını denetler. Boşluklu dosya adında çalışır. Uyarı varsa iş kırmızı olur, hiç dosya yoksa hata vermez. Var olan adımlar aynı kalır.
- **Bitti sayılması için:**
  1. PR'da yeni adım ayrı bir adla görünüyor.
  2. Bilerek eklediğin tırnaksız değişken adımı kırmızı yapıyor.
  3. Hatayı düzeltince adım yeşile dönüyor.
  4. Bilerek bozduğun satır birleştirmeden önce dalından çıktı.

<details>
<summary>İpuçları</summary>

- Aynı dosyadaki `bash -n` adımı dosyaları nasıl buluyor, ona bak.
- Önce `shellcheck --version` ile aracın CI makinesinde olduğunu göster.
- Sıra: komutu yerelde dene, dal aç, adımı ekle, PR'da kırmızı ve yeşil sonucu gör.

</details>

Bu adımın bitmiş hâli deponun kendi iş akışındadır: `.github/workflows/lint.yml` içindeki `Check shell scripts with ShellCheck`. Kendi denemeni kendi deponda ya da kopyanda yap.

---

- **Önceki:** [WSL ile iki dünyayı birleştirme](29-wsl.md)
- **Sonraki:** [Dallar, çakışma ve geçmişi düzenleme](31-git-dal-cakisma.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Betik yazma](../../reference/scripting.md)
- **Tüm konular:** [Harita](../../MAP.md)
