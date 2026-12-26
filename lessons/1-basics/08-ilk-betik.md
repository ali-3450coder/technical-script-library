---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 08. İlk betiğin

Bu dersin sonunda komutları bir dosyaya yazıp üç kabukta da betik olarak çalıştıracak, betiğin başarılı bitip bitmediğini okuyacaksın.

## Neden önemli?

Her sabah aynı dört komutu yazıyorsan bir gün birini unutursun. Komutları dosyaya kaydedersen sırayı bilgisayar hatırlar. **Betik**, sırayla çalışan komutları taşıyan düz metin dosyasıdır.

## Betiğin parçaları

| Parça | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Dosya uzantısı | `.bat` | `.ps1` | `.sh` |
| İlk satır | `@echo off` | Gerekmez | `#!/usr/bin/env bash` |
| Açıklama satırı | `rem açıklama` | `# açıklama` | `# açıklama` |
| Çalıştırma izni | Gerekmez | Çalıştırma ilkesi (`ExecutionPolicy`) izin vermeli | `chmod +x merhaba.sh` |
| Çalıştır | `.\merhaba.bat` | `.\merhaba.ps1` | `./merhaba.sh` |
| Çıkış kodu ver | `exit /b 0` | `exit 0` | `exit 0` |
| Son kodu oku | `echo %ERRORLEVEL%` | `$LASTEXITCODE` | `echo $?` |

- **`@echo off`:** CMD normalde her komutu çalıştırmadan önce ekrana yazar. Bu satır onu susturur.
- **Shebang:** `#!` ile başlayan ilk satırdır. Linux'a dosyayı hangi programın çalıştıracağını söyler.
- **Açıklama satırı:** Çalışmaz, okuyana bilgi verir. Komutun ne yaptığını değil, neden orada olduğunu yaz.
- **`.\` ve `./`:** "Bu klasördeki dosya" demektir. PowerShell ve Bash bulunduğun klasöre kendiliğinden bakmaz, yalnız `PATH` içine bakar.

## Çıkış kodu

Her program ve betik biterken bir sayı bırakır. `0` başarı, başka sayılar genelde hata demektir. PowerShell'in kendi komutları (cmdlet) `$LASTEXITCODE` değerini değiştirmez, onların sonucunu `$?` `True` ya da `False` olarak gösterir. Bu yüzden içinde hata olan bir `.ps1` betiği, sen `exit 1` yazmadıkça `0` ile bitebilir. Ekranda görünmez, sen sorarsın. Kodu hemen oku, çünkü sonraki komut onu değiştirir. Betiği başka bir betik ya da zamanlanmış görev çalıştırdığında sonucu bu sayıdan anlar.

## PowerShell izin vermiyorsa

Windows, `.ps1` dosyalarını varsayılan olarak çalıştırmaz. Bu kurala **çalıştırma ilkesi** (`ExecutionPolicy`) denir. Amacı, yanlışlıkla betik başlatmanı önlemektir. Durumu gör:

```powershell
Get-ExecutionPolicy -List
```

Kendi yazdığın betiği yalnız bir kez çalıştırmak için ayarı değiştirmen gerekmez:

`powershell -ExecutionPolicy Bypass -File .\merhaba.ps1`

Kendi hesabın için kalıcı izin vermek istersen `RemoteSigned` yeterlidir. Kendi betiklerin çalışır, internetten inen imzasız betikler çalışmaz.

```powershell
# Sistemi değiştirir
Get-ExecutionPolicy -Scope CurrentUser
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
# Geri al (önceden "Undefined" ise; değilse eski değeri yaz):
Set-ExecutionPolicy -Scope CurrentUser Undefined
```

> [!WARNING]
> `Bypass` seçeneğini yalnız okuduğun betikte kullan. İnternetten inen betiği önce Not Defteri'nde aç.

## Uygulama

Selam veren bir betik oluştur, içini oku, çalıştır ve çıkış koduna bak. Bloklar dosyayı terminalden yazar. Aynı satırları Not Defteri ya da `nano` ile de yazabilirsin.

**CMD**

```bat
mkdir "%TEMP%\ders08"
cd /d "%TEMP%\ders08"
> merhaba.bat echo @echo off
>> merhaba.bat echo rem Selam verir ve basariyla biter.
>> merhaba.bat echo echo Merhaba, terminal
>> merhaba.bat echo exit /b 0
type merhaba.bat
call .\merhaba.bat
echo Cikis kodu: %ERRORLEVEL%
cd ..
rmdir /s /q ders08
```

`>` burada başta durur, çünkü `0>` yazılsaydı CMD sıfırı çıkış numarası sanırdı. `call`, çalışan betik bitince kaldığın yere dönmeyi sağlar. Bir `.bat` içinden başka `.bat` çağırırken gereklidir.

**PowerShell**

```powershell
New-Item -ItemType Directory "$env:TEMP\ders08"
Set-Location "$env:TEMP\ders08"
$satirlar = '# Selam verir ve başarıyla biter.', "Write-Output 'Merhaba, terminal'", 'exit 0'
Set-Content merhaba.ps1 $satirlar -Encoding UTF8
Get-Content merhaba.ps1 -Encoding UTF8
powershell -ExecutionPolicy Bypass -File .\merhaba.ps1
"Çıkış kodu: $LASTEXITCODE"
Set-Location ..
Remove-Item ders08 -Recurse
```

**Bash**

```bash
mkdir /tmp/ders08
cd /tmp/ders08
echo '#!/usr/bin/env bash' > merhaba.sh
echo '# Selam verir ve başarıyla biter.' >> merhaba.sh
echo "echo 'Merhaba, terminal'" >> merhaba.sh
echo 'exit 0' >> merhaba.sh
cat merhaba.sh
chmod +x merhaba.sh
./merhaba.sh
echo "Çıkış kodu: $?"
cd ..
rm -r ders08
```

Önce betiğin içini, sonra çalışan sonucunu görürsün. Bash çıktısının sonu:

```text
Merhaba, terminal
Çıkış kodu: 0
```

Bir de `exit 0` yerine `exit 3` yazıp dene. Selam aynı kalır, kod değişir.

### Betiğini Git ile sakla

Betiğin çalışıyor. Yarın bozarsan bugünkü hâline dönebilmek için onu kaydet. Bu dört satır üç kabukta aynıdır. Kendi betiklerini tuttuğun kalıcı klasörde çalıştır, `ders08` silindi:

```bash
git init -b main
git add .
git commit -m "ilk betik"
git log --oneline
```

`git init` klasörde geçmiş tutmaya başlar, `git add .` klasördeki bütün dosyaları seçer, `git commit` o anki hâli kaydeder, `git log` kayıtları listeler. Klasörde parola yazan bir dosya varsa önce onu çıkar.

`git` bulunamadıysa ya da `Author identity unknown` yazdıysa önce [24. dersteki](../4-workflow/24-git-temelleri.md#ilk-kurulum) kurulumu ve kimlik ayarını yap. Mantığını ve geri dönmeyi de orada öğreneceksin.

## Hız kazandıran kullanım

- **Bash'te çalıştırmadan yazım denetimi yap:** `bash -n merhaba.sh`. Sorun yoksa hiçbir şey yazmaz.
- **Adım adım izle:** `bash -x merhaba.sh` ya da CMD'de `@echo off` satırını geçici olarak sil.
- **Betiğin kendi klasörüne git:** `cd /d "%~dp0"`, `Set-Location $PSScriptRoot`, `cd "$(dirname "$0")"`. Betik nereden başlatılırsa başlatılsın dosyalarını bulur.

## Sık karşılaşılan sorunlar

- **"running scripts is disabled on this system":** ExecutionPolicy engelliyordur. Yukarıdaki bölüme bak.
- **`Permission denied`:** Bash dosyasına `chmod +x` verilmemiştir. İzin vermeden de `bash merhaba.sh` ile çalışır.
- **`$'\r': command not found`:** Dosya Windows satır sonlarıyla kaydedilmiştir. `sed -i 's/\r$//' merhaba.sh` düzeltir.
- **`.ps1` Türkçe harfleri bozuk yazıyor:** Not Defteri'nde "Farklı kaydet" ile "UTF-8 BOM'lu" kodlamasını seç. PowerShell 5.1 kodlamayı bu işaretten anlar.
- **Çift tıklayınca pencere hemen kapanıyor:** Betiği terminali açıp oradan çalıştır.
- **Dosya `merhaba.bat.txt` olmuş:** Not Defteri'nde kayıt türünü "Tüm dosyalar" yap.

## Kendini dene

1. Bash betiğinin izinlerini `ls -l` ile `chmod +x` öncesinde ve sonrasında karşılaştır.
2. Var olmayan bir dosyayı okuyan betik yaz. Sonuna `exit` koymadan çıkış koduna bak.
3. Betiğin sonuna `exit 0` eklersen önceki sorudaki hata çağırana görünür mü?

## Betik görevin

Betiği sen yazacaksın. Bu bir alıştırmadır, dosyaları kendi çalışma klasöründe tut.

- **Görev:** Bugünün tarihini ve boş disk alanını yazan betiği üç kabukta hazırla.
- **Dosya:** `gunluk-ozet.bat`, `gunluk-ozet.ps1` ve `gunluk-ozet.sh`
- **Gereksinimler:** Girdi almaz, sistemi değiştirmez. Başında ne yaptığını anlatan bir açıklama satırı bulunur.
- **Bitti sayılması için:**
  - Üçü de tarihi ve sistem diskinin boş alanını yazar.
  - CMD sürümü komutları değil, yalnız sonuçları gösterir.
  - Üçünde de çıkış kodu `0` olur.
  - Başka bir klasörden tam yoluyla çağırınca da çalışır.

<details>
<summary>İpuçları</summary>

1. Önce her komutu terminalde tek başına dene, sonra dosyaya taşı.
2. Tarih komutlarını 1. derste kullandın.
3. Disk için bak: CMD'de `dir C:\` çıktısının son satırı, PowerShell'de `Get-PSDrive` veya `Get-Volume`, Bash'te `df -h`.
4. Çıktı uzunsa 6. dersteki süzme ve seçme komutlarıyla kısalt. CMD'de `findstr` için, yalnız son satırda bulunan bir parça ara.

</details>

---

- **Önceki:** [Değişkenler ve ortam](07-degiskenler.md)
- **Sonraki:** [Koşullar ve döngüler](09-kosul-dongu.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md)
- **Tüm konular:** [Harita](../../MAP.md)
