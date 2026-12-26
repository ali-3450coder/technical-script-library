---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 21. Yedekleme ve geri yükleme

Bu dersin sonunda bir klasörü yedekleyecek, yedeği başka yere geri yükleyecek ve ikisinin aynı olduğunu kanıtlayacaksın.

## Neden önemli?

Disk bozulur, dosya yanlışlıkla silinir, fidye yazılımı her şeyi şifreler. Yedeğin işe yaramadığını o gün öğrenmek istemezsin. Geri yüklemeyi denemediğin yedek, yalnızca bir umuttur.

## 3-2-1 kuralı

- Verinin **3** kopyası olsun: aslı ve iki yedek.
- **2** farklı ortamda dursun: örneğin iç disk ve harici disk.
- **1** tanesi başka yerde olsun: bulut veya başka bir bina.

Harici diski iş bitince çıkar. Sürekli bağlı duran yedek, fidye yazılımından bilgisayarla birlikte etkilenir.

## Arşiv mi, eşitleme mi?

| | Arşiv | Eşitleme |
| :--- | :--- | :--- |
| Sonuç | Tek dosya, o günün fotoğrafı | Kaynağın klasör hâlinde kopyası |
| İkinci çalıştırma | Yeni dosya oluşturur | Yalnızca değişenleri kopyalar |
| Silinen dosya | Eski arşivde durur | Aynalama açıksa yedekten de silinir |

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Arşivle | `tar -a -cf yedek.zip kaynak` | `Compress-Archive kaynak yedek.zip` | `tar -czf yedek.tar.gz kaynak` |
| Arşivi listele | `tar -tf yedek.zip` | `tar -tf yedek.zip` | `tar -tzf yedek.tar.gz` |
| Eşitlemenin provası | `robocopy kaynak hedef /e /l` | `robocopy kaynak hedef /e /l` | `rsync -a --dry-run -v kaynak/ hedef/` |
| Eşitle | `robocopy kaynak hedef /e` | `robocopy kaynak hedef /e` | `rsync -a kaynak/ hedef/` |
| Aynala, **hedeften siler** | `robocopy kaynak hedef /mir` | `robocopy kaynak hedef /mir` | `rsync -a --delete kaynak/ hedef/` |

`rsync` yolunda sondaki `/` önemlidir. `kaynak/` klasörün içindekileri, `kaynak` klasörün kendisini kopyalar.

> [!WARNING]
> `robocopy /mir` ve `rsync --delete`, hedefte olup kaynakta olmayan **her şeyi siler**. Hedefi yanlış yazarsan o klasördeki dosyalarını kaybedersin. Kaynak klasör boşsa yedeği de boşaltır. İkisini de önce `/l` veya `--dry-run` ile çalıştır.

## robocopy çıkış kodları

Çoğu programda 0 dışındaki kod hatadır. `robocopy` farklıdır: **0 ile 7 arası başarı, 8 ve üstü hatadır.**

| Kod | Anlamı |
| :--- | :--- |
| 0 | Kopyalanacak bir şey yoktu |
| 1 | Dosyalar kopyalandı |
| 2 | Hedefte fazladan dosya var |
| 4 | Uyuşmayan dosya veya klasör var, listeye bak |
| 8 | Bazı dosyalar kopyalanamadı |
| 16 | Ciddi hata, örneğin kaynak yok |

Kodlar toplanır: 3, hem kopyalama yapıldı hem fazladan dosya var demektir. Denetimi CMD'de `if errorlevel 8`, PowerShell'de `if ($LASTEXITCODE -ge 8)` ile yap.

## Uygulama

### 1. Aynalama tehlikesini provada gör

Hedefte, kaynakta olmayan bir `fazla.txt` var. Bloklar yalnızca prova yapar.

**CMD**

```bat
cd /d %TEMP%
mkdir yedek-prova\kaynak yedek-prova\hedef
cd yedek-prova
echo a> kaynak\a.txt
echo b> hedef\fazla.txt
robocopy kaynak hedef /mir /l /njh /njs /ndl /ns
echo Kod: %errorlevel%
dir /b hedef
cd ..
rmdir /s /q yedek-prova
```

**Bash**

```bash
d="$(mktemp -d)"
(
  cd "$d"
  mkdir kaynak hedef
  echo a > kaynak/a.txt
  echo b > hedef/fazla.txt
  rsync -a --delete --dry-run -v kaynak/ hedef/
  ls hedef
)
rm -r "$d"
```

`robocopy` çıktısında `*EXTRA File`, `rsync` çıktısında `deleting` satırı silinecek dosyadır. `rsync` çıktısının ilgili satırları:

```text
deleting fazla.txt
a.txt

fazla.txt
```

Son satır `ls hedef` sonucudur, yani dosya hâlâ yerinde. Gerçek komutu yalnızca bu listeyi okuyunca çalıştır.

### 2. Yedekle, geri yükle, karşılaştır

Geri yüklemeyi asla aslının üstüne yapma. Ayrı bir klasöre aç, karşılaştır.

**CMD**

```bat
cd /d %TEMP%
mkdir yedek-deneme\kaynak\alt
cd yedek-deneme
echo rapor> kaynak\rapor.txt
echo not> kaynak\alt\not.txt
robocopy kaynak yedek /e /r:2 /w:5 /njh /njs /ndl
if errorlevel 8 echo Yedek alinamadi
robocopy yedek geri /e /r:2 /w:5 /njh /njs /ndl
fc /b kaynak\rapor.txt geri\rapor.txt
fc /b kaynak\alt\not.txt geri\alt\not.txt
cd ..
rmdir /s /q yedek-deneme
```

**PowerShell**

Önce klasördeki dosyaların SHA-256 özetini çıkaran yardımcı fonksiyonu tanımla:

```powershell
function Get-Ozet($yol) {
  $kok = (Get-Item $yol).FullName
  Get-ChildItem $kok -Recurse -File -Force | ForEach-Object {
    (Get-FileHash -LiteralPath $_.FullName).Hash + ' ' + $_.FullName.Substring($kok.Length)
  }
}
```

Ardından aynı oturumda yedeği al, ayrı klasöre aç ve özetleri karşılaştır:

```powershell
Set-Location $env:TEMP
New-Item -ItemType Directory yedek-deneme\kaynak\alt | Out-Null
Set-Location yedek-deneme
Set-Content kaynak\rapor.txt 'rapor'
Set-Content kaynak\alt\not.txt 'not'
Compress-Archive kaynak yedek.zip
Expand-Archive yedek.zip geri
$fark = Compare-Object (Get-Ozet kaynak) (Get-Ozet geri\kaynak)
if ($fark) { $fark } else { 'Aynı: yedek geri yüklenebiliyor.' }
Set-Location ..
Remove-Item yedek-deneme -Recurse
```

**Bash**

```bash
d="$(mktemp -d)"
(
  cd "$d"
  mkdir -p kaynak/alt geri
  echo rapor > kaynak/rapor.txt
  echo not > kaynak/alt/not.txt
  tar -czf yedek.tar.gz kaynak
  tar -xzf yedek.tar.gz -C geri
  diff -r kaynak geri/kaynak && echo 'Aynı: yedek geri yüklenebiliyor.'
)
rm -r "$d"
```

Karşılaştırma dosya adına veya boyutuna değil içeriğe bakar. `Get-FileHash` 16. derste gördüğün özettir. Bir dosyayı elle değiştirip karşılaştırmayı yinele, farkı yakaladığını gör.

## Hız kazandıran kullanım

- Tarihli ad: PowerShell'de `Compress-Archive kaynak "yedek-$(Get-Date -Format yyyy-MM-dd).zip"`, Bash'te `tar -czf "yedek-$(date +%F).tar.gz" kaynak`
- İçeriğe bakarak eşitleme provası: `rsync -aci --delete --dry-run kaynak/ hedef/`. Çıktıda dosya satırı yoksa içerikler aynıdır.

## Sık karşılaşılan sorunlar

- **`robocopy` kilitlenmiş gibi duruyor:** Varsayılan olarak açılamayan dosyayı bir milyon kez dener. `/r:2 /w:5` ekle.
- **`robocopy "D:\Veri\" E:\Yedek` bozuluyor:** Kapanış tırnağından önceki `\` tırnağı bozar. `"D:\Veri"` yaz.
- **`Compress-Archive` dosya atladı:** Gizli dosyaları almaz ve 2 GB üstü dosyada çalışmaz. Büyük klasörde `robocopy` veya `tar` kullan.
- **Linux sahiplik ve izinleri kayboldu:** exFAT ve NTFS disk bunları saklamaz. Arşivi `tar` ile al.
- **`rsync` yok:** `sudo apt install rsync`

## Kendini dene

1. `robocopy` komutunu değişiklik yapmadan ikinci kez çalıştır. Çıkış kodu kaç oldu?
2. Kendi belgelerini harici diske yedekle, üç dosyayı ayrı klasöre geri yükleyip aç.

## Betik görevin

- **Görev:** Bir klasörü tarihli arşive al ve geri yükleyerek doğrula.
- **Dosya:** `scripts/system/verified-backup.ps1` ve `.sh`
- **Gereksinimler:** Kaynak ve hedef parametredir. Prova modu ne yapacağını yazar. Var olan arşivin üstüne yazmaz. Yedeği geçici klasöre açıp içerikle karşılaştırır. Eski yedekleri silmez.
- **Bitti sayılması için:**
  1. Sağlam yedekte dosya sayısını ve "doğrulandı" sonucunu yazar, 0 ile çıkar.
  2. Bozduğun bir arşivde sıfırdan farklı kodla çıkar.
  3. Hedef klasör kaynağın içindeyse başlamadan durur.
  4. Hata olsa bile geçici klasör kalmaz.

<details>
<summary>İpuçları</summary>

- PowerShell: `Compress-Archive`, `Expand-Archive`, `Get-FileHash`, `Compare-Object`, `try` / `finally`.
- Bash: `tar`, `mktemp -d`, `sha256sum`, `diff -r`, `trap`.
- Temizlik: PowerShell'de `finally { ... }` bloğu, `try` hatayla bitse de çalışır. Bash'te `trap 'rm -rf -- "$gecici"' EXIT`, betik biterken tırnak içindeki komutu çalıştırır. `trap` satırını `mktemp -d` satırının hemen altına yaz. Ayrıntısı 49. derste.
- Sıra: Girdileri denetle, arşivle, aç, karşılaştır, temizle, sonucu bildir.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [verified-backup](../../scripts/system/verified-backup.md).

---

- **Önceki:** [Ağ teşhisi](20-ag-teshisi.md)
- **Sonraki:** [Zamanlanmış görevler](22-zamanlanmis-gorev.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
