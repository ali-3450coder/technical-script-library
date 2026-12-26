---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, hardware]
---

# 41. Sistem onarımı

Bu dersin sonunda bozulan bir sistemde önce kanıt ve yedek alacak, sonra onarımı en az riskli adımdan başlayarak doğru sırayla yapacaksın.

## Neden önemli?

Bilgisayar mavi ekran veriyor ya da açılmıyor. İnternette on ayrı komut buluyor, hepsini art arda deniyorsun. Biri işe yararsa hangisi olduğunu bilmiyorsun, biri zarar verirse geri dönemiyorsun. Onarım komut ezberi değil, sıradır.

## Onarımın mantığı

```text
1. dosyaları ve anahtarı kurtar
2. kanıt topla: ne zaman başladı, o gün ne değişti?
3. en az etkili adımı uygula -> dene -> düzeldiyse dur
4. düzelmediyse bir sonraki adım
```

**Bir seferde tek değişiklik** yap ve not al. Salt okunur adım her zaman onaran adımdan, onaran adım sıfırlamadan önce gelir. Disk arızasından kuşkulanıyorsan 1. madde her şeyden önemlidir: onarım denemeleri zayıf diski yorar.

### Önce anahtar ve yedek

**BitLocker**, Windows'un disk şifrelemesidir. Kurtarma ortamı ya da donanım değişikliği, 48 haneli **kurtarma anahtarını** isteyebilir. Anahtar yoksa dosyalar açılmaz, Microsoft da geri veremez.

- Anahtarı makine çalışırken bul: `https://aka.ms/myrecoverykey` adresinde Microsoft hesabınla görürsün. İş ya da okul bilgisayarında BT birimine sor.
- Yazdır ya da başka bir aygıtta sakla. Aynı bilgisayarın diskindeki kopya işe yaramaz.
- Dosyalarını 21. dersteki gibi başka bir diske yedekle ve yedeği açıp dene.

Diskin şifreli mi? Yönetici terminalinde `manage-bde -status C:` yalnız okur ve söyler. `manage-bde -protectors -get C:` anahtarın kendisini ekrana yazar. O çıktının fotoğrafını ve kopyasını kimseyle paylaşma.

## Kanıt topla

### 1. Beklenmeyen kapanmalar

Tahmin et: Son otuz günde kaç tane oldu?

```powershell
$son = (Get-Date).AddDays(-30)
$aranan = [ordered]@{ '41' = 'Microsoft-Windows-Kernel-Power'; '6008' = 'EventLog'; '1001' = 'Microsoft-Windows-WER-SystemErrorReporting' }
foreach ($id in $aranan.Keys) {
    $f = @{ LogName = 'System'; ProviderName = $aranan[$id]; Id = [int]$id; StartTime = $son }
    "${id}: $(@(Get-WinEvent -FilterHashtable $f -ErrorAction SilentlyContinue).Count)"
}
```

Sağlıklı makinede üçü de `0` olur. **Farklıysa** tabloyla oku:

| Kayıt | Anlamı |
| :--- | :--- |
| 41 | Windows düzgün kapanmadan yeniden açıldı. Neden değil, sonuçtur |
| 6008 | Önceki kapanma beklenmiyordu, metninde saati yazar |
| 1001 (System) | Mavi ekran oldu, metninde hata kodu ve döküm dosyası yazar |
| 1074 | Biri ya da bir program bilerek kapattı. Sorun değildir |

41 içindeki `BugcheckCode` sıfır değilse mavi ekran kodudur ve ondalık yazılır: `159`, belgelerdeki `0x9F` değeridir. PowerShell'de `'0x{0:X}' -f 159` çevirir. Kod sıfırsa elektrik kesintisi, güç kaynağı, ısınma ya da düğmeye basılı tutma akla gelir. Kaynağı da süz: Application günlüğündeki 1001 başka bir kayıttır, sıradan program hatalarını da içerir.

### 2. O gün ne değişti?

```powershell
Get-HotFix | Where-Object InstalledOn | Sort-Object InstalledOn -Descending | Select-Object -First 3 HotFixID, InstalledOn
$endeks = Get-CimInstance Win32_ReliabilityStabilityMetrics | Sort-Object TimeGenerated -Descending | Select-Object -First 1
if ($endeks) { 'Kararlılık: {0:N1} / 10' -f $endeks.SystemStabilityIndex } else { 'Kararlılık denetlenemedi.' }
```

`Get-HotFix` bütün güncellemeleri göstermez, sürücü ve uygulama güncellemeleri burada yoktur. Ayrıntılı olaylar `Win32_ReliabilityRecords` sınıfındadır ama okuması bir dakikayı aşabilir. Aynı bilginin takvimli görünümü `perfmon /rel` ile açılır: ilk kırmızı işaretin olduğu güne git, o gün kurulanlara bak.

### 3. Linux'ta aynı sorular

```bash
systemctl --failed --no-pager
journalctl -b -1 -p err -n 10 --no-pager || echo 'Önceki açılış yok ya da yetki eksik.'
systemd-analyze blame --no-pager | head -n 5
systemd-analyze critical-chain --no-pager | head -n 8
dpkg --audit && echo 'Paket kaydı temiz.'
df -h / && df -i /
```

- `-b -1` bir önceki açılıştır, çöken açılışın hatası buradadır. `blame` servisleri süresine göre sıralar, ama paralel çalışanlar toplanmaz. Açılışı gerçekten bekleten zinciri `critical-chain` gösterir.
- `dpkg --audit` yarım kalmış kurulumları yazar, sessizlik iyidir. `df -i` dosya sayısı sınırını gösterir. Yer varken "No space left" diyorsa burası dolmuştur.

## Windows dosyalarını onar

İki ayrı depo vardır. **SFC** çalışan sistem dosyalarını denetler, bozuk olanın yerine **bileşen deposundan** sağlam kopya koyar. Depo da bozuksa SFC'nin elinde sağlam kopya kalmaz. **DISM** o depoyu onarır. Bu yüzden Microsoft, onarımda önce DISM sonra SFC çalıştırılmasını söyler.

| Komut | Ne yapar? | Değiştirir mi? |
| :--- | :--- | :--- |
| `sfc /verifyonly` | Sistem dosyalarını denetler | Hayır |
| `DISM ... /CheckHealth` | Daha önce işaretlenmiş bozulma var mı bakar, hızlıdır | Hayır |
| `DISM ... /ScanHealth` | Depoyu baştan tarar, dakikalar sürer | Hayır |
| `DISM ... /RestoreHealth` | Depoyu onarır, dosyaları Windows Update'ten alır | Evet |
| `sfc /scannow` | Denetler ve onarır | Evet |

Önce yalnız bak. Son satır, az sonra göreceğin kurtarma ortamının (WinRE) hazır olup olmadığını yazar:

```bat
rem Yönetici gerekir (yalnızca okur, onarmaz)
sfc /verifyonly
DISM /Online /Cleanup-Image /CheckHealth
DISM /Online /Cleanup-Image /ScanHealth
chkdsk C:
reagentc /info
```

Sorun bulunduysa önce dönebileceğin bir **geri yükleme noktası** al. Yönetici PowerShell 5.1'de `Checkpoint-Computer -Description 'Onarım öncesi' -RestorePointType MODIFY_SETTINGS` sistemi değiştirir, 7'de yoktur. Koruma kapalıysa ya da son 24 saatte bir nokta alındıysa yenisini oluşturmaz. Dönmek için Başlat menüsünde `rstrui` yaz: sistem dosyaları ve ayarlar döner, kişisel dosyaların yedeklenmez.

Sonra sırayla onar. Dizüstünü prize tak, komut bitmeden pencereyi kapatma:

```bat
rem Yönetici gerekir, sistemi değiştirir
DISM /Online /Cleanup-Image /RestoreHealth
sfc /scannow
sfc /verifyonly
```

`chkdsk C:` salt okunur tarar; kullanımdaki diskte geçici yanlış uyarılar verebilir. Gerçek bir dosya sistemi hatası gördüğünde onarım aşamasında `chkdsk C: /scan /forceofflinefix` çalıştırabilirsin — bu komut **sistemi değiştirir**: bulduğu bozulmayı sonradan düzeltilmek üzere işaretler. Ardından `chkdsk C: /spotfix` işaretli yerleri onarır (C diski kullanımda olduğundan yeniden başlatma ister). `/r` bütün yüzeyi okur, saatler sürer ve ölmekte olan diski zorlar. Önce yedek al, 38. dersteki disk sağlığına bak.

## Bozuk dosya sistemini güvenle dene

`fsck` Linux'un dosya sistemi denetçisidir. `-n` hiçbir şeyi değiştirmez, bütün sorulara "hayır" der. Bağlı diskte onarım yapmak veriyi bozabilir, `-n` sonucu da bağlı diskte güvenilir değildir. Burada gerçek disk yerine bir **imaj dosyası** bozulur. Tahmin et: Üç denetimin çıkış kodu ne olur?

```bash
d="$(mktemp -d)" && cd "$d" && PATH="$PATH:/usr/sbin"
truncate -s 20M disk.img && mkfs.ext4 -q disk.img
echo merhaba > not.txt
debugfs -w -R 'write not.txt not.txt' disk.img > /dev/null 2>&1
debugfs -w -R 'clri not.txt' disk.img > /dev/null 2>&1
kod=0; e2fsck -fn disk.img > /dev/null 2>&1 || kod=$?; echo "Bakış: $kod"
kod=0; e2fsck -fy disk.img > /dev/null 2>&1 || kod=$?; echo "Onarım: $kod"
kod=0; e2fsck -fn disk.img > /dev/null 2>&1 || kod=$?; echo "Son bakış: $kod"
cd / && rm -r -- "$d"
```

Sırayla `4`, `1` ve `0` yazar: onarılmamış hata var, hata onarıldı, temiz. `clri` dosyanın kaydını sildiği için onarım dosyayı geri getirmez, yalnız tutarsızlığı kaldırır. Onarım yedeğin yerini tutmaz.

## Karar ağacı

```text
Sistem açılıyor mu?
|
+- EVET -> yedek al -> kanıt topla
|     +- bir güncellemeden sonra başladı -> onu kaldır / sürücüyü geri al
|     +- dosya hatası, mavi ekran        -> disk sağlığı -> DISM, SFC
|     +- hep yük altındayken kapanıyor   -> ısı ve güç (39. ders)
|     +- yalnız tek program bozuk        -> o programı onar, sisteme dokunma
|
+- HAYIR -> ekranda hiçbir şey yok -> donanım: priz, ekran, kablo, servis
      +- üretici logosu var, Windows yok
            1. takılı USB aygıtlarını çıkar, yeniden dene
            2. WinRE: Başlangıç Onarma
            3. WinRE: son güncellemeyi kaldır
            4. WinRE: geri yükleme noktası
            5. güvenli mod: son sürücü ya da programı kaldır
            6. WinRE komut satırı: dosyaları kurtar
            7. Bu bilgisayarı sıfırla (en son)
```

### WinRE ve güvenli mod

**WinRE**, ayrı bir bölümden açılan küçük onarım sistemidir. **Güvenli mod**, Windows'u en az sürücüyle açar. Orada sorun yoksa neden büyük olasılıkla sonradan eklenen bir sürücü ya da programdır.

- **Windows açılıyorsa:** Ayarlar > Sistem > Kurtarma > Gelişmiş başlangıç > Şimdi yeniden başlat. Oturum ekranında Shift tuşunu basılı tutup Yeniden başlat'ı seçmek de aynı yere götürür.
- **Açılmıyorsa:** Windows, art arda iki başarısız açılıştan sonra WinRE'yi kendisi açar. Son çare, Windows yüklenirken güç düğmesiyle iki kez kapatmaktır, üçüncüde onarım ekranı gelir. Kurulum USB'si de aynı araçları açar.
- **Güvenli mod:** Sorun gider > Gelişmiş seçenekler > Başlangıç Ayarları > Yeniden başlat, sonra `4`. Ağ gerekiyorsa `5`.

WinRE'de Windows diski başka harf alabilir. `dir C:\Windows` ile yerini bul, sonra harfi yaz: `sfc /scannow /offbootdir=D:\ /offwindir=D:\Windows`. Açılış kayıtlarını değiştiren `bcdedit` ve `bootrec` tariflerini kör uygulama, yanlış satır açılan sistemi de açılmaz yapar.

### Linux açılmıyorsa

1. Açılış menüsünde (GRUB) gelişmiş seçeneklerden **bir önceki çekirdeği** dene.
2. Kurtarma kipini seç. `rescue` diskleri bağlayıp az servisle açılır, `emergency` neredeyse yalnız kabuk verir.
3. Disk dolu mu bak: `df -h`, `df -i`. Dolu disk oturum ekranını bile engelleyebilir.
4. Yarım kalan paketleri tamamla.
5. Dosya sistemi hatası varsa canlı USB ile aç, bölümü bağlamadan önce `fsck -n`, yedekten sonra onar.

```bash
# Yönetici gerekir, sistemi değiştirir
sudo journalctl --vacuum-size=200M
sudo apt clean
sudo dpkg --configure -a
sudo apt --fix-broken install
```

İlk iki satır eski günlükleri ve inmiş paket dosyalarını siler, geri gelmez ama sisteme gerekmez. İncelenecek hata varsa önce günlüğü kopyala. Son satırı onaylamadan önce kaldırılacak paketleri oku. Provası sudo istemez: `apt-get -s --fix-broken install`.

## Hız kazandıran kullanım

- Doğrudan kurtarma menüsüne (yönetici, hemen yeniden başlatır): `shutdown /r /o /t 0`. Önce bütün açık işlerini kaydet.
- SFC'nin bulduklarını süz (yönetici): `findstr /c:"[SR]" %windir%\Logs\CBS\CBS.log`
- Önceki açılışların listesi: `journalctl --list-boots`

## Sık karşılaşılan sorunlar

- **`sfc` ya da `DISM` hemen kapanıyor:** Yetki eksiktir. DISM bu durumda `740`, `sfc` `1` koduyla çıkar. Çalışmadı demek "sorun yok" demek değildir.
- **SFC "bazılarını onaramadı" diyor:** DISM `/RestoreHealth` bitmeden çalıştırılmış olabilir. Yeniden başlat, sırayı yinele.
- **DISM kaynak dosyayı bulamıyor:** Windows Update'e ulaşamıyordur. Ağı düzelt ya da aynı sürümün kurulum dosyalarını `/Source` ile göster.
- **Aynı bozulma birkaç gün sonra dönüyor:** Dosyayı değil nedeni onar: disk, bellek ya da güç arızası olabilir.

## Kendini dene

1. Kurtarma anahtarını şimdi bul ve anahtar kimliğini doğrula. Bilgisayarın açılmasaydı ona nereden ulaşırdın?
2. Arkadaşının makinesi güncellemeden sonra açılmıyor. Karar ağacıyla ilk dört adımı ve her birinin riskini yaz.

## Betik görevin

- **Görev:** Onarımdan önce sistemin durumunu tek rapora yaz.
- **Dosya:** `scripts/hardware/repair-snapshot.ps1` ve `.sh`
- **Gereksinimler:** Tamamen salt okunurdur, onarım komutu çağırmaz. Sistem sürümü, son açılış, boş disk alanı, son 30 günün beklenmeyen kapanmaları, son güncellemeler ve sorunlu aygıt sayısını yazar. Yönetici isteyen bölümler (SFC, DISM, WinRE) yetki yoksa atlanır. Kullanıcı adı, makine adı ve kurtarma anahtarı rapora girmez.
- **Bitti sayılması için:**
  1. Normal kullanıcıyla sonuna kadar çalışır, atlananları "denetlenemedi" diye listeler.
  2. "Kayıt yok" ile "okunamadı" ayrı yazılır.
  3. Bir bölüm hata verince öbürleri yine çalışır.
  4. Onarımdan sonra alınan ikinci rapor birinciyle satır satır karşılaştırılabilir.

<details>
<summary>İpuçları</summary>

- Her bölümü adı, durumu ve değeri olan bir nesne döndüren küçük fonksiyon yap.
- PowerShell: `Get-WinEvent`, `Get-HotFix`, `Get-Volume`, `$LASTEXITCODE`, `try` / `catch`. Kayıt bulunmaması `NoMatchingEventsFound` hatasıdır, onu yetki hatasından ayır.
- Bash: `systemctl --failed`, `journalctl --list-boots`, `dpkg --audit`, `df`, `id -u`.

</details>

---

- **Önceki:** [Aygıtlar ve sürücüler](40-aygit-surucu.md)
- **Sonraki:** [Ekran kartını çalıştırma](42-gpu-medya.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
