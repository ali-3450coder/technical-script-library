---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 20. Ağ teşhisi

Bu dersin sonunda "internet yok" sorununun hangi katmanda olduğunu beş adımda bulacak, "internet yavaş" sorununu sayılarla ayıracaksın.

## Neden önemli?

Sayfa açılmayınca çoğu kişi modemi yeniden başlatır. Oysa neden yanlış DNS, kopuk Wi-Fi veya yalnızca o sitenin çökmesi olabilir. Yakından uzağa sınarsan sorunun nerede başladığını görür, boşuna ayar değiştirmezsin.

## Terimler

- **IP adresi:** Cihazının ağdaki numarası.
- **Ağ geçidi:** Yerel ağdan dışarı çıkan kapı. Evde bu genelde modemdir.
- **DNS:** `example.com` gibi adı IP adresine çeviren hizmet.
- **HTTP:** Tarayıcı ile sitenin konuştuğu dil. Yanıt üç haneli kodla başlar, `200` başarı demektir.

## Beş katman, yakından uzağa

| Adım | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| 1. Kendi IP'm | `ipconfig` | `Get-NetIPConfiguration` | `ip -br addr` |
| 2. Ağ geçidi | `ping 192.0.2.1` | `Test-Connection 192.0.2.1` | `ping -c 4 192.0.2.1` |
| 3. Dış IP | `ping 1.1.1.1` | `Test-NetConnection 1.1.1.1 -Port 443` | `nc -zv -w 5 1.1.1.1 443` |
| 4. DNS | `nslookup example.com` | `Resolve-DnsName example.com` | `getent hosts example.com` |
| 5. HTTP | `curl -I https://example.com` | `Invoke-WebRequest https://example.com -UseBasicParsing` | `curl -I https://example.com` |

`192.0.2.1` yerine kendi ağ geçidini yaz. Üçüncü adımda DNS kullanılmaz, çünkü adres zaten sayıdır. Bu yüzden 3 çalışıp 4 bozuksa sorun DNS'tedir.

### Hangi adım bozulursa ne anlama gelir?

İlk bozulan adım aradığın yerdir. Ondan sonrakiler de büyük olasılıkla bozuk görünür.

| İlk bozulan adım | Anlamı | İlk bakılacak yer |
| :--- | :--- | :--- |
| 1. IP yok veya `169.254` ile başlıyor | Cihaz ağdan adres alamadı | Wi-Fi, kablo, uçak modu, modem |
| 2. Ağ geçidi yanıtsız | Yerel ağda kopukluk olabilir | Sinyal, modem, VPN. Adım 3 çalışıyorsa sorun yok |
| 3. Dış IP'ye ulaşılmıyor | Modemden sonrası kopuk veya trafik engelli | Modemin internet ışığı, sağlayıcı, güvenlik duvarı |
| 4. Ad çözülmüyor | DNS sunucusu yanıtsız veya yanlış | DNS ayarı, VPN, yazım hatası |
| 5. HTTP hatası | Ağ çalışıyor, web katmanı bozuk | Vekil sunucu, sistem saati, sitenin kendisi |

> [!NOTE]
> Yanıtsız `ping` tek başına arıza kanıtı değildir. Birçok cihaz ping'i bilerek yanıtsız bırakır. WSL'de ağ geçidi de çoğu zaman böyledir. Bu yüzden 3. adımda gerçek bir port denenir.

## Uygulama

Bloklar yalnızca bakar, ayar değiştirmez.

**CMD**

```bat
rem Buraya ipconfig çıktısındaki ağ geçidini yaz
set GECIT=192.0.2.1
ipconfig | findstr /i "IPv4 gateway geçidi"
ping -n 2 %GECIT% | find "TTL="
ping -n 2 1.1.1.1 | find "TTL="
nslookup example.com
curl -sS -m 10 -o NUL -w "HTTP %{http_code}" https://example.com
```

`find "TTL="` boş kalırsa yanıt gelmemiştir. CMD'de `ping`, "hedefe ulaşılamıyor" yanıtında bile başarı kodu verebilir, bu metin daha güvenilirdir. Son satırı doğrudan pencere yerine `.bat` dosyasına yazarsan `%` yerine `%%` kullan (`%%{http_code}`).

**PowerShell**

```powershell
$ag = Get-NetIPConfiguration | Where-Object IPv4DefaultGateway | Select-Object -First 1
"1. IP    : $($ag.IPv4Address.IPAddress)"
"2. Geçit : $(Test-Connection $ag.IPv4DefaultGateway.NextHop -Count 2 -Quiet)"
"3. Dış IP: $((Test-NetConnection 1.1.1.1 -Port 443).TcpTestSucceeded)"
"4. DNS   : $((Resolve-DnsName example.com -Type A).IPAddress -join ', ')"
"5. HTTP  : $((Invoke-WebRequest https://example.com -UseBasicParsing -TimeoutSec 10).StatusCode)"
```

**Bash**

```bash
ip -br addr
gecit="$(ip route show default | awk '{print $3; exit}')"
ping -c 2 -W 2 "$gecit" || echo "geçit ping'e yanıt vermedi, devam et"
nc -zv -w 5 1.1.1.1 443
getent hosts example.com
curl -sS -m 10 -o /dev/null -w 'HTTP %{http_code}\n' https://example.com
```

Sağlıklı bağlantıda PowerShell çıktısı buna benzer:

```text
1. IP    : 192.0.2.10
2. Geçit : True
3. Dış IP: True
4. DNS   : 104.20.23.154, 172.66.147.243
5. HTTP  : 200
```

### Arızayı güvenle taklit et

Ayarlarını bozmadan hata metinlerini tanı:

```bash
curl -sS -m 5 http://yok.invalid || echo "DNS hatası, kod $?"
curl -sS -m 5 http://192.0.2.10 || echo "Yanıt yok, kod $?"
curl -sS -m 5 http://127.0.0.1:9 || echo "Port kapalı, kod $?"
```

`.invalid` hiç var olmayan addır, `192.0.2.x` örnekler için ayrılmıştır. Kod 6 ad çözülemedi, 28 süre doldu, 7 bağlanılamadı demektir. "Reddedildi" makineye ulaştığını ama o kapıda program olmadığını, "süre doldu" ise hiç yanıt gelmediğini gösterir.

## Yol ve HTTP kodları

3. adım bozuksa yolun nerede koptuğuna bak: CMD'de `tracert -d 1.1.1.1`, PowerShell'de `Test-NetConnection 1.1.1.1 -TraceRoute`, Bash'te `tracepath -n 1.1.1.1`. Aradaki yıldızlar normal olabilir, bazı yönlendiriciler yanıt vermez. Asıl önemli olan son hedefe varılıp varılmadığıdır.

- **2xx:** Başarılı. **3xx:** Başka adrese yönlendirme.
- **4xx:** İstek sorunlu. `404` sayfa yok, `403` izin yok.
- **5xx:** Sunucu tarafında arıza. Bağlantın sağlam.

Otel ve kafe ağlarında beklenmedik `302`, giriş sayfasına yönlendirme olabilir.

## İnternet yavaş

"Yavaş" tek bir şey değildir. Üç ayrı ölçüsü vardır:

- **Gecikme:** Bir paketin gidip dönme süresi. Yüksekse sayfa geç başlar, görüşmede ses geriden gelir.
- **Paket kaybı:** Yolda kaybolan paketlerin oranı. Birkaç yüzde bile görüşmeyi ve oyunu bozar.
- **Bant genişliği:** Saniyede taşınan veri. Düşükse büyük dosya uzun sürer, küçük sayfa etkilenmez.

### 1. Önce kendi ağını, sonra dışarıyı ölç

Ağ geçidine ve dış adrese 20 paket gönder. Ağ geçidinde de kayıp varsa sorun evin içinde, büyük olasılıkla Wi-Fi'dadır. Yalnız dışarıda varsa modemden sonrasına bak.

| İş | CMD ve PowerShell | Bash |
| :--- | :--- | :--- |
| Kayıp ve gecikme | `ping -n 20 1.1.1.1` | `ping -c 20 1.1.1.1` |
| Yol | `tracert -d 1.1.1.1` | `tracepath -n 1.1.1.1` |
| Yol boyunca kayıp | `pathping -n 1.1.1.1` | `mtr -n -r -c 20 1.1.1.1` |

`pathping` varsayılan ayarla birkaç dakika sürebilir, `-q 10` ile kısalt. `mtr` ayrı bir pakettir. İkisinde de ara durakta görülen kayıp tek başına arıza değildir: o yönlendirici kendine gelen ping'i önemsemiyor olabilir. Kayıp **bir duraktan başlayıp son hedefe kadar sürüyorsa** anlamlıdır.

### 2. Hangi aşama bekletiyor?

`curl -w` isteğin baştan geçen süresini saniyeyle yazar. PowerShell satırı CMD penceresinde de aynen çalışır.

**PowerShell**

```powershell
curl.exe -sS -m 15 -o NUL -w "dns %{time_namelookup} baglanti %{time_connect} ilk_bayt %{time_starttransfer} toplam %{time_total}" https://example.com
```

**Bash**

```bash
curl -sS -m 15 -o /dev/null -w 'dns %{time_namelookup} baglanti %{time_connect} ilk_bayt %{time_starttransfer} toplam %{time_total}\n' https://example.com
```

```text
dns 0.065179 baglanti 0.120194 ilk_bayt 0.243572 toplam 0.243623
```

Değerler birikimlidir, aşamanın süresi iki değerin **farkıdır**. Büyük fark nerede ise oraya bak:

- **`dns` büyük:** DNS sunucusu yavaş. Aşağıdaki DNS karşılaştırmasını yap.
- **`baglanti` ile `dns` arası büyük:** Ağ gecikmesi.
- **`ilk_bayt` ile `baglanti` arası büyük:** Güvenli bağlantı kurulumu ya da sunucu yavaş. Başka siteler hızlıysa sorun sende değil.
- **`toplam` ile `ilk_bayt` arası büyük:** İndirme yavaş, bant genişliği düşük.

Üç kez ölç. İlk istekte DNS henüz önbellekte olmayabilir.

### 3. Wi-Fi bağlantı hızı

```powershell
Get-NetAdapter -Physical | Where-Object Status -eq 'Up' | Select-Object Name, LinkSpeed
```

`LinkSpeed` cihazınla modem arasındaki hızdır, internet hızın değildir. Gerçek aktarım bunun altında kalır. Modeme yaklaşınca belirgin artıyorsa sorun sinyaldedir. Linux'ta `iw dev` ile arayüzün adını bul, sonra `iw dev wlan0 link` yaz. Windows'taki `netsh wlan show interfaces` konum izni isteyebilir, bu ölçüm için gerekmez.

### 4. Hız testi

`ping` bant genişliğini ölçmez. Küçük bir sayfayı `curl` ile indirmek ya da tek bir uzak sunucudan dosya çekmek de hattını değil o sunucuyu ölçebilir. Kaynağını bilmediğin "hız testi" programını kurma, betiğini kabuğa aktarma. Tarayıcıda sağlayıcının ya da bilinen bir ölçüm sitesinin testini kullan. Önce VPN'i, indirmeleri ve yedeklemeyi durdur, mümkünse kabloyla, farklı saatlerde üç kez ölç. Test yüzlerce MB harcayabilir, kotalı hatta dikkat et.

## Hız kazandıran kullanım

- DNS sunucunu başka bir sunucuyla karşılaştır: `nslookup example.com` ve `nslookup example.com 1.1.1.1`. İkincisi çalışıyorsa sorun kendi DNS sunucundadır.
- Beş paketin özetini al, Bash: `ping -c 5 -q 1.1.1.1`. Yalnız kayıp ve süre satırları yazılır.
- DNS önbelleğini temizle: Windows'ta `ipconfig /flushdns`, Ubuntu'da `sudo resolvectl flush-caches`

## Sık karşılaşılan sorunlar

- **`dig` veya `nslookup` yok:** Ubuntu'da `sudo apt install bind9-dnsutils`. Kurmadan `getent hosts` yeter.
- **`tracepath` yok:** `sudo apt install iputils-tracepath`
- **Sertifika hatası:** Önce sistem saatini denetle. Denetimi `curl -k` ile kapatmak çözüm değildir.
- **Terminal çalışıyor, tarayıcı çalışmıyor:** Tarayıcı vekil sunucu veya ayrı DNS kullanıyor olabilir.

## Kendini dene

1. Wi-Fi'ı kapatıp beş adımı çalıştır. İlk hangi adım bozuldu? Sonra Wi-Fi'ı aç.
2. Var olan bir sitede olmayan bir sayfa iste. Hangi kodu aldın, bu bir ağ sorunu mu?

## Betik görevin

- **Görev:** Beş adımı sırayla sınayıp ilk bozulan katmanı söyle.
- **Dosya:** `scripts/network/net-diagnose.ps1` ve `.sh`
- **Gereksinimler:** Hedef adı parametreyle değişir. Her adımın sonucu ve süresi yazılır. Her sınamanın zaman sınırı vardır. Ağ geçidi ping'e yanıt vermezse uyarı sayılır, betik devam eder. Hiçbir ayarı değiştirmez.
- **Bitti sayılması için:**
  1. Sağlıklı bağlantıda beş satır ve çıkış kodu 0 verir.
  2. `yok.invalid` hedefinde sorunu DNS olarak bildirir.
  3. Wi-Fi kapalıyken takılmadan biter ve 1. katmanı gösterir.
  4. Son satır tek cümlelik sonuç ve öneridir.

<details>
<summary>İpuçları</summary>

- PowerShell: `Get-NetIPConfiguration`, `Test-Connection -Quiet`, `Test-NetConnection`, `Resolve-DnsName`, `Invoke-WebRequest`, `try` / `catch`.
- Bash: `ip route`, `ping -W`, `nc -w`, `getent`, `curl -m`, `timeout`.
- Her katman için "başarılı" veya "başarısız" döndüren küçük bir fonksiyon yaz.
- Süre: PowerShell'de `Measure-Command { ... }` geçen süreyi verir. Bash'te adımdan önce ve sonra `date +%s%3N` değerini al, farkı milisaniyedir.
- Sıra: Önce fonksiyonları tek tek dene, sonra sırayla çağır, en son ilk başarısızı bulan özeti ekle.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [net-diagnose](../../scripts/network/net-diagnose.md).

---

- **Önceki:** [Program kurma ve güncelleme](19-paket-yonetimi.md)
- **Sonraki:** [Yedekleme ve geri yükleme](21-yedekleme.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
