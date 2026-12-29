---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, hardware]
---

# 38. Disk sağlığı, bölüm ve bağlama

Bu dersin sonunda diskin katmanlarını ayırt edecek, sağlık bilgisini sınırlarıyla okuyacak ve bölümleme ile onarımı gerçek diske dokunmadan bir dosya üzerinde deneyeceksin.

## Neden önemli?

"Disk bozuldu" dört ayrı şey olabilir: aygıt ölüyordur, bölüm tablosu silinmiştir, dosya sistemi tutarsızdır ya da disk yalnızca bağlanmamıştır. Her birinin çözümü farklıdır. Ölen diske onarım komutu vermek, kurtarılabilecek veriyi de götürebilir.

## Dört katman

```text
Disk                  /dev/nvme0n1, Disk 0      aygıtın kendisi
  Bölüm               nvme0n1p3, Partition 3    diskin ayrılmış bir dilimi
    Dosya sistemi     ext4, NTFS                dosya adlarının ve yerlerinin düzeni
      Bağlama noktası /home, C:                 sistemde göründüğü yer
```

- **Bölüm tablosu**, diskteki dilimlerin listesidir: hangisi nerede başlar, nerede biter? Güncel türü **GPT**, eskisi MBR'dir. Diski bölmek bu listeye yazmaktır.
- **Biçimlendirme**, bölümün içine boş bir dosya sistemi kurar. Eski dosyalara giden yol kaybolur.
- **Bağlama**, dosya sistemini bir klasöre ya da harfe iliştirir. Dosyaları silmez, geri alınır.
- **HDD** döner plakalıdır, sarsıntıdan etkilenir. **SSD** hücrelere yazar, hücrelerin yazılma ömrü sınırlıdır.

| Bak | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Aygıt | Yok | `Get-PhysicalDisk` | `lsblk -d` |
| Bölüm tablosu türü | Yok | `Get-Disk` | `lsblk -o NAME,PTTYPE` |
| Bölümler | Yok | `Get-Partition` | `lsblk` |
| Dosya sistemi | Yok | `Get-Volume` | `lsblk -f`, `sudo blkid` |
| Bağlama noktası | `mountvol C: /L` | `Get-Partition` içinde `DriveLetter` | `findmnt` |

## Uygulama 1: Kendi diskini oku

**Tahmin et:** Diskinde kaç bölüm var? Dosya Gezgini'nde gördüğünle aynı mı?

```powershell
Get-Partition | Format-Table DiskNumber, PartitionNumber, DriveLetter, Type, @{ n = 'MB'; e = { [int]($_.Size / 1MB) } }
```

```bash
lsblk -f
findmnt /
```

<details><summary>Beklenen çıktı</summary>

```text
DiskNumber PartitionNumber DriveLetter Type         MB
---------- --------------- ----------- ----         --
         0               1             System      300
         0               2             Reserved    128
         0               3           C Basic    462628
         0               4             Recovery   1224
```

`System` bilgisayarı başlatan dosyaları, `Recovery` onarım ortamını taşır. Harfleri yoktur, bu yüzden görünmezler. Yer kazanmak için silinmezler.

</details>

**Farklıysa:** WSL'de `lsblk` bölümsüz sanal diskler gösterir, dosya sistemi doğrudan diske kurulmuştur. `C:` hangi fiziksel diskin üstünde? Katmanları geri izle: `Get-Partition -DriveLetter C | Get-Disk | Get-PhysicalDisk`

## Sağlık bilgisi ve sınırı

Disk kendi hata sayılarını, sıcaklığını ve aşınmasını tutar. Bu düzene **SMART** denir. Windows özet durumu `HealthStatus` alanında verir: `Healthy`, `Warning`, `Unhealthy` ya da `Unknown`. `Healthy`, "şu an bilinen bir uyarı yok" demektir, "bozulmayacak" demek değildir. Diskler uyarı vermeden de ölür. Bu alan dosya sistemini de denetlemez: sağlam diskte bozuk dosya sistemi olabilir. Hiçbir sağlık bilgisi yedeğin yerini tutmaz.

**Tahmin et:** Aşınma ve sıcaklık normal kullanıcıyla okunur mu?

```powershell
try {
  Get-PhysicalDisk | Get-StorageReliabilityCounter -ErrorAction Stop |
    Select-Object DeviceId, Temperature, Wear, PowerOnHours, ReadErrorsUncorrected
} catch { "Denetlenemedi: $($_.Exception.Message)" }
```

<details><summary>Beklenen çıktı</summary>

`Denetlenemedi: İstemcinin CIM kaynağına erişme olanağı yoktu.` Yetki yetmediğinde sonuç "iyi" değil, "denetlenemedi" olur. Yönetici terminalinde değerler gelir. `Wear` aşınma göstergesidir, yüzde olarak yükselir. Boş alan, diskin o bilgiyi vermediği anlamına gelir.

</details>

Linux'ta araç `smartctl`, paketi `smartmontools`'tur ve yönetici ister. `sudo smartctl --scan` disk adlarını, `sudo smartctl -H /dev/nvme0` genel durumu, `-a` bütün kaydı yazar. Çıktıda seri numarası da vardır. Belgeye göre başarısız sonuç, diskin ya bozulduğunu ya da 24 saat içinde bozulacağını tahmin ettiğini söyler. O anda tek iş veriyi kopyalamaktır.

| Belirti | Katman | İlk iş |
| :--- | :--- | :--- |
| `Warning`, `Unhealthy`, artan okuma hatası, tıkırtı | Aygıt | Yazmayı bırak, hemen yedekle, diski değiştir |
| Dolu olması gereken diskte `PartitionStyle` `RAW` | Bölüm tablosu | "Başlat" ve "Biçimlendir" önerisini reddet, kurtarmayı kopya üzerinde yap |
| Dosya açılmıyor, "yapı bozuk" iletisi | Dosya sistemi | Yedekle, salt okunur denetle, sonra onar |
| Disk sağlam, klasör boş | Bağlama | `findmnt` ya da `Get-Partition` ile bak |

## Dosya sistemini denetleme

Önce salt okunur sor, onarımı sonra düşün. Yönetici terminalinde `chkdsk C:` yalnız raporlar. Kullanımdaki diskte gerçek olmayan hatalar da gösterebilir. `/f` onarır ve diski kilitler, sistem diskinde yeniden başlatma ister. `/r` ayrıca bütün yüzeyi okur, saatler sürebilir ve ölen diski yorar. Yedek almadan ikisini de çalıştırma. Linux'ta karşılığı `fsck -n` komutudur, `-n` her soruya "hayır" der. **Bağlı** dosya sistemini onarmak veriyi bozabilir, sonucu da güvenilmezdir. Şimdi bunu zararsız bir dosyada göreceksin.

## Uygulama 2: Dosyadan disk yap (Bash)

Linux'ta dosya sistemi bir dosyanın içine de kurulur. Bu dosyaya **disk imajı** denir. Adımları aynı terminalde sırayla yap, hiçbiri yönetici istemez.

### 1. İmajı oluştur, içine dosya koy

**Tahmin et:** 64 MB'lık imaj diskte ne kadar yer kaplar?

```bash
PATH="$PATH:/usr/sbin"
d="$(mktemp -d)" && cd "$d"
truncate -s 64M disk.img && mkfs.ext4 -q -L deneme disk.img
echo 'merhaba' > not.txt && debugfs -w -R 'write not.txt not.txt' disk.img 2> /dev/null
ls -lsh disk.img
dumpe2fs -h disk.img 2> /dev/null | grep -E 'state|Block size|Inode count'
```

<details><summary>Beklenen çıktı</summary>

```text
Allocated inode: 12
4.2M -rw-r--r-- 1 ali ali 64M Dec 26 02:59 disk.img
Filesystem state:         clean
Inode count:              16384
Block size:               4096
```

İlk sütun kaplanan, `64M` görünen boyuttur. `truncate` yalnız boyutu bildirir, yazılmayan yer tutulmaz. `debugfs` imajı bağlamadan açar ve dosyayı içine koyar. **Inode**, dosyanın adından ayrı duran kaydıdır: izinler, boyut ve verinin yeri. Sayısı ext4 kurulurken belirlenir. 18. dersteki "yer var ama dosya oluşmuyor" sorunu bu sayının bitmesidir.

</details>

**Farklıysa:** `command not found` çıkarsa `e2fsprogs` paketine bak. Hedefin **dosya adı** olduğunu her seferinde denetle: `mkfs` komutuna `/dev/` ile başlayan yol verirsen o diskin içeriği gider.

### 2. Boz, denetle, onar

**Tahmin et:** Dosyanın inode kaydını silip adını bırakırsan denetim ne yapar?

```bash
PATH="$PATH:/usr/sbin"
cd "$d"
debugfs -w -R 'clri /not.txt' disk.img 2> /dev/null
e2fsck -fn disk.img 2> /dev/null; echo "Denetim: $?"
e2fsck -fy disk.img > /dev/null 2>&1; echo "Onarım: $?"
e2fsck -fn disk.img > /dev/null 2>&1; echo "Son durum: $?"
```

<details><summary>Beklenen çıktı</summary>

```text
Entry 'not.txt' in / (2) has deleted/unused inode 12.  Clear? no
...
deneme: ********** WARNING: Filesystem still has errors **********
Denetim: 4
Onarım: 1
Son durum: 0
```

`e2fsck`, `fsck` komutunun ext4 için çağırdığı programdır. `-f` temiz görünse de denetler. Kod 4 "hata var, düzeltilmedi", 1 "düzeltildi" demektir. Dosya sistemi artık tutarlı, ama `not.txt` geri gelmedi. **Onarım düzeni kurtarır, veriyi değil.** Yedek bu yüzden önce gelir.

</details>

### 3. Bölümle ve temizle

**Tahmin et:** İlk bölüm diskin en başından mı başlar?

```bash
PATH="$PATH:/usr/sbin"
cd "$d" && truncate -s 128M bolumlu.img
printf 'label: gpt\nsize=64M, name=veri\nname=yedek\n' | sfdisk -q bolumlu.img
sfdisk -l bolumlu.img | tail -3
cd / && rm -r -- "$d"
```

<details><summary>Beklenen çıktı</summary>

Hayır. `Start` sütununa bak: ilk bölüm 2048. sektörden, yani 1 MB'tan başlar. Öndeki alan bölüm tablosu ve hizalama içindir. `sfdisk -d disk` tabloyu metin olarak yazar, bu yalnız sınırların yedeğidir.

</details>

## Bağlama

İmajı gerçekten bağlamak yönetici ister. Blok kendi imajını kurar, bağlar ve ayırır:

```bash
# Yönetici gerekir, sistemi değiştirir
PATH="$PATH:/usr/sbin"
d="$(mktemp -d)" && mkdir "$d/yer"
truncate -s 64M "$d/disk.img" && mkfs.ext4 -q "$d/disk.img"
sudo mount -o loop,ro "$d/disk.img" "$d/yer"
findmnt "$d/yer"
sudo umount "$d/yer" && rm -r -- "$d"
```

`loop` dosyayı disk gibi gösterir, `ro` salt okunur bağlar. `umount` başarısızsa klasör silinmez. O klasörde açık terminali kapatıp son satırı yinele.

Açılışta bağlanacak diskler `/etc/fstab` dosyasında durur. Yanlış satır, açılışı kurtarma kipinde durdurabilir. Satırı önce ayrı bir dosyaya yazıp `findmnt --verify --tab-file dosya` ile sına, sonra yedeğini aldığın gerçek dosyaya ekle:

```text
UUID=11111111-2222-3333-4444-555555555555  /mnt/veri  ext4  defaults,nofail  0  2
```

Alanlar aygıt, yer, tür, seçenekler, `dump` ve denetim sırasıdır. Aygıtı `/dev/sdb1` ile değil UUID (dosya sisteminin kimliği) ile yaz, disk adları değişebilir. `nofail`, disk takılı değilse hata bildirilmesini önler.

## Windows'ta sanal disk

VHDX, Windows'un disk imajıdır. Blok disk numarasını sana yazdırmaz, imajdan alır ve sanal olduğunu denetler:

```powershell
# Yönetici gerekir, sistemi değiştirir
$ErrorActionPreference = 'Stop'; $vhd = "$env:TEMP\ders38.vhdx"; $komut = "$env:TEMP\ders38.txt"
if (Test-Path $vhd) { throw "$vhd zaten var." }
Set-Content $komut "create vdisk file=`"$vhd`" maximum=128 type=expandable"
diskpart /s $komut
if ($LASTEXITCODE -ne 0) { throw 'Sanal disk oluşmadı.' }
try {
  Mount-DiskImage -ImagePath $vhd | Out-Null
  $disk = Get-Disk -Number (Get-DiskImage -ImagePath $vhd).Number
  if ($disk.BusType -ne 'File Backed Virtual' -or $disk.PartitionStyle -ne 'RAW') { throw 'Bu, boş deneme diski değil.' }
  $disk | Initialize-Disk -PartitionStyle GPT -PassThru |
    New-Partition -UseMaximumSize | Format-Volume -FileSystem NTFS -NewFileSystemLabel deneme
} finally { Dismount-DiskImage -ImagePath $vhd -ErrorAction SilentlyContinue | Out-Null; Remove-Item $vhd, $komut -ErrorAction SilentlyContinue }
```

Zincir katmanların sırasıdır: tabloyu kur, bölümü aç, biçimlendir. `finally` imajı ayırır ve siler.

> [!WARNING]
> Bu zinciri gerçek diske uyarlama. Bölüm değiştirmeden önce başka bir diskte **geri yüklemesi denenmiş** yedek olmalı. Yanlış disk numarası bütün diski götürür, "geri al" yoktur.

## Hız kazandıran kullanım

- Yalnız sorunlu diskleri yaz: `Get-PhysicalDisk | Where-Object HealthStatus -ne 'Healthy'`
- Bu klasör hangi diskte? `findmnt -T .`

## Sık karşılaşılan sorunlar

- **`lsblk -f` boş alan gösteriyor:** Aygıt bilgisi eksiktir, doğrudan okumak yönetici ister. `sudo blkid` dene.
- **`umount: target is busy`:** Bir program orada açık. `sudo lsof +f -- /mnt/veri` ile bul.

## Kendini dene

1. Kendi diskin için dört katmanı tek satırda yaz: aygıt, bölüm, dosya sistemi, bağlama noktası.
2. Uygulama 2'yi imaja ikinci bir dosya koyarak yinele. Onarımdan sonra sağlam dosya duruyor mu?
3. `Healthy` görünen diskte dosya açılmıyor. Hangi katmana bakarsın, ilk komutun ne olur?

## Betik görevin

- **Görev:** Disklerin sağlık ve bağlama özetini çıkar.
- **Dosya:** `scripts/hardware/disk-health.ps1` ve `.sh`
- **Gereksinimler:** Yalnız okur, onarım ve biçimlendirme içermez. Her disk için tür, sağlık, bölümler ve doluluk yazar. Okunamayan sağlık `denetlenemedi` olur. Seri numarası yazmaz. Çıkış kodu üç durumu ayırır: sorun yok, uyarı var, denetlenemeyen var.
- **Bitti sayılması için:**
  1. Normal kullanıcıyla yarıda kalmaz, okuyamadığı aşınma için "iyi" demez.
  2. WSL'deki sanal diskte sağlık bilgisi varmış gibi davranmaz.
  3. Sahte bir `Warning` kaydıyla uyarı kodu döner.
  4. Betikte diske yazan komut yoktur.

<details><summary>İpuçları</summary>

- Değerlendirmeyi nesne alan ayrı bir fonksiyona koy, sahte kayıtla sınarsın. PowerShell'de `try` / `catch`, Bash'te `lsblk -J` ve varsa `smartctl -H`.
- `smartctl` çıkış kodu durumların toplamıdır: 1 komut hatasını, 2 ve 4 aygıt ya da okuma sorununu, 8 bozulan diski anlatır. Tek durumu `(( kod & 8 ))` ile ayır.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [disk-health](../../scripts/hardware/disk-health.md).

---

- **Önceki:** [Yavaşlığın nedenini bulma](37-performans-darbogaz.md)
- **Sonraki:** [Güç, pil ve sıcaklık](39-guc-pil-sicaklik.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
