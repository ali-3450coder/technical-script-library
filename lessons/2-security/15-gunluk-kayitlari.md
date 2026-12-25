---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, security]
---

# 15. Günlük kayıtlarını okuma

Bu dersin sonunda günlük kayıtlarını zamana ve öneme göre süzecek, son 24 saatin hatalarını kaynağına göre gruplayacaksın.

## Neden önemli?

Bilgisayar gece yeniden başlamış ama nedenini bilmiyorsun. Sistem bunu büyük olasılıkla yazmıştır. İş, binlerce satır içinden doğru zamanı ve kaynağı seçmektir.

## Kayıtlar nerede?

Windows kayıtları **olay günlüğünde** tutar. En çok kullanılan üçü:

- **System:** Sürücüler, servisler, açılış ve kapanış.
- **Application:** Programların yazdığı kayıtlar.
- **Security:** Oturum açma ve yetki kayıtları. Okumak için yönetici gerekir.

Systemd kullanan Linux dağıtımlarında kayıtlar **journal** içindedir ve `journalctl` ile okunur. Bazı programlar `/var/log` altına ayrıca dosya yazar.

> [!IMPORTANT]
> Boş sonuç "olay yok" demek olmayabilir. Security günlüğünü yükseltilmemiş terminalde `-FilterHashtable` ile sorarsan PowerShell yetki hatası yerine "No events were found" yazabilir. Önce yetkini kontrol et.

Journal, yetkin yoksa yalnız kendi oturumunun kayıtlarını gösterir. Sistem kayıtlarını `sudo` olmadan okumak için `systemd-journal` grubunda olman gerekir. Ubuntu ve Debian'da `adm` grubu da yeter. Üyeliğini `id -nG` ile gör. Tek seferlik iş için gruba girme, `sudo journalctl` kullan.

## Süzme

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Son 5 kayıt | `wevtutil qe System /c:5 /rd:true /f:text` | `Get-WinEvent -LogName System -MaxEvents 5` | `journalctl -n 5` |
| Yalnız hatalar | `wevtutil qe System /q:"*[System[(Level=2)]]" /c:5 /rd:true /f:text` | `Get-WinEvent -FilterHashtable @{LogName='System';Level=2} -MaxEvents 5` | `journalctl -p err -n 5` |
| Belirli servis | Yok | `Get-WinEvent -FilterHashtable @{LogName='System';ProviderName='Service Control Manager'} -MaxEvents 5` | `journalctl -u cron` |
| Canlı izle | Yok | Yok | `journalctl -f` |
| Oturum geçmişi | Yok | Security günlüğü, olay 4624 | `last` |

Önem değerleri iki sistemde farklıdır:

| Anlam | Windows `Level` | Linux `-p` |
| :--- | :--- | :--- |
| Kritik | `1` | `crit` (2) |
| Hata | `2` | `err` (3) |
| Uyarı | `3` | `warning` (4) |
| Bilgi | `4` | `info` (6) |

`journalctl -p err` hata ile birlikte daha ağır kayıtları da getirir. Windows'ta istediğin düzeyleri tek tek yazarsın: `Level=1,2`.

Bütün kayıtları alıp `Where-Object` ile elemek yavaştır. `-FilterHashtable` koşulu günlüğe gönderir, yalnız uyan kayıtlar gelir. Sık kullanılan anahtarlar `LogName`, `Level`, `Id`, `ProviderName`, `StartTime` ve `EndTime` değerleridir.

## Uygulama

Son 24 saatteki hataları kaynağına göre grupla. Bu bloklar yalnızca okur.

**CMD**

CMD gruplama yapamaz. Son hataları listeler. `86400000`, 24 saatin milisaniye karşılığıdır.

```bat
wevtutil qe System /c:5 /rd:true /f:text /q:"*[System[(Level=1 or Level=2) and TimeCreated[timediff(@SystemTime) <= 86400000]]]"
```

**PowerShell**

```powershell
$filtre = @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = (Get-Date).AddHours(-24) }
$olaylar = Get-WinEvent -FilterHashtable $filtre -ErrorAction SilentlyContinue
$olaylar | Group-Object ProviderName | Sort-Object Count -Descending |
    Format-Table Count, Name -AutoSize
```

Örnek çıktı:

```text
Count Name
----- ----
    4 Microsoft-Windows-WindowsUpdateClient
    3 MsiInstaller
    1 Microsoft-Windows-DistributedCOM
```

Hiç hata yoksa tablo boş kalır. Bash bloğu da aynı düzende sayı ve kaynak yazar.

**Bash**

```bash
journalctl -p err --since "24 hours ago" -o json --no-pager |
  grep -o '"SYSLOG_IDENTIFIER":"[^"]*"' | cut -d'"' -f4 |
  sort | uniq -c | sort -rn
```

En çok yazan kaynak her zaman asıl neden değildir. Sorunun başladığı dakikaya git, ilk hatayı bul ve ondan hemen önceki kayıtları oku.

## Başarısız oturum açmalar

Windows başarısız denemeyi Security günlüğüne `4625` numarasıyla yazar. Başarılı oturum `4624` olur.

**PowerShell**

```powershell
# Yönetici gerekir (yalnızca okur)
Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4625; StartTime = (Get-Date).AddDays(-1) } -MaxEvents 10 |
    Format-List TimeCreated, Message
```

**Bash**

```bash
# Yönetici gerekir (yalnızca okur)
sudo journalctl -u ssh --since "24 hours ago" -g "Failed password|Invalid user" --no-pager
sudo lastb -n 10
```

SSH servisinin adı Fedora'da `sshd` olur. `lastb` başarısız oturumları, `last` başarılı oturumları gösterir. Bazı yeni dağıtımlarda bu iki araç kurulu gelmez.

Birkaç hata senin yanlış yazdığın parola olabilir. Kısa sürede çok sayıda deneme, tanımadığın adres ya da olmayan kullanıcı adları incelenmeye değer. İnternete açık SSH sunucularında bu denemeler sık görülür. Asıl soru, ardından başarılı bir oturum gelip gelmediğidir.

## Dışa aktarma

Kayıtlar zamanla silinir. İnceleyeceğin aralığı erkenden dosyaya al.

**CMD**

```bat
wevtutil epl System "%TEMP%\ders15.evtx" /q:"*[System[TimeCreated[timediff(@SystemTime) <= 3600000]]]" /ow:true
dir "%TEMP%\ders15.evtx"
del "%TEMP%\ders15.evtx"
```

**PowerShell**

```powershell
$dosya = Join-Path $env:TEMP 'ders15.csv'
Get-WinEvent -LogName System -MaxEvents 20 |
    Select-Object TimeCreated, Id, ProviderName, Message |
    Export-Csv $dosya -NoTypeInformation -Encoding UTF8
Import-Csv $dosya | Select-Object -First 3 TimeCreated, Id, ProviderName
Remove-Item $dosya
```

**Bash**

```bash
dosya="$(mktemp)"
journalctl --since "1 hour ago" -o short-iso --no-pager > "$dosya"
wc -l "$dosya"
rm "$dosya"
```

Kayıtlarda kullanıcı adı, bilgisayar adı ve IP adresi bulunur. Dosyayı paylaşmadan önce bunları temizle.

## Hız kazandıran kullanım

- `journalctl -b -1 -p warning` önceki açılışın uyarı ve hatalarını gösterir.
- `Get-WinEvent -FilterHashtable @{LogName='System';Id=41,1074,6008} -MaxEvents 5` beklenmeyen kapanmaları ve yeniden başlatmaları bulur.

## Sık karşılaşılan sorunlar

- **"No events were found" yazıyor:** Süzgece uyan kayıt yok ya da Security için yetkin eksik. Terminali yönetici olarak açıp yeniden dene.
- **`journalctl` az kayıt gösteriyor:** `sudo` ile karşılaştır. Fark varsa grup üyeliğin eksiktir.
- **Eski kayıtlar yok:** Günlük dolunca eskiler silinir. `journalctl --list-boots` hangi açılışların durduğunu gösterir.

## Kendini dene

1. Bilgisayarının son açılış zamanını günlükten bul.
2. En çok hata yazan kaynağın ilk ve son hatası arasında ne kadar süre var?

## Betik görevin

- **Görev:** Başarısız oturum açma denemelerini raporla.
- **Dosya:** `scripts/security/failed-logons.ps1` ve `.sh`
- **Gereksinimler:** Kaç saat geriye bakılacağını parametreyle alsın. Zaman, hesap ve kaynak adresi yazsın, hesaba göre toplam versin. Yalnız okusun. Yetki yoksa 1 koduyla çıksın.
- **Bitti sayılması için:**
  - Bilerek yanlış girdiğin bir parola raporda görünüyor.
  - Yetkisiz çalışınca "deneme yok" demiyor, yetki istiyor.
  - Gerçekten kayıt yoksa bunu söyleyip 0 koduyla çıkıyor.

<details>
<summary>İpuçları</summary>

1. Önce yetkiyi denetle, sonra günlüğü sorgula. "Kayıt yok" ile "okuyamadım" durumunu ayır.
2. PowerShell: `Get-WinEvent -FilterHashtable`, `ToXml()`, `Group-Object`. Mesaj metni dile göre değişir, `EventData` içindeki alan adları değişmez.
3. Bash: `journalctl -u`, `-g`, `awk`, `sort`, `uniq -c`.

</details>

---

- **Önceki:** [Güvenlik duvarı](14-guvenlik-duvari.md)
- **Sonraki:** [Dosya doğrulama ve betik güvenliği](16-dosya-dogrulama.md)
- **Hızlı rehber:** [Metin ve arama](../../reference/text.md)
- **Tüm konular:** [Harita](../../MAP.md)
