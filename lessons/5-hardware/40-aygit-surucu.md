---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, hardware]
---

# 40. Aygıtlar ve sürücüler

Bu dersin sonunda sorunlu aygıtı bulacak, "bilinmeyen aygıt"ın kim olduğunu kimliğinden öğrenecek ve sürücüyü hangi sırayla güvenle düzelteceğini bileceksin.

## Neden önemli?

Büyük bir güncellemeden sonra ses gitti ya da Wi-Fi kayboldu. Arama sonuçlarının ilk sırasında "bütün sürücülerini tek tıkla güncelle" diyen bir program çıkar. Sürücü, işletim sisteminin en yetkili yerinde çalışır. Yanlış kaynaktan kurulan sürücü makineyi açılmaz hâle getirebilir ya da içine kötü amaçlı yazılım taşıyabilir.

## Aygıt, sürücü, çekirdek

```text
program -> çekirdek -> sürücü -> aygıt
"ses çal"   ortak dil   çevirmen   ses yongası
```

- **Aygıt:** Bilgisayara bağlı parça: ekran kartı, kamera, fare. Sanal olanları da vardır.
- **Çekirdek:** İşletim sisteminin donanıma doğrudan erişen merkezi.
- **Sürücü:** Çekirdeğin genel isteğini o aygıtın anladığı dile çeviren yazılım. Hatası bütün sistemi çökertebilir.
- **Çekirdek modülü:** Linux'ta çekirdeğe çalışırken takılıp çıkarılan parça. Sürücülerin çoğu böyledir.
- **INF:** Windows sürücü paketinin tarif dosyası. Kurulunca `oem12.inf` gibi bir ad alır.

### Kimlik nasıl okunur?

İşletim sistemi parçayı adından değil, içindeki kimlik numarasından tanır ve sürücüyü bu numarayla eşler.

```text
PCI\VEN_10DE&DEV_28E0&SUBSYS_...    USB\VID_0C45&PID_6D1A&...
    üretici  model                      üretici  ürün
```

`VEN` ve `VID` üreticiyi, `DEV` ve `PID` modeli söyler. Sayılar onaltılıktır. PCI, kasanın içindeki kartların bağlantı yoludur. Adı "Bilinmeyen aygıt" olan parçanın bile kimliği vardır. PCI için `pci-ids.ucw.cz`, USB için `linux-usb.org` listelerinde ara. Tam aygıt yolunun sonundaki bölüm seri numarası içerebilir, yalnız `VEN`/`DEV` ya da `VID`/`PID` kısmını paylaş.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sorunlu aygıtlar | `pnputil /enum-devices /problem` | `Get-PnpDevice -PresentOnly` ve `Problem` süzgeci | `sudo dmesg --level=err,warn` |
| Bağlı aygıtlar | `pnputil /enum-devices /connected` | `Get-PnpDevice -PresentOnly` | `lspci -nn`, `lsusb` |
| Bir sınıf | `pnputil /enum-devices /class Display` | `Get-PnpDevice -Class Display` | `lspci -nn -d ::0300` |
| Aygıtın sürücüsü | `pnputil /enum-devices /class Display /drivers` | `Get-PnpDeviceProperty` | `lspci -k` |
| Kurulu üçüncü taraf sürücüler | `pnputil /enum-drivers` | aynı komut | `lsmod` |
| Sürücü ayrıntısı | `driverquery /v` | `Get-CimInstance Win32_PnPSignedDriver` | `modinfo ad` |
| Yeniden tara | `pnputil /scan-devices` (yönetici) | aynı komut | `sudo udevadm trigger` |

`pnputil`, Windows sürümüne göre seçenek kazanır. Belgeye göre `/enum-devices` Windows 10 1903, kimlikleri yazan `/deviceids` ise Windows 11 21H2 ile gelmiştir. `lspci` için `pciutils`, `lsusb` için `usbutils` paketi gerekir.

## Uygulama

### 1. Sorunlu aygıt var mı?

Tahmin et: İki sayı aynı mı çıkar?

```powershell
pnputil /enum-devices /problem
$hepsi = Get-PnpDevice
"OK olmayan: $(@($hepsi | Where-Object Status -ne 'OK').Count)"
"Bağlı ve sorun kodlu: $(@($hepsi | Where-Object { $_.Present -and $_.Problem -ne 'CM_PROB_NONE' }).Count)"
```

<details>
<summary>Beklenen çıktı</summary>

```text
Microsoft PnP Utility

No devices were found on the system.
OK olmayan: 68
Bağlı ve sorun kodlu: 0
```

68 aygıtın 48'i eskiden takılmış, şimdi bağlı olmayan parçalardı. Kalan 20'si bağlıydı, durumu `Degraded` görünüyordu ama sorun kodu yoktu. Ölçüt `Status` değil, **sorun kodudur**.

</details>

**Farklıysa:** İkinci sayı sıfırdan büyükse `$hepsi | Where-Object { $_.Present -and $_.Problem -ne 'CM_PROB_NONE' } | Format-List FriendlyName, Problem, InstanceId` ile adlarına bak.

### 2. Kimliği ve sürücüyü oku

Ekran kartının üreticisini addan değil kimlikten bul. `8086` Intel, `10DE` NVIDIA, `1002` AMD'dir.

```powershell
$aygitlar = Get-PnpDevice -PresentOnly -Class Display
foreach ($a in $aygitlar) {
    $a.FriendlyName
    [regex]::Match($a.InstanceId, '(VEN|VID)_\w{4}&(DEV|PID)_\w{4}').Value
    $a | Get-PnpDeviceProperty -KeyName DEVPKEY_Device_DriverVersion, DEVPKEY_Device_DriverDate, DEVPKEY_Device_DriverInfPath |
        Format-Table KeyName, Data -AutoSize
}
```

<details>
<summary>Beklenen çıktı (bir kart için)</summary>

```text
Intel(R) UHD Graphics
VEN_8086&DEV_A78B

KeyName                      Data
-------                      ----
DEVPKEY_Device_DriverVersion 32.0.101.7092
DEVPKEY_Device_DriverDate    3.09.2026 03:00:00
DEVPKEY_Device_DriverInfPath oem272.inf
```

</details>

**Farklıysa:** Kimlik satırı boşsa aygıt sanaldır, donanım kimliği taşımaz. `oem` ile başlayan INF sonradan eklenmiş pakettir, başlamıyorsa Windows ile gelmiştir.

### 3. Aynı bilgiyi Linux'ta bul

Linux'ta aygıt bilgisi `/sys` altında dosya olarak durur. `lspci` kurulu olmasa bile kimlik ve sürücü okunur.

```bash
for a in /sys/bus/pci/devices/*; do
  [ -e "$a/vendor" ] || continue
  surucu='sürücü yok'
  if [ -e "$a/driver" ]; then surucu="$(basename "$(readlink "$a/driver")")"; fi
  echo "$(cat "$a/vendor"):$(cat "$a/device") $surucu"
done
```

WSL'de `0x1414:0x008e dxgkrnl` gibi satırlar görürsün. `1414` Microsoft'tur, çünkü WSL gerçek parçaları değil sanal olanları görür.

**Farklıysa:** Gerçek Linux'ta satır çoktur. "sürücü yok" her zaman arıza değildir, bazı köprü yongaları sürücü istemez.

### 4. Modülü ve çekirdek iletilerini incele

```bash
lsmod | head -n 5
modinfo loop | head -n 6
journalctl -k -b -g 'firmware|driver' -n 5 --no-pager || echo 'Kayıt yok ya da yetki eksik.'
```

`lsmod` üçüncü sütunda modülü kaç yerin kullandığını yazar. `modinfo` içinde `filename: (builtin)` görürsen modül çekirdeğin içindedir, ayrı dosyası yoktur. Aygıtı takarken olanı canlı izlemek için `udevadm monitor` aç, sonra aygıtı tak. Hiç satır gelmiyorsa sorun büyük olasılıkla kablo, yuva ya da aygıttadır.

## Sorun kodları

Windows her sorunlu aygıta bir numara verir. Önce koda bak, sonra iş yap.

| Kod | Anlamı | İlk iş |
| :--- | :--- | :--- |
| 10 | Aygıt başlatılamadı | Yeniden başlat, başka yuvayı dene, sonra sürücüyü güncelle |
| 14 | Yeniden başlatma bekliyor | Yeniden başlat |
| 22 | Aygıt devre dışı bırakılmış | Aygıt Yöneticisi'nden etkinleştir |
| 28 | Sürücü kurulu değil | Windows Update, yoksa üreticinin sayfası |
| 31, 39 | Sürücü yüklenemiyor ya da bozuk | Sürücüyü yeniden kur |
| 43 | Aygıt sorun bildirdi, Windows durdurdu | Çıkar tak, başka makinede dene, sonra sürücü |
| 45 | Aygıt şu an bağlı değil | Bir şey yapma, takınca geçer |
| 52 | Sürücünün imzası doğrulanamadı | Kurma, üreticiden imzalı sürümü al |

43 donanım arızasından da gelebilir. Aynı aygıt başka bilgisayarda da hata veriyorsa sürücüyle uğraşma. 52'yi aşmak için imza denetimini kapatmanı söyleyen tarifi uygulama.

## Güvenli sıra

1. **Tanı.** Kodu, kimliği, şu anki sürümü ve sorunun başladığı günü yaz.
2. **Basit olanı ele.** Yeniden başlat, kabloyu ve yuvayı değiştir.
3. **Yedekle.** Çalışan sürücü paketlerini dışa aktar, önemli dosyalarını yedekle.
4. **Doğru kaynaktan güncelle.** Önce Windows Update ve oradaki isteğe bağlı güncellemeler, sonra bilgisayarın ya da parçanın üreticisi. Linux'ta dağıtımın paketleri.
5. **Bir seferde tek sürücü değiştir** ve dene.
6. **Kötüleştiyse geri al.** Aygıt Yöneticisi > aygıtın Özellikleri > Sürücü > Sürücüyü Geri Al.

Çalışan sürücüyü "yenisi var" diye değiştirmek gerekmez. Güvenlik düzeltmesi, yaşadığın bir sorun ya da gereken bir özellik geçerli nedendir. Üçüncü taraf "sürücü güncelleyici" kullanma: yanlış eşleme yapabilir, kaynağını denetleyemezsin.

### Yedekleme ve geri yükleme

```bat
rem Yönetici gerekir (C:\SurucuYedek klasörüne yazar)
mkdir C:\SurucuYedek
pnputil /export-driver * C:\SurucuYedek
```

Yalnız üçüncü taraf paketler aktarılır, Windows ile gelenler zaten sistemdedir. Boyut birkaç GB olabilir, önce boş yere bak. Yedeği başka bir diske de kopyala. Gerek kalmayınca klasörü sil.

Bozulan paketi yedekten kurmak sistemi değiştirir ve yönetici ister: `pnputil /add-driver "C:\SurucuYedek\<klasör>\<ad>.inf" /install`. Windows daha uygun bulduğu bir sürücü varken eskisini **zorla kurmaz**. O durumda Aygıt Yöneticisi'ndeki geri alma yolunu kullan.

## Hız kazandıran kullanım

- Yalnız 28 kodlular, kimlikleriyle: `pnputil /enum-devices /problem 28 /deviceids`
- Sürücü ne zaman değişti? `Get-WinEvent -FilterHashtable @{LogName='System';ProviderName='Microsoft-Windows-UserPnp'} -MaxEvents 10`
- İmzasız sürücü var mı? `Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.IsSigned -eq $false } | Select-Object DeviceName, DriverVersion, InfName`

## Sık karşılaşılan sorunlar

- **`Win32_PnPSignedDriver` bekletiyor:** Bütün sürücüleri gezer, birkaç saniye sürer. Tek aygıt için `Get-PnpDeviceProperty` kullan.
- **İki komut farklı sürücü tarihi veriyor:** `Win32_PnPSignedDriver` bazı makinelerde günü ve ayı yer değiştirir, 3 Eylül 9 Mart görünür. `pnputil` de tarihi ay/gün/yıl yazar. Tarihe değil **sürüm numarasına** bak.
- **Sürücü tarihi 1968 ya da 2006:** Üretici bilerek eski tarih yazmıştır, Windows'taki genel sürücü ile yarışırken özel davranış ister. "Çok eski, güncelle" anlamına gelmez.
- **`lspci` bazı alanlarda `<access denied>` yazıyor:** O alanlar yönetici ister. Kimlik ve sürücü için gerekmez.
- **WSL'de `lsusb` boş:** USB aygıtları WSL'e kendiliğinden geçmez.

## Kendini dene

1. Kameranın ya da farenin `VID` ve `PID` değerini bul, üreticisini listeden doğrula. Aygıt adıyla uyuşuyor mu?
2. Bir USB belleği tak, çıkar ve `Get-PnpDevice` ile yeniden ara. Kaydı silindi mi, `Present` ne diyor?

## Betik görevin

- **Görev:** Sorunlu aygıtları koduyla, anlamıyla ve önerilen ilk işle listele.
- **Dosya:** `scripts/hardware/device-problems.ps1` ve `.sh`
- **Gereksinimler:** Yalnız bağlı aygıtlara bakar. Ad, sınıf, `VEN`/`DEV` ya da `VID`/`PID`, sorun kodu, sürücü sürümü yazar. Tam aygıt yolunu yazmaz. Bilinmeyen kod için "tabloda yok" der. Hiçbir aygıtı değiştirmez.
- **Bitti sayılması için:**
  1. Sonuç sayısı `pnputil /enum-devices /problem` ile aynıdır.
  2. Bağlı olmayan eski aygıtlar listede yoktur.
  3. Sorun yoksa bunu söyler ve 0 ile, sorun varsa belgelenmiş başka bir kodla çıkar.
  4. Linux sürümü `lspci` yokken de çalışır ya da neyi denetleyemediğini yazar.

<details>
<summary>İpuçları</summary>

- PowerShell: `Get-CimInstance Win32_PnPEntity` sınıfında `ConfigManagerErrorCode` sayı olarak gelir. Süzgeci `-Filter` ile ver, hızlıdır.
- Kod ve anlam çiftleri için karma tablo kur, betiğin içine dağıtma.
- Bash: `/sys/bus/pci/devices/*/vendor`, `driver` bağı, `journalctl -k -p err`. Sürücüsüz aygıtı "olası sorun" diye yaz, kesin konuşma.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [device-problems](../../scripts/hardware/device-problems.md).

---

- **Önceki:** [Güç, pil ve sıcaklık](39-guc-pil-sicaklik.md)
- **Sonraki:** [Sistem onarımı](41-sistem-onarimi.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
