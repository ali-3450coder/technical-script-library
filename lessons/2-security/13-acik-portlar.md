---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, security]
---

# 13. Açık portları bulma ve kapatma

Bu dersin sonunda bilgisayarında hangi portların dinlendiğini görecek, portu hangi programın açtığını bulacak ve gerekirse güvenle kapatacaksın. Kurulu bağlantıların da kime ait olduğunu denetleyeceksin.

## Neden önemli?

Geçen ay denemek için kurduğun bir veritabanı hâlâ çalışıyor ve aynı ağdaki herkesin bağlantısını kabul ediyor olabilir. Başka bir gün kendi sunucun "adres kullanımda" deyip açılmaz. İki sorunun yanıtı aynı listededir.

## Port, adres, dinleme

**IP adresi** ağdaki makineyi, **port** o makinede trafiğin hangi programa gideceğini belirtir. Adresi bir apartmana, portu daire numarasına benzetebilirsin. Kullanılabilir portlar 1 ile 65535 arasındadır.

Bir program "bu porta gelen bağlantıları ben karşılarım" dediğinde portu **dinler**. Açık port tek başına kötü değildir. Üç soru sor: Kim açtı? Kim erişebilir? Buna ihtiyacım var mı?

Program dinlerken bir yerel adres de seçer. İkinci sorunun yanıtı buradadır:

| Adres | Anlamı |
| :--- | :--- |
| `127.0.0.1`, `::1` | Yalnız bu bilgisayar erişebilir. 127 ile başlayan bütün adresler böyledir. |
| `0.0.0.0` | Makinenin bütün IPv4 adresleri. Ağdaki başka cihazlar da deneyebilir. |
| `::` | Bütün IPv6 adresleri. Programın ayarına göre IPv4 bağlantısını da kabul edebilir. |
| `*` (`ss` çıktısında) | Hem IPv4 hem IPv6, bütün adresler |
| `192.0.2.10` gibi tek adres | Yalnız makinenin o adresine gelenler |

`0.0.0.0` görmek "internete açık" demek değildir, son sözü güvenlik duvarı ve modem söyler. Yine de yalnız senin kullandığın bir sunucuyu `127.0.0.1` üzerinde çalıştır.

## Listeyi okuma

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Dinleyen TCP portları | `netstat -ano \| findstr LISTENING` | `Get-NetTCPConnection -State Listen` | `ss -tlnp` |
| Tek port | `netstat -ano \| findstr /c:":8080 "` | `Get-NetTCPConnection -State Listen -LocalPort 8080` | `ss -tlnp 'sport = :8080'` |
| PID kimin? | `tasklist /fi "PID eq 1234"` | `Get-Process -Id 1234` | `ps -fp 1234` |
| İçindeki servisler | `tasklist /svc /fi "PID eq 1234"` | `Get-CimInstance Win32_Service -Filter 'ProcessId=1234'` | `systemctl status 1234` |
| UDP portları | `netstat -ano -p udp` | `Get-NetUDPEndpoint` | `ss -ulnp` |

`1234` yerine kendi listendeki PID değerini yaz. UDP satırlarında LISTENING yazmaz. `findstr` boşluktan sonra yeni bir arama sözcüğü başlatır, `/c:` metni tek parça tutar. Sondaki boşluk da `80801` gibi portları eler.

`netstat` seçenekleri: `-a` dinleyenleri de katar, `-n` adres ve portları sayı olarak yazar, `-o` PID ekler. Tipik bir satır:

```text
  TCP    127.0.0.1:8080         0.0.0.0:0              LISTENING       14156
```

| Parça | Anlamı |
| :--- | :--- |
| `127.0.0.1:8080` | Yerel adres ve port. Erişimi buradan okursun. |
| `0.0.0.0:0` | Karşı taraf. Henüz kimse bağlanmadığı için boştur, "herkese açık" demek değildir. |
| `LISTENING` | Bağlantı bekliyor. `ESTABLISHED` ise kurulmuş bir bağlantıdır. |
| `14156` | Portu tutan sürecin PID değeri |

### Sahibinden emin olma

Süreç adı ipucudur, kanıt değildir. Zararlı bir program da kendine `svchost` diyebilir. Dosyanın yoluna da bak: PowerShell'de `(Get-Process -Id 1234).Path`, Linux'ta `readlink /proc/1234/exe`.

`svchost.exe` Windows servislerini barındırır, içindekini tablodaki servis satırı gösterir. PID `4` sistemin kendisidir (`System`), dosya paylaşımının 445 portunu o tutar. Başkasına ait süreçlerde yol boş gelebilir, o zaman yönetici penceresi ya da `sudo` gerekir.

## Güvenli kapatma sırası

Üstteki yol işe yararsa aşağı inme:

1. **Programı kendi menüsünden ya da `Ctrl + C` ile kapat.** Dosyalarını düzgün kapatır.
2. **Servisi durdur.** Port bir servise aitse süreci kapatmak yetmeyebilir, sistem onu yeniden başlatır. Yolu [12. derste](12-surec-servis.md).
3. **Süreci durdur.** Kaydedilmemiş veri kaybolabilir. Hemen öncesinde PID değerine yeniden bak.

Program çalışmalı ama dışarıdan erişilmemeliyse kapatma. Ayarından dinlediği adresi `127.0.0.1` yap ya da [güvenlik duvarıyla](14-guvenlik-duvari.md) engelle.

## Uygulama

Kendi deneme sunucunu aç, bul ve kapat. Python kurulu, 8080 portu boş olmalı. Sunucu, bulunduğun klasördeki dosyaları yalnız bu bilgisayara gösterir.

**PowerShell**: İki PID aynı olmalı. Son satırdaki `0`, portu artık kimsenin dinlemediğini gösterir.

```powershell
$p = Start-Process python -ArgumentList '-m http.server 8080 --bind 127.0.0.1' -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
Get-NetTCPConnection -State Listen -LocalPort 8080 |
    Select-Object LocalAddress, LocalPort, OwningProcess
"Başlattığım süreç: $($p.Id)"
Stop-Process -Id $p.Id
$p.WaitForExit()
@(Get-NetTCPConnection -State Listen | Where-Object LocalPort -eq 8080).Count
```

```text
LocalAddress LocalPort OwningProcess
------------ --------- -------------
127.0.0.1         8080         14156
Başlattığım süreç: 14156
0
```

**Bash**: Sunucu kapanınca ikinci `ss` yalnız başlık satırını yazar.

```bash
python3 -m http.server 8080 --bind 127.0.0.1 >/dev/null 2>&1 &
p=$!
sleep 1
ss -tlnp 'sport = :8080'
kill "$p"
wait "$p" || true
ss -tln 'sport = :8080'
```

```text
State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
LISTEN 0      5          127.0.0.1:8080      0.0.0.0:*     users:(("python3",pid=1224,fd=3))
```

**CMD**: Her Windows'ta dinlenen 135 portunun sahibini bul. Bu portu kapatma, Windows kendisi kullanır.

```bat
netstat -ano | findstr LISTENING | findstr /c:":135 "
tasklist /svc /fi "services eq RpcSs"
```

```text
  TCP    0.0.0.0:135            0.0.0.0:0              LISTENING       2040
  TCP    [::]:135               [::]:0                 LISTENING       2040
svchost.exe                   2040 RpcEptMapper, RpcSs
```

PID aynı: portu bu servislerin süreci açmıştır.

### Depodaki betikle

`open-ports` portu, adresi ve programı tek tabloda gösterir. Komutları deponun kök klasöründe çalıştır. Ayrıntılar: [betik kartı](../../scripts/network/open-ports.md)

| İş | PowerShell | Bash |
| :--- | :--- | :--- |
| Listele | `.\scripts\network\open-ports.ps1` | `./scripts/network/open-ports.sh` |
| Tek port | `.\scripts\network\open-ports.ps1 -Port 8080` | `./scripts/network/open-ports.sh --port 8080` |
| Prova | `.\scripts\network\open-ports.ps1 -Port 8080 -Close -DryRun` | `./scripts/network/open-ports.sh --port 8080 --close --dry-run` |
| Kapat | `.\scripts\network\open-ports.ps1 -Port 8080 -Close` | `./scripts/network/open-ports.sh --port 8080 --close` |

Birinci terminalde `python -m http.server 8080 --bind 127.0.0.1` çalıştır (Linux'ta `python3`), ikincisinde son üç satırı sırayla dene:

```text
Port Address     PID Process
---- -------     --- -------
8080 127.0.0.1 14156 python

Dry-Run: would stop python (PID 14156) on port 8080.
Stopped python (PID 14156).
```

Kapatma satırı önce onay ister. Windows'ta süreci zorla durdurur, Linux'ta SIGTERM gönderir. Betik `svchost`, `lsass` ve `systemd` gibi sistem süreçlerini kapatmayı reddeder.

## Kurulu bağlantılar: kim kiminle konuşuyor?

Dinleyen port açık bir kapıdır, kurulu bağlantı o an süren bir konuşmadır. Dışarıya veri gönderen bir program hiç port dinlemeyebilir, bu yüzden yalnız dinleyenlere bakmak yetmez.

```text
Dinleyen:  127.0.0.1:8080    <-  karşı uç yok, bekliyor
Kurulu:    192.0.2.10:52344  ->  198.51.100.20:443
```

Yönü yerel porttan okursun. Yerel port dinleyen listendeyse karşı taraf sana bağlanmıştır. Büyük ve rastgele bir numaraysa bağlantıyı çoğunlukla senin programın başlatmıştır.

Listeyi CMD'de `netstat -ano | findstr ESTABLISHED`, PowerShell'de `Get-NetTCPConnection -State Established`, Bash'te `ss -tnp` verir. Son komutta `-l` yoktur, bu yüzden dinleyenler görünmez. Bu listeler yalnız TCP içindir. UDP'de kurulu durumu yoktur, tarayıcının UDP üzerinden (QUIC) konuştuğu siteler burada çıkmaz.

**Dene.** Kendi sunucuna kendin bağlan. **Tahmin:** Tek bağlantı için kaç satır görürsün?

```bash
python3 -m http.server 8080 --bind 127.0.0.1 >/dev/null 2>&1 &
p=$!; sleep 1; exec 3<>/dev/tcp/127.0.0.1/8080
ss -tnp 'sport = :8080 or dport = :8080'
exec 3>&-; kill "$p"
```

<details><summary>Beklenen</summary>

İki `ESTAB` satırı. İki uç da bu makinede olduğu için her uç kendi satırını ve kendi sürecini gösterir. Açık akışı `ss` de devraldığı için listede onun adı da geçebilir. `/dev/tcp`, Bash'in bağlantı açan özel yoludur, `3` ona verdiğin akış numarasıdır. **Farklıysa:** Bağlantı reddedildiyse sunucu daha açılmamıştır, `sleep` süresini artır.
</details>

### Sürece ve imzaya bağla

Windows'ta her sürecin yolunu ve **dijital imzasını** (dosyanın kimden geldiğini ve değişmediğini gösteren kanıt) aynı kayıtta topla. `[pscustomobject]` kendi alanlarınla bir kayıt oluşturur:

```powershell
Get-NetTCPConnection -State Established | Group-Object OwningProcess | ForEach-Object {
    $s = Get-Process -Id $_.Name -ErrorAction SilentlyContinue
    $imza = if ($s.Path) { (Get-AuthenticodeSignature -LiteralPath $s.Path).Status } else { 'denetlenemedi' }
    [pscustomobject]@{ PID = $_.Name; Ad = $s.ProcessName; Uzak = $_.Group[0].RemoteAddress; Imza = $imza; Yol = $s.Path }
} | Format-List
```

`Uzak`, sürecin yalnız ilk bağlantısıdır. `denetlenemedi` iyi ya da kötü demek değildir: yolu okumaya yetkin yetmemiştir. `Valid` imza da dosyanın zararsız olduğunu kanıtlamaz, [16. derste](16-dosya-dogrulama.md) ayrıntısı var. Linux'ta yolu `readlink /proc/1234/exe`, dosyanın paketini `dpkg -S YOL` gösterir.

### Tanımadığın bağlantıyı değerlendirme

Süreci hemen öldürme. Öldürünce yolu, bağlantıları ve onu başlatanı göremezsin, program da geri açılabilir. Önce tanı:

1. **Yaz:** Saat, PID, uzak adres ve port, dosya yolu. Sonra kimin başlattığına bak: `Get-CimInstance Win32_Process -Filter 'ProcessId=1234'` çıktısında `ParentProcessId` ve `CommandLine`, Linux'ta `ps -o ppid,lstart,cmd -p 1234`.
2. **Dosya nerede, imzası ne?** İmzasız ve geçici klasörden çalışan bir program daha çok ilgi ister, yine de tek başına kanıt değildir.
3. **Karşısı kim?** `Resolve-DnsName 192.0.2.10` ya da `getent hosts 192.0.2.10`. Ad çoğu zaman yalnız bir bulut şirketini gösterir, bu iyi ya da kötü demek değildir.
4. **Açıklaması var mı?** Tarayıcı, güncelleme ve eşitleme programları sürekli bağlanır. O program senin kurduğun bir program mı, bu saatte çalışması olağan mı?
5. **Hâlâ açıklayamıyorsan** ağı kes ve [15. dersteki](15-gunluk-kayitlari.md) olay sırasını izle.

## Hız kazandıran kullanım

- Yalnız bütün adresleri dinleyenler: `Get-NetTCPConnection -State Listen | Where-Object LocalAddress -in '0.0.0.0', '::'`
- Port yanıt veriyor mu? `Test-NetConnection 127.0.0.1 -Port 8080 -InformationLevel Quiet`
- Betiğin `-Json` ya da `--json` çıktısını dosyaya kaydet, haftaya yenisiyle karşılaştır.

## Sık karşılaşılan sorunlar

- **`findstr LISTENING` boş dönüyor:** Windows'un dili durum adını çevirmiş olabilir. Port numarasıyla ara.
- **`ss` çıktısında süreç adı yok:** Süreç başka bir kullanıcınındır. `sudo ss -tlnp` kullan.
- **Port kapandı, yeniden açıldı:** Bir servis ya da zamanlanmış görev programı başlatıyor. Kaynağını durdur.
- **`Address already in use`:** Port dolu. Sahibini bul ya da programını başka bir portla başlat.

## Kendini dene

1. Bütün adresleri dinleyen (`0.0.0.0` veya `::`) portlarını listele. Her biri için "kim açtı, gerekli mi?" sorusunu yanıtla.
2. Tanımadığın bir kurulu bağlantı seç. Dosya yolunu bul, beş adımla kime ait olduğunu açıkla.
3. Kendi `127.0.0.1` sunucuna aynı ağdaki telefonundan bağlanmayı dene. Neden açılmadı?

---

- **Önceki:** [Süreçler ve servisler](12-surec-servis.md)
- **Sonraki:** [Güvenlik duvarı](14-guvenlik-duvari.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
