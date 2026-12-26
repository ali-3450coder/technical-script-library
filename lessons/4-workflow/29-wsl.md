---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 29. WSL ile iki dünyayı birleştirme

Bu dersin sonunda Windows içinde Linux komutları çalıştıracak, iki taraf arasında dosya taşıyacak ve satır sonu hatasını tanıyıp düzelteceksin.

## Neden önemli?

İnternette bulduğun Linux betiğini Windows'ta düzenledin, çalıştırınca `$'\r': command not found` yazdı. Betikte gözle görünen bir hata yok. Sorun, iki sistemin satır sonunu farklı yazması.

## Konu

WSL (Windows Subsystem for Linux), Windows içinde gerçek bir Linux ortamı çalıştırır. Kurduğun Linux'a **dağıtım** denir. İkinci bir bilgisayar gerekmez.

### Kurulum

```powershell
# Yönetici gerekir, sistemi değiştirir
wsl --install -d Ubuntu
```

Geri alma: dağıtımı kaldırmak için önce `wsl --export Ubuntu yedek.tar` ile yedek al, sonra `wsl --unregister Ubuntu` çalıştır.

Bilgisayar yeniden başlatma isteyebilir. İlk açılışta Linux için ayrı bir kullanıcı adı ve parola belirlersin. Sonra `wsl -l -v` ile durumu gör:

```text
  NAME      STATE           VERSION
* Ubuntu    Stopped         2
```

Yıldız varsayılan dağıtımı gösterir. `Stopped` hata değildir, komut verince kendiliğinden başlar.

> [!WARNING]
> `wsl --unregister Ubuntu` dağıtımı içindeki bütün dosyalarla siler ve geri alınmaz. Kurulumu kaldırmadan önce `wsl --export Ubuntu yedek.tar` ile yedek al.

### Dosya yolları

Aynı dosyanın iki tarafta iki adresi vardır:

| Dosya nerede? | Windows'tan | Linux'tan |
| :--- | :--- | :--- |
| Windows diski | `C:\Users\ali\not.txt` | `/mnt/c/Users/ali/not.txt` |
| Linux diski | `\\wsl.localhost\Ubuntu\home\ali\not.txt` | `/home/ali/not.txt` |

Eski Windows sürümlerinde ikinci adres `\\wsl$\Ubuntu` ile başlar.

Dosyayı en çok hangi tarafın araçları kullanıyorsa orada tut. `/mnt/c` altında çok sayıda küçük dosyayla çalışmak yavaştır.

### Satır sonları

Windows satırı iki karakterle bitirir: CR ve LF (`\r\n`). Linux yalnız LF (`\n`) kullanır. Bash fazladan kalan `\r` işaretini komutun parçası sanır.

## Komutlar

CMD ile PowerShell'de `wsl` aynı çalışır. Bash sütunu WSL içindir.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Dağıtımları listele | `wsl -l -v` | `wsl -l -v` | `wsl.exe -l -v` |
| Karşı tarafa geç | `wsl` | `wsl` | `powershell.exe` |
| Tek komut çalıştır | `wsl -e uname -r` | `wsl -e uname -r` | `cmd.exe /c ver` |
| Belirli dağıtımda çalıştır | `wsl -d Ubuntu -e uname -r` | `wsl -d Ubuntu -e uname -r` | `wsl.exe -d Ubuntu -e uname -r` |
| Yolu çevir | `wsl -e wslpath "C:/Windows"` | `wsl -e wslpath 'C:/Windows'` | `wslpath 'C:\Windows'` |
| Linux yolunu Windows'a çevir | `wsl -e wslpath -w /tmp` | `wsl -e wslpath -w /tmp` | `wslpath -w /tmp` |
| Klasörü Gezgin'de aç | `explorer .` | `explorer .` | `explorer.exe .` |
| WSL'i kapat | `wsl --shutdown` | `wsl --shutdown` | `wsl.exe --shutdown` |

`wsl -e komut` komutu olduğu gibi çalıştırır. `-e` yazmazsan satır önce Linux kabuğundan geçer ve `$`, `*`, `\` gibi işaretler orada bir kez daha yorumlanır. `-e` kullanınca `|` ve `>` işaretlerini hangi tarafın işlediği de nettir: Windows.

`wsl --shutdown` bütün dağıtımları kapatır. Açık Linux işlerini önce kaydet.

## Uygulama

Betiği Windows'ta oluştur, Linux'ta işle, hatayı gör ve düzelt.

**CMD**

```bat
cd /d %TEMP%
mkdir wsl-deneme
cd wsl-deneme
echo cd /tmp> selam.sh
echo echo merhaba>> selam.sh
wsl -e bash selam.sh
wsl -e sed -i "s/\r$//" selam.sh
wsl -e bash selam.sh
cd ..
ping -n 4 127.0.0.1 > nul
rmdir /s /q wsl-deneme
```

**PowerShell**

```powershell
Set-Location $env:TEMP
New-Item -ItemType Directory -Force wsl-deneme | Out-Null
Set-Location wsl-deneme
Set-Content selam.sh 'cd /tmp', 'echo merhaba'
wsl -e bash selam.sh
wsl -e sed -i 's/\r$//' selam.sh
wsl -e bash selam.sh
Set-Location ..
Start-Sleep 3
Remove-Item wsl-deneme -Recurse
```

**Bash**

WSL penceresinde aynı sorunu kendin üret ve gizli karakteri gör:

```bash
d=$(mktemp -d) && cd "$d"
printf 'cd /tmp\r\necho merhaba\r\n' > selam.sh
bash selam.sh
cat -A selam.sh
sed -i 's/\r$//' selam.sh
cat -A selam.sh
bash selam.sh
wslpath -w "$d"
cd / && rm -rf "$d"
```

Windows bloklarının sonundaki üç saniyelik bekleme, WSL'in klasörü bırakması içindir. Silme yine "dosya kullanılıyor" derse birkaç saniye sonra tekrar dene.

İlk çalıştırmada hata beklenir:

```text
selam.sh: line 1: cd: $'/tmp\r': No such file or directory
```

`cat -A` satır sonundaki `\r` işaretini `^M` diye gösterir:

```text
cd /tmp^M$
echo merhaba^M$
```

`sed` sonrasında `^M` kaybolur ve betik yalnız `merhaba` yazar. Dikkat et: hatalı betik de `merhaba` yazıp başarılı kodla bitti, oysa yanlış klasördeydi.

### Kalıcı çözüm

Her seferinde düzeltmek yerine kuralı depoya yaz. Bu depodaki [.gitattributes](../../.gitattributes) dosyası şunu söyler:

```text
*.ps1 text eol=crlf
*.sh text eol=lf
```

Git böylece `.sh` dosyasını Windows'ta da LF ile çıkarır. Düzenleyicinde de satır sonunu LF seçebilirsin. VS Code bunu sağ alt köşede gösterir.

`sed` düzeltmesini resim ya da zip gibi dosyalarda kullanma, içeriği bozar.

## Hız kazandıran kullanım

- `ipconfig.exe | grep IPv4` Windows komutunun çıktısını Linux aracıyla süzer.
- `wsl -e ls -la` bulunduğun Windows klasörünü Linux aracıyla listeler. WSL aynı klasörde başlar.
- `cat not.txt | clip.exe` metni Windows panosuna kopyalar. Türkçe harfler bozulabilir, sonucu kontrol et.

## Sık karşılaşılan sorunlar

- **`$'\r': command not found` ya da `bash\r: No such file`:** Dosya CRLF ile kaydedilmiş. `sed -i 's/\r$//' dosya.sh` çalıştır.
- **`sed` CRLF'yi düzeltmiyor ya da satır sonundaki `r` harfini siliyor:** `wsl sed` yazmışsın. `-e` ekle, yoksa Linux kabuğu ters bölüyü yutar.
- **`UNC paths are not supported`:** Linux klasöründeyken `cmd.exe` çağırdın. Komut yine çalışır ama klasör Windows olur. Önce `cd /mnt/c` yap.
- **`wsl` çıktısı PowerShell'de aralıklı harflerle geliyor:** `wsl.exe` kendi iletilerini UTF-16 yazar. Süzmeden önce `$env:WSL_UTF8 = 1` ayarla.
- **Kurulum sanallaştırma hatası veriyor:** BIOS ya da UEFI ayarlarında sanallaştırma kapalı olabilir.

## Küçük görev

Windows'ta üç satırlık bir `isimler.txt` oluştur. Linux tarafındaki `sort` ile sırala ve sonucu Windows'ta `sirali.txt` olarak aç. Son dosyanın satır sonlarının CRLF mi LF mi olduğunu kanıtla.

## Kendini dene

1. Kendi `Documents` klasörünün Linux yolunu önce tahmin et, sonra `wslpath` ile doğrula.
2. PowerShell'de `wsl echo '$HOME'` ile `wsl -e echo '$HOME'` sonuçlarını karşılaştır. Fark nereden geliyor?
3. Aynı dosyayı hem CRLF hem LF ile kaydet ve boyutlarını karşılaştır. Fark neden satır sayısı kadar?

---

- **Önceki:** [JSON ve web servisleri](28-json-api.md)
- **Sonraki:** [Betikleri test etme ve CI](30-test-ci.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
