---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 03. Dosya oluşturma, kopyalama, silme

Bu dersin sonunda dosya ve klasör oluşturacak, kopyalayacak, taşıyacak, bağ kuracak ve silmeden önce neyin silineceğini göreceksin.

> [!WARNING]
> Terminalden silinen dosya Geri Dönüşüm Kutusu'na gitmez. Bu derste yalnızca açtığın deneme klasöründe çalış.

## Neden önemli?

Ödevinin son hâlini yedeklemek isterken iki dosya adını ters yazdın. Eski yedek, yeni ödevin üstüne yazıldı. Terminal çoğu zaman soru sormaz ve "geri al" düğmesi yoktur. Hızlı çalışmak için önce güvenli çalışmayı öğrenmek gerekir.

## İşlemlerin mantığı

| İşlem | Eski dosya | Sonuç |
| :--- | :--- | :--- |
| Kopyalama | Yerinde kalır | İki ayrı dosya olur, birini değiştirmek ötekini etkilemez |
| Taşıma | Eski yerinden kalkar | Aynı dosya yeni klasörde durur |
| Yeniden adlandırma | Eski adı kalkar | Aynı klasörde yeni adla durur |
| Silme | Kalkar | Güvenilir dönüş yolu yalnız yedektir |

Yeniden adlandırma aslında aynı klasör içinde taşımadır. Bu yüzden Bash'te ikisini de `mv` yapar. Sıra hep aynıdır: **önce kaynak, sonra hedef.** `copy a.txt b.txt`, "a'yı b adıyla kopyala" demektir.

Hedef var olan bir klasörse dosya onun içine girer. `mv not.txt arsiv` yazdığında `arsiv` klasörü yoksa dosyanın yeni adı `arsiv` olur.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Klasör oluştur | `mkdir arsiv` | `New-Item -ItemType Directory arsiv` | `mkdir arsiv` |
| Boş dosya oluştur | `type nul > bos.txt` | `New-Item bos.txt` | `touch bos.txt` |
| Dosyaya yaz | `echo merhaba> not.txt` | `Set-Content not.txt 'merhaba'` | `echo merhaba > not.txt` |
| Sonuna ekle | `echo ikinci>> not.txt` | `Add-Content not.txt 'ikinci'` | `echo ikinci >> not.txt` |
| Oku | `type not.txt` | `Get-Content not.txt` | `cat not.txt` |
| Kopyala | `copy not.txt yedek.txt` | `Copy-Item not.txt yedek.txt` | `cp not.txt yedek.txt` |
| Klasörü kopyala | `xcopy arsiv arsiv2 /e /i` | `Copy-Item arsiv arsiv2 -Recurse` | `cp -r arsiv arsiv2` |
| Taşı | `move not.txt arsiv` | `Move-Item not.txt arsiv` | `mv not.txt arsiv/` |
| Yeniden adlandır | `ren yedek.txt eski.txt` | `Rename-Item yedek.txt eski.txt` | `mv yedek.txt eski.txt` |
| Dosya sil | `del eski.txt` | `Remove-Item eski.txt` | `rm eski.txt` |
| Boş klasör sil | `rmdir arsiv` | `Remove-Item arsiv` | `rmdir arsiv` |
| Dolu klasör sil | `rmdir /s arsiv2` | `Remove-Item arsiv2 -Recurse` | `rm -r arsiv2` |

`Copy-Item` ile klasör kopyalarken `-Recurse` yazmazsan içi boş bir klasör oluşur ve uyarı gelmez.

## Üzerine yazma tehlikesi

`>` dosyanın eski içeriğini siler, `>>` sonuna ekler. Tek işaret farkı bütün içeriği götürebilir. Hedefte aynı adlı dosya varsa kabuklar farklı davranır:

| Hedef varsa | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Kopyalama | Elle yazınca sorar, `.bat` içinde sormaz | Sormadan yazar | Sormadan yazar |
| Taşıma | Elle yazınca sorar, `.bat` içinde sormaz | Hata verir, yazmaz | Sormadan yazar |
| Sordurmak için | `copy /-y`, `move /-y` | `Copy-Item -Confirm` | `cp -i`, `mv -i` |

`Copy-Item -Confirm` hedef yokken de sorar. Önce `Test-Path yedek.txt` yaz: `True` çıkarsa o adda bir öğe zaten vardır.

## Joker: birden çok dosya

**Joker**, dosya adı kalıbıdır. `*` herhangi bir metnin, `?` tek bir karakterin yerine geçer:

| Kalıp | Uyan | Uymayan |
| :--- | :--- | :--- |
| `*.txt` | `not.txt`, `yedek.txt` | `resim.png` |
| `not?.txt` | `not1.txt`, `not2.txt` | `not10.txt` |

Bash'te kalıbı komut değil kabuk açar, `rm` hazır dosya listesini alır. Araya boşluk kaçarsa sonuç ağırdır: `rm * .txt`, "klasördeki bütün dosyaları, bir de `.txt` adlı dosyayı sil" demektir.

## Önce prova

Prova, değişiklik yapmadan ne olacağını görmektir. Silmeden önce üç adım izle: nerede olduğuna bak, aynı kalıbı listele, sorarak sil.

- **CMD:** `dir *.txt`, sonra `del /p *.txt`. `/p` her dosyada sorar.
- **PowerShell:** `Remove-Item *.txt -WhatIf` yalnız ne yapacağını yazar, `Copy-Item` ve `Move-Item` ile de çalışır. Sonra `-Confirm` ile her dosyada sordur.
- **Bash:** `ls *.txt`, sonra `rm -i *.txt`. `-i` her dosyada sorar.

## Uygulama

Geçici klasörde iki dosya oluştur, birini taşı, sonra hepsini sil. `%TEMP%`, `$env:TEMP` ve `/tmp`, sistemin geçici dosyalar için ayırdığı klasörü gösterir. Sorulan her soruda dosya adını oku, sonra kabuğun gösterdiği "evet" harfini yaz (`Y` ya da Türkçe Windows'ta `E`). Bash harf göstermez, `y` yaz.

**CMD**

```bat
cd /d %TEMP%
mkdir ders03
cd ders03
echo merhaba> not.txt
echo ikinci satir>> not.txt
copy not.txt yedek.txt
mkdir arsiv
move yedek.txt arsiv
type not.txt
dir *.txt
del /p *.txt
cd ..
rmdir /s ders03
```

**PowerShell**

```powershell
Set-Location $env:TEMP
New-Item -ItemType Directory ders03
Set-Location ders03
Set-Content not.txt 'merhaba'
Add-Content not.txt 'ikinci satir'
Copy-Item not.txt yedek.txt
New-Item -ItemType Directory arsiv
Move-Item yedek.txt arsiv
Get-Content not.txt
Remove-Item *.txt -WhatIf
Remove-Item *.txt -Confirm
Set-Location ..
Remove-Item ders03 -Recurse
```

`-WhatIf` satırı dosyayı silmez, yalnız aşağıdakini yazar. `arsiv` içindeki `yedek.txt` burada yok, çünkü `*.txt` alt klasörlere bakmaz.

```text
What if: Performing the operation "Remove File" on target "C:\Users\ali\AppData\Local\Temp\ders03\not.txt".
```

**Bash**

```bash
cd /tmp
mkdir ders03
cd ders03
echo merhaba > not.txt
echo "ikinci satir" >> not.txt
cp not.txt yedek.txt
mkdir arsiv
mv yedek.txt arsiv/
cat not.txt
ls *.txt
rm -i *.txt
cd ..
rm -r ders03
```

Son satır klasörü içindekilerle siler. Yazmadan önce adını ve bulunduğun yeri bir kez daha oku. `cat` ve `ls` satırlarının çıktısı:

```text
merhaba
ikinci satir
not.txt
```

## Bağ: kopyalamadan ikinci ad

Bazen aynı dosyaya iki yerden ulaşmak istersin. Kopya alırsan iki ayrı dosyan olur, birini düzeltince öteki eski kalır. **Bağ** kopya çıkarmaz, var olan dosyaya ikinci bir yol açar:

```text
kopya          not.txt --> veri 1      kopya.txt   --> veri 2
sabit bağ      not.txt --> veri 1 <--  ikinci.txt
sembolik bağ   not.txt --> veri 1      kisayol.txt --> "not.txt" adı
```

| | Sabit bağ | Sembolik bağ |
| :--- | :--- | :--- |
| Neyi gösterir? | Verinin kendisini | Bir yolu, yani adı |
| Asıl ad silinirse | Veri durur, öteki addan açılır | Bağ kırılır, açılmaz |
| Klasöre olur mu? | Hayır | Evet |
| Başka diske olur mu? | Hayır | Evet |
| CMD | `mklink /h ikinci.txt not.txt` | `mklink kisayol.txt not.txt` (klasör için `mklink /d`) |
| PowerShell | `New-Item -ItemType HardLink ikinci.txt -Target not.txt` | `New-Item -ItemType SymbolicLink kisayol.txt -Target not.txt` |
| Bash | `ln not.txt ikinci.txt` | `ln -s not.txt kisayol.txt` |

Sıraya dikkat: Bash'te önce var olan dosya, Windows'ta önce **yeni** ad yazılır. Windows'ta sembolik bağ yönetici terminali ister. Geliştirici Modu açıksa `mklink` ve PowerShell 7 normal terminalde de yapar. Sabit bağ ikisini de istemez. Git Bash'te `ln -s` varsayılan olarak sembolik bağ yerine dosyanın kopyasını oluşturur; gerçek sembolik bağ için WSL kullan veya `MSYS=winsymlinks:nativestrict` ayarla.

Bir adla yaz, öteki adla oku. Asıl adı silince ne olur?

**CMD**

```bat
mkdir "%TEMP%\ders03bag"
cd /d "%TEMP%\ders03bag"
echo merhaba> not.txt
mklink /h ikinci.txt not.txt
echo ek>> ikinci.txt
type not.txt
del not.txt
type ikinci.txt
cd ..
rmdir /s /q ders03bag
```

`rmdir /s /q` komutundaki `/q` (sessiz) onay sormadan siler; yalnızca kendi deneme klasöründe kullan.

**PowerShell**

```powershell
Set-Location (New-Item -ItemType Directory "$env:TEMP\ders03bag")
Set-Content not.txt 'merhaba'
New-Item -ItemType HardLink ikinci.txt -Target not.txt
Add-Content ikinci.txt 'ek'
Get-Content not.txt
Remove-Item not.txt
Get-Content ikinci.txt
Set-Location ..
Remove-Item ders03bag -Recurse
```

**Bash**

```bash
mkdir /tmp/ders03bag
cd /tmp/ders03bag
echo merhaba > not.txt
ln not.txt ikinci.txt
ln -s not.txt kisayol.txt
echo ek >> ikinci.txt
ls -l
rm not.txt
cat ikinci.txt
cat kisayol.txt 2>&1
cd ..
rm -r ders03bag
```

İki okumada da `merhaba` ve `ek` görürsün: tek veri, iki ad. Bash'te `ls -l` sembolik bağı `kisayol.txt -> not.txt` diye gösterir. `not.txt` silinince `cat kisayol.txt` "No such file or directory" der. `2>&1`, hata iletisini de ekrana olağan çıktı gibi yazdırır, 6. derste göreceksin.

Sabit bağ yedek değildir. Dosyanın içi bozulursa iki adda da bozuk görünür.

## Hız kazandıran kullanım

- Bash'te `cp not.txt{,.bak}` hızlı yedek alır, `cp not.txt not.txt.bak` ile aynıdır.
- İç içe klasörleri tek seferde aç: Bash'te `mkdir -p proje/belge/taslak`, Windows'ta `mkdir proje\belge\taslak`.
- CMD'de `ren *.txt *.md` bütün uzantıları değiştirir.
- Bash'te `rm -I *.log` üçten çok dosyada yalnız bir kez sorar.

## Sık karşılaşılan sorunlar

- **Dosya kullanımda:** Dosyayı açan programı kapat. Silmek istediğin klasörün içindeysen önce `cd ..` ile çık.
- **`rm: cannot remove 'arsiv': Is a directory`:** Klasör için `rm -r` gerekir. Boşsa `rmdir` daha güvenlidir, dolu klasöre dokunmaz.
- **PowerShell silerken soru soruyor:** Klasör dolu ve `-Recurse` yazmamışsın. Hemen onaylama, önce içine bak.
- **Dosya adı `not.txt.txt` oldu:** Gezgin uzantıları gizliyordur. Gerçek adı `dir` gösterir.
- **Yanlış dosyayı sildim:** O diske yeni bir şey yazma, yedeğe ya da bulut geçmişine bak. Yedeklemeyi [21. derste](../3-sysadmin/21-yedekleme.md) kuracaksın.

## Kendini dene

1. Üç dosya oluştur, birini alt klasöre taşı, kalanları prova ederek sil.
2. `>` ile `>>` farkını aynı dosyada göster.
3. Var olan bir dosyanın üstüne kopyalamayı açabildiğin her kabukta dene. Hangisi uyardı?
4. Bir dosyanın hem kopyasını hem sabit bağını oluştur, aslına satır ekle. Hangisi değişti, neden?

---

- **Önceki:** [Klasörlerde yön bulma](02-yon-bulma.md)
- **Sonraki:** [Komut yapısı ve yardım alma](04-yardim-alma.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
