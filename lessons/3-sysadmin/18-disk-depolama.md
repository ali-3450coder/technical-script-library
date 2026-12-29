---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 18. Disk ve depolama

Bu dersin sonunda dolan diskin nedenini bulacak, büyük klasörleri raporlayacak ve geçici dosyaları önce listeleyip sonra sileceksin.

## Neden önemli?

Disk dolunca güncelleme yarım kalır, programlar kayıt yapamaz. Panikle rastgele klasör silmek ise daha büyük sorun çıkarır. Doğru sıra: ölç, bul, listele, sonra sil.

## Önce ölç, sonra daralt

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Diskteki boş alan | `dir C:\` | `Get-Volume` | `df -h` |
| Bir klasörün toplamı | `dir /s /a klasor` | `(Get-ChildItem klasor -Recurse -File -Force \| Measure-Object Length -Sum).Sum` | `du -sh klasor` |
| Alt klasörleri sırala | Yok | Aşağıdaki uygulama | `du -xh --max-depth=1 . \| sort -rh \| head` |
| 100 MB üstü dosyalar | `forfiles /s /c "cmd /c if @fsize GEQ 104857600 echo @path"` | `Get-ChildItem -Recurse -File \| Where-Object Length -gt 100MB` | `find . -xdev -type f -size +100M` |

- `df` diskin tamamına, `du` klasörlere bakar.
- `dir /s` çıktısında toplam en sondadır, son iki satıra bak.
- `-x` ve `-xdev` aramayı aynı disk bölümünde tutar. WSL'de `/mnt/c` altına dalmayı böyle önlersin.

Üstten başla, en büyük klasöre gir, aynı ölçümü orada yinele. Birkaç adımda nedene ulaşırsın.

## Dolan şey disk mi, bölüm mü?

Doluluk aygıtın değil, dosya sisteminin ölçüsüdür. Bir **fiziksel disk** birkaç **bölüme** ayrılabilir. Her bölüm Windows'ta bir harfte, Linux'ta bir **bağlama noktasında** (klasörde) görünür. `C:` doluyken aynı diskteki `D:` boş olabilir.

**PowerShell**

```powershell
Get-PhysicalDisk | Format-Table DeviceId, FriendlyName, MediaType, Size
Get-Partition | Format-Table DiskNumber, PartitionNumber, DriveLetter, Size
```

**Bash**

```bash
lsblk
df -h /
```

`DiskNumber`, bölümün hangi diskte olduğunu gösterir. `lsblk` bölümleri diskin altında ağaç gibi çizer, WSL'de yalnız sanal diskler görünür. Harfsiz küçük bölümler açılış ve kurtarma içindir, yer açmak için silinmez. Disk sağlığı ve bölümler [38. derste](../5-hardware/38-disk-sagligi-bolum.md).

## Neyi silebilirsin?

| Yer | Karar |
| :--- | :--- |
| İndirilenler, eski kurulum dosyaları | Sana ait, bakıp silebilirsin |
| `%TEMP%`, `/tmp` | Birkaç günden eski olanlar genelde silinebilir |
| Paket önbelleği | Kendi aracıyla temizle: `sudo apt clean` |
| `C:\Windows`, `WinSxS`, `Program Files`, `/usr`, `/var/lib` | **Elle silme** |

`WinSxS` klasörü olduğundan büyük görünür, çünkü içindeki birçok dosya başka yerdeki dosyanın ikinci adıdır. Windows bileşenleri için Ayarlar > Sistem > Depolama bölümünü kullan.

> [!WARNING]
> Terminalden silinen dosya Geri Dönüşüm Kutusu'na gitmez. Aynı süzgeçle önce listele, listeyi oku, sonra sil.

## Uygulama

### 1. Küçük bir diskte dene

Bloklar iki klasör oluşturur, boyutlarına göre raporlar ve kendini temizler.

**CMD**

```bat
cd /d %TEMP%
mkdir disk-deneme\buyuk disk-deneme\kucuk
fsutil file createnew disk-deneme\buyuk\film.bin 5242880
fsutil file createnew disk-deneme\kucuk\not.bin 1048576
dir /s disk-deneme
forfiles /p disk-deneme /s /c "cmd /c if @fsize GEQ 2097152 echo @fsize @path"
rmdir /s /q disk-deneme
```

**PowerShell**

```powershell
Set-Location $env:TEMP
$kok = (New-Item -ItemType Directory disk-deneme).FullName
New-Item -ItemType Directory "$kok\buyuk", "$kok\kucuk" | Out-Null
[IO.File]::WriteAllBytes("$kok\buyuk\film.bin", (New-Object byte[] 5MB))
[IO.File]::WriteAllBytes("$kok\kucuk\not.bin", (New-Object byte[] 1MB))

Get-ChildItem $kok -Directory -Force | ForEach-Object {
  $toplam = (Get-ChildItem $_.FullName -Recurse -File -Force -ErrorAction SilentlyContinue |
    Measure-Object Length -Sum).Sum
  [pscustomobject]@{ MB = [Math]::Round($toplam / 1MB, 1); Klasor = $_.Name }
} | Sort-Object MB -Descending | Select-Object -First 10

Remove-Item $kok -Recurse
```

**Bash**

```bash
kok="$(mktemp -d)"
mkdir "$kok/buyuk" "$kok/kucuk"
head -c 5M /dev/zero > "$kok/buyuk/film.bin"
head -c 1M /dev/zero > "$kok/kucuk/not.bin"
du -h --max-depth=1 "$kok" | sort -rh | head -10
rm -r "$kok"
```

PowerShell çıktısı:

```text
 MB Klasor
 -- ------
  5 buyuk
  1 kucuk
```

`ForEach-Object { ... }`, boru hattından gelen her öğe için süslü parantez içini çalıştırır. `$_` o anki öğedir, burada sıradaki klasör.

### 2. Kendi klasörünü raporla

PowerShell bloğunda yalnızca ortadaki bölümü al ve `$kok = $HOME` yaz. Bash'te `du -xh --max-depth=1 ~ 2>/dev/null | sort -rh | head -10` çalıştır. Dakikalar sürebilir. Hiçbir şey silme, en büyük üç klasörü not et.

`-ErrorAction SilentlyContinue` ve `2>/dev/null`, okuyamadığın klasörlerin hatasını gizler. O klasörler toplama da girmez, yani sonuç eksik olabilir.

### 3. Eski dosyaları prova ile sil

**PowerShell**

```powershell
$kok = (New-Item -ItemType Directory "$env:TEMP\temizlik-deneme").FullName
Set-Content "$kok\eski.tmp", "$kok\yeni.tmp" 'deneme'
(Get-Item "$kok\eski.tmp").LastWriteTime = (Get-Date).AddDays(-10)

$sinir = (Get-Date).AddDays(-7)
$adaylar = Get-ChildItem $kok -File | Where-Object LastWriteTime -lt $sinir
$adaylar | Select-Object Name, Length, LastWriteTime
$adaylar | Remove-Item -WhatIf
$adaylar | Remove-Item
Get-ChildItem $kok -Name

Remove-Item $kok -Recurse
```

**Bash**

```bash
kok="$(mktemp -d)"
touch "$kok/yeni.tmp"
touch -d '10 days ago' "$kok/eski.tmp"
find "$kok" -type f -mtime +7 -print
find "$kok" -type f -mtime +7 -delete
ls "$kok"
rm -r "$kok"
```

Sonda yalnızca `yeni.tmp` kalır. CMD'de eski dosyaları `forfiles /p "%TEMP%" /s /d -7 /c "cmd /c echo @path"` listeler.

`find` süzgeçleri soldan sağa uygular. `-delete` başa yazılırsa süzgece bakmadan **her şeyi siler**. Onu hep en sona koy.

## Hız kazandıran kullanım

- Diskler ve boş yüzde: `Get-Volume | Where-Object Size | Select-Object DriveLetter, @{n='Bos%';e={[int](100*$_.SizeRemaining/$_.Size)}}`
- Sistem günlüğünün kapladığı yer, Linux: `journalctl --disk-usage`
- En büyük 10 dosya için: [Dosya ve klasör rehberi](../../reference/files.md)

## Sık karşılaşılan sorunlar

- **`df` dolu diyor, `du` küçük gösteriyor:** Silinmiş ama hâlâ bir programın açık tuttuğu dosya olabilir. `sudo lsof +L1` ile bul, programı yeniden başlat.
- **Yer var ama "No space left on device" çıkıyor:** Dosya kaydı (inode) bitmiş olabilir. `df -i` ile bak. Çok sayıda küçük dosya buna yol açar.
- **Geçici dosya silinmiyor:** Bir program kullanıyordur. Atla, zorlama.
- **CMD'de `forfiles` / `if @fsize GEQ` 2 GiB üstü dosyalarda yanlış sonuç veriyor:** CMD sayısal karşılaştırması 32 bit işaretli tam sayı (en fazla ~2 GiB) ile sınırlıdır; büyük dosyalar için PowerShell `Where-Object Length -gt ...` kullan.

## Kendini dene

1. İndirilenler klasöründe 90 günden eski dosyaları boyutuyla listele, silme.
2. Aynı ölçümü iki gün üst üste yap. Hangi klasör büyüdü?

## Betik görevin

İki ayrı betik yaz. Biri yalnızca okur, diğeri siler. Böylece raporu güvenle paylaşabilirsin.

- **Görev 1:** Verilen klasördeki en büyük dosyaları raporla. **Dosya:** `scripts/system/large-files.ps1` ve `.sh`
- **Görev 2:** Belirli günden eski geçici dosyaları temizle. **Dosya:** `scripts/system/temp-cleanup.ps1` ve `.sh`
- **Gereksinimler:** Rapor; klasör ve adet alır. Temizlik; gün sayısı alır, prova modu vardır, silmeden önce adet ve toplam boyutu gösterip onay ister. Kullanımdaki dosyayı atlar ve sonunda sayar.
- **Bitti sayılması için:**
  1. Olmayan klasörde anlaşılır hata ve sıfırdan farklı çıkış kodu verir.
  2. Prova çalıştırmasından sonra hiçbir dosya eksilmez.
  3. Onaya "hayır" denince hiçbir şey silinmez.
  4. Boşluklu dosya adları doğru işlenir.

<details>
<summary>İpuçları</summary>

- PowerShell: `Get-ChildItem`, `Sort-Object`, `SupportsShouldProcess`, `Measure-Object`, `try` / `catch`.
- Bash: `find -printf`, `sort -n`, `numfmt --to=iec`, boşluklu adlar için `-print0`.
- Sıra: Aday listesini bir kez oluştur. Gösterme, sayma ve silme aynı listeyi kullansın.
- Temizliği önce kendi oluşturduğun klasörde dene. Kök klasör boş veya `/` ise betik en başta dursun.

</details>

Kendi denemeni tamamladıktan sonra Görev 1'in depodaki hazır sürümüyle karşılaştırabilirsin: [large-files](../../scripts/system/large-files.md).

Görev 2'nin hazır sürümü: [temp-cleanup](../../scripts/system/temp-cleanup.md).

---

- **Önceki:** [Sistem bilgisi ve sağlık](17-sistem-sagligi.md)
- **Sonraki:** [Program kurma ve güncelleme](19-paket-yonetimi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
