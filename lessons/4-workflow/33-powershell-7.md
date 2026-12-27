---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, workflow]
---

# 33. PowerShell 7 ile 5.1 yan yana

Bu dersin sonunda bilgisayarındaki iki PowerShell'i ayırt edecek, aralarındaki farkları bilecek ve ikisinde de çalışan betik yazacaksın.

## Neden önemli?

İnternette bulduğun `git pull && npm test` satırını PowerShell'e yazdın ve "geçerli bir ayırıcı değil" hatası aldın. Komut doğru, yalnız başka bir PowerShell için yazılmış. Windows'ta aynı adı taşıyan iki ayrı program vardır.

## Neden iki tane var?

PowerShell bir .NET programıdır. **.NET**, programların üzerinde çalıştığı hazır bir altyapıdır. Microsoft bu altyapıyı baştan yazınca PowerShell de ikiye ayrıldı:

```text
.NET Framework (yalnız Windows)       --> Windows PowerShell 5.1   powershell.exe
.NET (Windows, Linux, macOS)          --> PowerShell 7             pwsh.exe
```

| | Windows PowerShell 5.1 | PowerShell 7 |
| :--- | :--- | :--- |
| Nereden gelir? | Windows ile kurulu gelir | Sen kurarsın |
| Komutu | `powershell` | `pwsh` |
| `PSEdition` değeri | `Desktop` | `Core` |
| Profil klasörü | `Documents\WindowsPowerShell` | `Documents\PowerShell` |

7'yi kurmak 5.1'in yerine geçmez. İkisi ayrı klasörde durur, profilleri ve modül klasörleri de ayrıdır. 5.1'i kaldırmaya çalışma, Windows'un bir parçasıdır. Yeni özellikler yalnız 7'ye gelir.

Bu dersteki `powershell` bloklarının hepsi 5.1'de çalışır. 7'ye özgü satırlar, yanlışlıkla 5.1'e yapıştırma diye satır içinde verilir.

## Hangisindeyim?

```powershell
$PSVersionTable.PSVersion.ToString()
$PSVersionTable.PSEdition
[Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
(Get-Process -Id $PID).Path
Get-Command powershell, pwsh -ErrorAction SilentlyContinue | Select-Object Name, Source
```

5.1'de ilk üç satır `5.1` ile başlayan bir sürüm (örneğin `5.1.26100.10248`), `Desktop` ve `.NET Framework 4.8` ile başlayan bir ad olur. Dördüncü satır, içinde bulunduğun programın dosyasını gösterir. Sonuncusu hangilerinin kurulu olduğunu listeler. `pwsh` satırı yoksa 7 kurulu değildir.

## Yan yana kurma

Belgeye göre Windows 10 ve 11'de önerilen yol winget'tir:

```powershell
# Sistemi değiştirir
winget install --id Microsoft.PowerShell --source winget
```

Geri alma: `winget uninstall --id Microsoft.PowerShell`. Kurulumdan sonra yeni pencere aç ve `pwsh` yaz. Geri dönmek için `exit` yeter. Belgeye göre bu komut 7.6'dan beri MSIX paketini kurar: yalnız senin hesabına kurulur, PowerShell uzak bağlantısı kabul etmez.

**Linux'ta** da çalışır. Ubuntu'da Microsoft'un paket deposu eklenir, sonra `sudo apt install powershell` ile kurulur. Depoyu ekleme adımları sürüme göre değişir, [resmi sayfadan](https://learn.microsoft.com/powershell/scripting/install/install-ubuntu) izle. Linux'ta `Get-Service` ve `Get-CimInstance` gibi Windows'a bağlı komutlar yoktur.

### Hangi sürüm destekleniyor?

**LTS** (uzun süreli destek) sürümü daha uzun süre güvenlik düzeltmesi alır. [Microsoft'un destek tablosu](https://learn.microsoft.com/powershell/scripting/install/powershell-support-lifecycle) şu tarihleri verir (26 Aralık 2026'da bakıldı):

- **7.6 (LTS):** 14 Kasım 2028'e kadar destekleniyor, bunu kur.
- **7.5 ve 7.4 (LTS):** İkisinin de desteği 10 Kasım 2026'da bitti.

Windows PowerShell 5.1'in desteği Windows'unkine bağlıdır. Bu tarihler değişir, kurmadan önce tabloya yeniden bak.

## Yeni yazımlar

| İş | PowerShell 7 | 5.1'deki karşılığı |
| :--- | :--- | :--- |
| Başarılıysa sürdür | `git pull && npm test` | `git pull; if ($?) { npm test }` |
| Başarısızsa yap | `git pull \|\| 'olmadı'` | `git pull; if (-not $?) { 'olmadı' }` |
| Boşsa yedek değer | `$ad ?? 'yok'` | `if ($null -eq $ad) { 'yok' } else { $ad }` |
| Boşsa ata | `$ad ??= 'yok'` | `if ($null -eq $ad) { $ad = 'yok' }` |
| Koşula göre değer | `$x -gt 5 ? 'çok' : 'az'` | `if ($x -gt 5) { 'çok' } else { 'az' }` |
| Paralel döngü | `1..5 \| ForEach-Object -Parallel { $_ }` | `Start-Job`, ayrıntısı 51. derste |

`??` yalnız `$null` değerine bakar, boş metin (`''`) dolu sayılır. `git`, `npm` gibi dış programlarda 5.1 karşılığında `$LASTEXITCODE -eq 0` denetimi `$?` değerinden daha güvenilirdir. 5.1'de hata akışı yönlendirilirse (`2>&1`, `2>$null`) program başarılıyken bile `$?` `False` olabilir, parantez içindeki komut başarısızken de `True` kalır.

### Tahmin et: sürüm koşulu betiği korur mu?

Aşağıdaki dosya, `&&` satırını yalnız 7'de çalışacak biçimde koşula alır. 5.1'de `basladi` yazar mı?

```powershell
$f = Join-Path $env:TEMP 'ders33.ps1'
Set-Content $f '"basladi"; if ($PSVersionTable.PSVersion.Major -ge 7) { whoami && "bitti" }'
powershell -NoProfile -ExecutionPolicy Bypass -File $f 2>&1 | Select-String 'basladi|&&'
Set-Content $f ("#Requires -Version 7.0`r`n" + (Get-Content $f))
powershell -NoProfile -ExecutionPolicy Bypass -File $f 2>&1 | Select-String 'requires'
Remove-Item $f
```

<details>
<summary>Beklenen sonuç</summary>

`basladi` tek başına bir satır olarak hiç yazılmaz, yalnız `&&` işaretinden yakınan hata satırları çıkar. PowerShell önce **bütün dosyayı okuyup çözümler**, sonra ilk satırı çalıştırır. Koşul, çözümlenemeyen yazımı koruyamaz.

İkinci deneme anlaşılır bir ileti verir: betik 7.0 istiyor, buradaki sürüm 5.1. `#Requires` satırı çözümleme hatasından önce denetlenir.

</details>

**Farklıysa:** İlk komut `basladi` yazdıysa `powershell` yerine `pwsh` çalıştırmışsındır.

Kural: yeni yazım kullanan dosyanın başına `#Requires -Version 7.0` koy. İki sürümde de çalışacak dosyada yeni yazımı hiç kullanma.

## Aynı komut, farklı davranış

Yeni yazım hemen hata verir ve fark edilir. Asıl tehlike, iki sürümde de çalışıp farklı sonuç veren komuttur.

### Dosya kodlaması

7'de bütün yazma komutları BOM'suz UTF-8 üretir. **BOM**, dosyanın başında kodlamayı söyleyen birkaç gizli bayttır. 5.1'de varsayılan, komuttan komuta değişir. İlk üç bayta bak:

```powershell
$d = (New-Item -ItemType Directory (Join-Path $env:TEMP 'ders33')).FullName
'ığüş' > "$d\ok.txt"
'ığüş' | Set-Content "$d\set.txt"
'ığüş' | Set-Content "$d\utf8.txt" -Encoding UTF8
[IO.File]::WriteAllText("$d\bomsuz.txt", 'ığüş', (New-Object Text.UTF8Encoding $false))
Get-ChildItem $d | ForEach-Object { '{0,-11} {1}' -f $_.Name, (([IO.File]::ReadAllBytes($_.FullName))[0..2] -join ' ') }
Remove-Item $d -Recurse
```

```text
bomsuz.txt  196 177 196
ok.txt      255 254 49
set.txt     253 240 252
utf8.txt    239 187 191
```

`255 254` UTF-16, `239 187 191` BOM'lu UTF-8 işaretidir. `set.txt` Windows'un eski Türkçe kod sayfasıyla yazılmıştır. İki sürümde aynı dosya gerekiyorsa ya `-Encoding` ver ya da son yoldaki gibi BOM'suz yaz. `-Encoding UTF8` 5.1'de BOM ekler, 7'de eklemez.

Betik dosyasında durum terstir: Windows PowerShell 5.1, içinde ASCII dışı karakter (Türkçe harf gibi) geçen `.ps1` dosyasını BOM'suz UTF-8 ise bozuk okur; bu yüzden 5.1 için Türkçe metin taşıyan yerel `.ps1` dosyaları BOM'lu UTF-8 kaydedilir (7 ikisini de okur). Ancak bu deponun CI denetimi (`.github/workflows/lint.yml`) UTF-8 BOM'u reddeder; bu nedenle depoya eklenen `.ps1` betikleri BOM'suz kaydedilir ve çıktı iletilerinde ASCII karakterler kullanılır (ayrıntısı [53. derste](../6-production/53-modul-kutuphane.md)).

### JSON

7'de `ConvertFrom-Json -AsHashtable`, sonucu nesne yerine karma tablo verir. 5.1'de tablonun en üst katını kendin kurarsın:

```powershell
$nesne = '{"ad":"ali","port":8080}' | ConvertFrom-Json
$tablo = @{}
foreach ($p in $nesne.PSObject.Properties) { $tablo[$p.Name] = $p.Value }
$tablo['port']
$liste = '[1,2,3]' | ConvertFrom-Json
($liste | Measure-Object).Count
('[1,2,3]' | ConvertFrom-Json | Measure-Object).Count
```

Çıktı 5.1'de `8080`, `3` ve `1` olur. 5.1 diziyi borudan tek parça geçirir, 7 öğelerine ayırır ve sonda da `3` yazar. Önce değişkene almak iki sürümde de aynı sonucu verir.

### Web hatası

İki sürümde de 404 yanıtı `catch` bloğuna düşer, ama hatanın türü değişir: 5.1'de `System.Net.WebException`, 7'de `HttpResponseException`. Türe göre değil, duruma göre karar ver:

```powershell
try { Invoke-RestMethod https://example.com/yok -TimeoutSec 15 }
catch {
  $kod = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
  if ($kod) { "Sunucu yanıtı: $kod" } else { "Bağlantı yok: $($_.Exception.Message)" }
}
```

`Sunucu yanıtı: 404` görmelisin. 7'de `-SkipHttpErrorCheck` hatayı hiç oluşturmaz, yanıtı olağan sonuç gibi verir. 5.1'de `Invoke-WebRequest` için `-UseBasicParsing` yaz, 7 bu davranışı zaten hep uygular.

**Programlara argüman:** 5.1, dış programa giden değerin içindeki çift tırnağı düşürür ve boş argümanı göndermez. 7.3 bunu düzeltti. 5.1 için eklenen `\"` kaçışı, 7.3 ve sonrasında fazlalık olur. JSON'u satırda değil dosyada ver, iki sürümde de çalışır. Ayrıntısı [45. derste](../6-production/45-tirnak-genisletme.md).

### Kalkan komutlar

`Get-WmiObject` ve `Get-EventLog` 7'de yoktur. Yerlerine `Get-CimInstance` ve `Get-WinEvent` yaz, ikisi de iki sürümde çalışır. `New-WebServiceProxy`, `Checkpoint-Computer` ve `Restore-Computer` da kalktı. Bunlara gerek varsa işi 5.1'de yap.

Yalnız 5.1 için yazılmış bir **modül** 7'de çoğu zaman yine açılır. 7 arkada gizli bir 5.1 süreci başlatır, komutu orada çalıştırır. Elle istemek için: `Import-Module Ad -UseWindowsPowerShell`. Dönen nesneler kopyadır: özelliklerini okursun, `.Stop()` gibi yöntemlerini çağıramazsın.

## Uygulama: iki sürümde çalışan betik

Bu işlev üç alışkanlığı birleştirir: eski yazım, açık kodlama ve sürüm yerine **yetenek** sorma. Çalıştırmadan önce bul: Linux'ta hangi koşul `True` olur?

```powershell
function Get-Ortam {
  $eski = $PSVersionTable.PSEdition -eq 'Desktop'
  $windows = $eski -or $IsWindows
  $paralel = (Get-Command ForEach-Object).Parameters.ContainsKey('Parallel')
  [pscustomobject]@{ Surum = "$($PSVersionTable.PSVersion)"; Windows = $windows; Paralel = $paralel }
}
Get-Ortam
```

5.1'de `Windows` değeri `True`, `Paralel` değeri `False` olur. `$IsWindows` değişkeni 5.1'de **yoktur**, boş sayılır. Tek başına `if ($IsWindows)` yazan betik, 5.1'de Windows'ta olmadığını sanır. Önce `Desktop` sorusunu sormak bunu çözer: 5.1 yalnız Windows'ta çalışır.

Linux'ta `$eski` ve `$IsWindows` ikisi de `False` olur. Orada yolu `\` ile birleştirme, `Join-Path` kullan. Büyük küçük harf de önemlidir: `Rapor.txt` ile `rapor.txt` iki ayrı dosyadır.

7 kuruluysa aynı dosyayı `powershell -NoProfile -File .\betik.ps1` ve `pwsh -NoProfile -File .\betik.ps1` ile çalıştırıp çıktıyı karşılaştır.

**Hangisi için yazmalı?** Betik başkasının Windows'unda çalışacaksa 5.1'e uygun yaz, kurulum istemez. Yalnız sen ya da CI kullanacaksa 7'yi seç ve `#Requires` koy. CMD'den çağırırken adı açık yaz: `powershell -File` 5.1'i, `pwsh -File` 7'yi başlatır.

## Hız kazandıran kullanım

- PowerShell'de `pwsh -NoProfile -Command '$PSVersionTable.PSVersion'` (CMD'de çift tırnakla `"$PSVersionTable.PSVersion"`) pencere değiştirmeden 7'yi dener.
- `winget list --id Microsoft.PowerShell --upgrade-available` yeni sürüm olup olmadığını söyler.

## Sık karşılaşılan sorunlar

- **`The token '&&' is not a valid statement separator`:** 5.1'desin. `pwsh` aç ya da tablodaki karşılığı yaz.
- **`pwsh` tanınmıyor:** Kurulu değil ya da pencere kurulumdan önce açıldı. Yeni pencere aç.
- **Profilim ve kısayollarım 7'de yok:** Profiller ayrıdır. Ortak satırları bir dosyaya koy, iki profilden de `.` ile yükle.

## Kendini dene

1. `$sonuc = (Test-Path $env:TEMP) ? 'var' : 'yok'` satırını 5.1'de çalışır hâle getir.
2. `$IsWindows` yazan ama sürüm denetlemeyen bir betik 5.1'de hangi yanlışa düşer? Bir örnekle göster.
3. Bir klasördeki `.ps1` dosyalarından hangilerinin BOM'suz olduğunu bul.

## Betik görevin

- **Görev:** Bir betiğin 5.1 ve 7 arasında takılacağı yerleri raporla.
- **Dosya:** `scripts/system/ps-compat-check.ps1`
- **Gereksinimler:** Dosya ya da klasör yolu alır, incelediği betiği asla çalıştırmaz. Kalkan komutları, 5.1'de çözümlenmeyen yazımı, `-Encoding` verilmemiş dosya yazmayı ve BOM'suz Türkçe harfi arar. Her bulgu için dosya, satır, sorun ve öneri verir. Kendisi iki sürümde de çalışır.
- **Bitti sayılması için:**
  1. İçinde `Get-WmiObject` geçen açıklama satırını bulgu saymaz.
  2. Temiz dosyada `0`, bulgu varsa `1`, yol yoksa `2` koduyla çıkar.
  3. `#Requires -Version 7.0` yazan dosyada `&&` için uyarı vermez.
  4. Kendi dosyasını denetleyince bulgu çıkmaz.

<details>
<summary>İpuçları</summary>

1. Metinde aramak açıklamaları da yakalar. `[Management.Automation.Language.Parser]::ParseFile` sana çözümlenmiş ağacı ve hataları verir.
2. Ağaçta `FindAll` ile `CommandAst` türünü ara, adı `GetCommandName()` verir. `ScriptRequirements` özelliği `#Requires` satırını taşır.
3. BOM için `[IO.File]::ReadAllBytes`, satır numarası için `Extent.StartLineNumber`.
4. 7'de çalışırken `&&` hata vermez. O durumda bunu ağaçtaki `PipelineChainAst` türünden anla. Bu tür 5.1'de yoktur, adını metin olarak karşılaştır.

</details>

---

- **Önceki:** [Git'te kaybolanı geri getirme](32-git-kurtarma.md)
- **Sonraki:** [Zsh ile hızlı terminal](34-zsh.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
