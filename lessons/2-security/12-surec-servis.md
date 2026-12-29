---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, security]
---

# 12. Süreçler ve servisler

Bu dersin sonunda arka planda ne çalıştığını görecek, bir süreci önce nazikçe durduracak ve açılışta başlayanları listeleyeceksin.

## Neden önemli?

Bilgisayar yavaşladığında ya da bir dosya "kullanımda" dediğinde arkada bir süreç vardır. Doğru süreci bulup doğru yoldan durdurursan veri kaybetmezsin.

## Süreç ve servis

- **Süreç:** Çalışan program. Aynı program birden çok süreç açabilir.
- **PID:** Sürecin numarası. Süreç kapanınca numara başka bir sürece verilebilir, bu yüzden durdurmadan hemen önce yeniden bak.
- **Servis:** Sistemin yönettiği arka plan programı. Oturum açmanı beklemez, çökerse yeniden başlatılabilir. Linux'ta bu işi çoğunlukla `systemd` yapar.

Bir servisin sürecini öldürmek servisi durdurmaz. Sistem onu yeniden başlatabilir. Servisi kendi komutuyla durdur.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Süreçleri listele | `tasklist` | `Get-Process` | `ps aux` |
| Ada göre bul | `tasklist /fi "imagename eq charmap.exe"` | `Get-Process charmap` | `pgrep -a sleep` |
| PID'ye göre bak | `tasklist /fi "pid eq 1234"` | `Get-Process -Id 1234` | `ps -fp 1234` |
| Nazikçe durdur | `taskkill /pid 1234` | `(Get-Process -Id 1234).CloseMainWindow()` | `kill 1234` |
| Zorla durdur | `taskkill /pid 1234 /f` | `Stop-Process -Id 1234 -Confirm` | `kill -9 1234` |
| Servisin durumu | `sc query Spooler` | `Get-Service Spooler` | `systemctl status cron` |
| Başlangıç ayarı | `sc qc Spooler` | `(Get-Service Spooler).StartType` | `systemctl is-enabled cron` |

`1234` yerine kendi listendeki PID değerini yaz. PowerShell 5.1'de `sc` başka bir komutun takma adıdır ve dosya yazar. Orada `sc.exe` yaz.

## Kaynak kullanımı

En çok bellek kullananları listele:

**PowerShell**

```powershell
Get-Process | Sort-Object WorkingSet64 -Descending |
    Select-Object -First 5 Id, ProcessName, @{ n = 'MB'; e = { [int]($_.WorkingSet64 / 1MB) } }
```

**Bash**

```bash
ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -6
```

`@{ n = 'MB'; e = { ... } }` tabloya kendi sütununu ekler: `n` sütunun adı, `e` her satır için hesaplanan değerdir. `$_` o satırdaki süreçtir. `Get-Process` çıktısındaki `CPU` sütunu yüzde değildir. Sürecin açıldığından beri kullandığı işlemci saniyesidir.

## Nazik ve zorla durdurma

1. **Programı kendi menüsünden kapat.** Kaydetmek isteyip istemediğini sorar.
2. **Nazikçe durdur.** Program kapanma isteği alır, dosyalarını kapatabilir. Linux'ta bu istek SIGTERM sinyalidir.
3. **Birkaç saniye bekle, hâlâ duruyorsa zorla durdur.** Program son işini yapamaz, kaydedilmemiş veri kaybolur. Linux'ta bu SIGKILL sinyalidir.

`Stop-Process` nazik değildir, süreci doğrudan sonlandırır. Tanımadığın ya da `csrss`, `lsass`, `systemd` gibi sisteme ait süreçleri durdurma.

## Öncelik: durdurmadan geri plana çek

Uzun bir iş bilgisayarı ağırlaştırıyorsa durdurman gerekmez. İşlemci yetmediğinde sistem, önceliği yüksek sürece önce sıra verir. Öncelik düşürmek işi ancak başkası işlemci isterken yavaşlatır.

Windows'ta adı `PriorityClass` olur: `Idle`, `BelowNormal`, `Normal`, `AboveNormal`, `High`. Linux'ta **nice** değeri vardır, -20 ile 19 arasındadır ve büyük sayı daha **düşük** öncelik demektir.

**PowerShell**

```powershell
$p = Start-Process ping '-n 5 127.0.0.1' -WindowStyle Hidden -PassThru
$p.PriorityClass = 'BelowNormal'
$p.Refresh()
$p.PriorityClass
$p.WaitForExit()
```

**Bash**

```bash
nice -n 10 sleep 30 &
p=$!
sleep 1
renice 15 -p "$p"
ps -o pid,ni,comm -p "$p"
kill "$p"
```

Bash'te `NI` sütunu `15` olur. Linux'taki `renice` verdiğin sayıyı doğrudan yeni değer yapar, `-n` yazman bunu değiştirmez. Var olan değere eklemek için `--relative` kullan. CMD'de `start /belownormal program.exe` düşük öncelikle başlatır. Linux'ta yetkisiz kullanıcı önceliği düşürebilir ama genelde geri yükseltemez. Önceliği yükseltmek yavaş programı hızlandırmaz, `RealTime` ise bütün sistemi dondurabilir. Yavaşlığın asıl nedenini 37. derste ölçeceksin.

## Terminal kapanınca süren iş

Bash'te `&` ile başlattığın iş terminale bağlı kalır. Pencere kapanınca SIGHUP sinyali alıp kapanabilir. `nohup` programa bu sinyali yok saydırır, `disown` ise başlamış bir işi kabuğun listesinden çıkarır, kabuk kapanırken ona sinyal göndermez.

```bash
kayit="$(mktemp)"
nohup sleep 30 > "$kayit" 2>&1 &
p=$!
disown "$p"
ps -o pid,stat,cmd -p "$p"
kill "$p"
rm -- "$kayit"
```

Çıktıyı dosyaya yönlendir, yoksa sonucu göremezsin. PID değerini not al, durdurmak için gerekir. PowerShell'de `Start-Process program -WindowStyle Hidden -PassThru` ayrı bir süreç başlatır ve pencere kapanınca sürer. `Start-Job` ise PowerShell ile birlikte biter. Hiçbiri oturumu kapatınca ya da yeniden başlatınca korunmaz, bunun için 22. dersteki zamanlanmış görev gerekir. Sonradan geri dönüp ekranını görmek istediğin iş için `tmux` kullan, 23. derste göreceksin.

## Uygulama

Kendi başlattığın bir programı bul ve nazikçe durdur. Windows'ta Karakter Eşlem penceresi kısa süre açılır. Önceden açık bir Karakter Eşlem penceren varsa kapat.

**CMD**

```bat
start charmap
ping -n 3 127.0.0.1 >nul
tasklist /fi "imagename eq charmap.exe"
taskkill /im charmap.exe
ping -n 3 127.0.0.1 >nul
tasklist /fi "imagename eq charmap.exe"
```

`ping` satırları yalnızca iki saniye bekletir. Son liste boş olmalı.

**PowerShell**

```powershell
$p = Start-Process charmap -PassThru
Start-Sleep -Seconds 2
Get-Process -Id $p.Id | Select-Object Id, ProcessName, StartTime
$p.CloseMainWindow()
$p.WaitForExit(5000)
```

`CloseMainWindow` isteği gönderebildiyse, `WaitForExit` süreç beş saniye içinde kapandıysa `True` yazar.

**Bash**

```bash
sleep 300 &
p=$!
ps -o pid,ppid,etime,cmd -p "$p"
kill "$p"
kod=0
wait "$p" || kod=$?
echo "Çıkış kodu: $kod"
```

Sondaki `&` komutu arka planda başlatır, terminal beklemez. `$!` son arka plan işinin PID değeridir. `wait` onun bitmesini bekler ve çıkış kodunu verir. Kod `143` olur: 128 artı SIGTERM sinyalinin numarası 15. Aynı denemeyi `kill -9` ile yaparsan `137` görürsün.

### Servisi yeniden başlatma

Yazdırma takıldığında işe yarar. Önce `Get-Service Spooler -DependentServices` ile etkilenecek servislere bak. Bekleyen yazdırma işin varsa önce bitmesini bekle.

**PowerShell**

```powershell
# Yönetici gerekir, sistemi değiştirir
Restart-Service Spooler -Confirm
Get-Service Spooler
```

**Bash**

```bash
# Yönetici gerekir, sistemi değiştirir
sudo systemctl restart cron
systemctl is-active cron
```

Geri alma: Servis kapalı kaldıysa `Start-Service Spooler` ya da `sudo systemctl start cron` ile yeniden aç. Fedora ve RHEL tabanlı dağıtımlarda servis adı `crond` olur.

## Açılışta çalışanlar

Bir program açılışta farklı yerlerden başlayabilir. Tek listeye bakmak yetmez.

| Yer | Windows | Linux |
| :--- | :--- | :--- |
| Servis | `Get-Service` içinde `StartType` | `systemctl list-unit-files --state=enabled` |
| Oturum açılışı | `Get-CimInstance Win32_StartupCommand` | `~/.config/autostart`, `/etc/xdg/autostart` |
| Zamanlanmış görev | `Get-ScheduledTask` tetikleyicileri | `crontab -l` içinde `@reboot`, `systemctl list-timers` |

**PowerShell**

```powershell
Get-CimInstance Win32_StartupCommand | Select-Object Name, Location, Command
Get-Service | Where-Object StartType -eq 'Automatic' | Select-Object -First 5 Name, Status
```

**Bash**

```bash
systemctl list-unit-files --type=service --state=enabled --no-pager | head -10
```

Tanımadığın bir kayıt görürsen önce dosyanın yerine ve imzasına bak. İmzayı 16. derste göreceksin.

## Hız kazandıran kullanım

- `tasklist /svc /fi "pid eq 1234"` bir `svchost.exe` sürecinin içindeki servisleri gösterir.
- `systemctl --failed` başlayamayan servisleri listeler.

## Sık karşılaşılan sorunlar

- **`CloseMainWindow` `False` döndü:** Sürecin penceresi yok. Programın kendi kapatma komutunu ara, yoksa zorla durdur.
- **Erişim engellendi:** Süreç başka bir kullanıcıya ya da sisteme ait. Ne olduğunu öğrenmeden yetkini yükseltme.
- **Süreç kapandı, yeniden açıldı:** Bir servis ya da zamanlanmış görev başlatıyor. Kaynağını durdur.
- **`systemctl` "not been booted with systemd" diyor:** Kapsayıcıda ya da systemd kapalı bir WSL'desin.

## Kendini dene

1. Kullandığın terminalin PID değerini ve onu başlatan süreci bul. Kabuğun kendi numarası PowerShell'de `$PID`, Bash'te `$$` içindedir. Başlatanı `Get-CimInstance Win32_Process -Filter "ProcessId=$PID"` çıktısının `ParentProcessId` alanı, Bash'te `ps -o ppid= -p $$` verir.
2. Otomatik başlaması gereken ama şu an çalışmayan servisleri listele. Hepsi sorun mu?

## Betik görevin

- **Görev:** Açılışta çalışan programları tek raporda topla.
- **Dosya:** `scripts/security/startup-report.ps1` ve `.sh`
- **Gereksinimler:** Yalnız okusun. Her kayıt için ad, kaynak (servis, oturum, görev) ve komut yolunu yazsın. Okuyamadığı kaynağı atladığını açıkça bildirsin.
- **Bitti sayılması için:**
  - En az iki farklı kaynaktan kayıt gösteriyor.
  - Aynı betik iki kez çalışınca aynı sırada sonuç veriyor.
  - Bir kaynak okunamadığında rapor yarıda kalmıyor.

<details>
<summary>İpuçları</summary>

1. Her kaynağı ayrı bir fonksiyonla oku, hepsi aynı sütunları döndürsün, sonra birleştir.
2. PowerShell: `Get-CimInstance Win32_Service` komut yolunu da verir. Görevlerde `Triggers` ve `Actions` alanlarına bak.
3. Bash: `systemctl list-unit-files`, `systemctl show -p ExecStart`, `find`, `grep '^Exec='`.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [startup-report](../../scripts/security/startup-report.md).

---

- **Önceki:** [Kullanıcılar ve izinler](11-kullanici-izin.md)
- **Sonraki:** [Açık portları bulma ve kapatma](13-acik-portlar.md)
- **Hızlı rehber:** [Süreç ve servis](../../reference/processes.md)
- **Tüm konular:** [Harita](../../MAP.md)
