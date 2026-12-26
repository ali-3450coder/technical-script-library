---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 07. Değişkenler ve ortam

Bu dersin sonunda kendi değerlerini değişkende saklayacak, ortam değişkenlerini okuyacak ve terminalin bir komutu nerede aradığını göreceksin.

## Neden önemli?

`python` yazıyorsun, terminal "komut bulunamadı" diyor. Oysa program kurulu. Sorun çoğu zaman `PATH` adlı bir ayardadır. Bu ayarı okuyabilirsen nedeni bir dakikada bulursun.

## Değişken tanımlama ve okuma

**Değişken**, bir değere verdiğin addır. Değeri bir kez yazar, sonra adıyla çağırırsın.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Tanımla | `set "ad=ali"` | `$ad = 'ali'` | `ad='ali'` |
| Oku | `echo %ad%` | `$ad` | `echo "$ad"` |
| Metin içinde kullan | `echo %ad%.txt` | `"$ad.txt"` | `echo "${ad}.txt"` |
| Hesapla | `set /a n=2+3` | `$n = 2 + 3` | `n=$((2 + 3))` |
| Komutun sonucunu sakla | Doğrudan yok, `for /f` ile yapılır | `$bugun = Get-Date` | `bugun="$(date)"` |
| Sil | `set "ad="` | `Remove-Variable ad` | `unset ad` |

CMD ve Bash'te `=` çevresinde boşluk olmaz. CMD `set ad = ali` yazınca adı `ad ` olan, sonunda boşluk bulunan bir değişken açar. Bash ise `ad` adında bir komut arar.

## Tırnak farkları

PowerShell ve Bash'te iki tırnak farklı çalışır:

- **Çift tırnak** değişkeni değeriyle değiştirir.
- **Tek tırnak** ne yazdıysan onu verir.

```powershell
$ad = 'ali'
"Merhaba $ad"
'Merhaba $ad'
```

```bash
ad='ali'
echo "Merhaba $ad"
echo 'Merhaba $ad'
```

İkisinin de çıktısı:

```text
Merhaba ali
Merhaba $ad
```

CMD'de tek tırnağın özel anlamı yoktur, `echo` çift tırnağı da ekrana yazar. Boşluklu yolu yine çift tırnağa al: `cd /d "%USERPROFILE%"`.

## Ortam değişkenleri

Şimdiye kadarki değişkenler PowerShell ve Bash'te yalnız o kabukta yaşar. **Ortam değişkeni** ise terminalden başlattığın programlara da geçer. CMD'de `set` ile açılan her değişken zaten ortam değişkenidir.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Hepsini listele | `set` | `Get-ChildItem Env:` | `env` |
| Birini oku | `echo %TEMP%` | `$env:TEMP` | `echo "$HOME"` |
| Tanımla | `set "RENK=mavi"` | `$env:RENK = 'mavi'` | `export RENK='mavi'` |
| Sil | `set "RENK="` | `Remove-Item Env:RENK` | `unset RENK` |

Her sistemde hazır gelenler vardır: `%USERPROFILE%` ve `$HOME` kendi klasörün, `%TEMP%` geçici dosyaların yeridir.

> [!TIP]
> `env` ve `set` çıktısını paylaşmadan önce oku. Bazı programlar anahtarlarını burada tutar.

Farkı kendin gör. İkinci bir Bash başlat ve iki değişkeni ona sor:

```bash
yerel='bende kalir'
export RENK='mavi'
bash -c 'echo "yerel=[$yerel] RENK=[$RENK]"'
unset RENK
```

```text
yerel=[] RENK=[mavi]
```

## PATH

`PATH`, klasörlerin listesidir. Bir program adı yazdığında terminal bu klasörlere sırayla bakar ve ilk bulduğunu çalıştırır. CMD ondan önce bulunduğun klasöre de bakar. Hiçbirinde yoksa "bulunamadı" der. Windows klasörleri `;` ile, Linux `:` ile ayırır.

## Uygulama

`PATH` içindeki klasörleri satır satır yazdır. Bu bloklar hiçbir şeyi değiştirmez.

**CMD**

```bat
echo %PATH:;=&echo.%
```

`%PATH:;=...%`, listedeki her `;` işaretini sağdakiyle değiştirir. Burada yerine "yeni bir `echo` komutu" koydun.

**PowerShell**

```powershell
$env:Path -split ';'
```

**Bash**

```bash
echo "$PATH" | tr ':' '\n'
```

Bash'te şuna benzer bir liste görürsün:

```text
/usr/local/bin
/usr/bin
/bin
```

Şimdi bir komutun hangi satırdan geldiğini bul: CMD'de `where curl`, PowerShell'de `Get-Command curl.exe`, Bash'te `command -v curl`. Çıkan klasör listende olmalı.

## Geçici ve kalıcı ayar

Yukarıdaki tanımların hepsi geçicidir, pencereyi kapatınca silinir. Denemeleri böyle yap. Kalıcı ayar yeni açılan bütün pencereleri etkiler.

**CMD: ekle**

```bat
rem Sistemi değiştirir
setx RENK mavi
```

**CMD: geri al**

```bat
rem Sistemi değiştirir
reg delete HKCU\Environment /v RENK /f
```

`reg delete` kaydı siler ama açık uygulamalara değişiklik bildirimi (`WM_SETTINGCHANGE`) göndermez; Gezgin veya bazı pencereler eski değeri oturumu kapatıp açana kadar görebilir.

**PowerShell: ekle**

```powershell
# Sistemi değiştirir
[Environment]::SetEnvironmentVariable('RENK', 'mavi', 'User')
```

**PowerShell: geri al**

```powershell
# Sistemi değiştirir
[Environment]::SetEnvironmentVariable('RENK', $null, 'User')
```

**Bash:** `~/.bashrc` dosyasını `nano ~/.bashrc` ile aç, sonuna `export RENK='mavi'` ekle. Geri almak için aynı satırı sil.

Kalıcı ayar açık pencereye yansımaz, yeni pencere aç.

> [!WARNING]
> `setx PATH "%PATH%;..."` yazma. `setx` 1024 karakterden sonrasını keser ve listeni bozabilir. Kalıcı `PATH` için Başlat menüsünde "ortam değişkenleri" ara ve pencereden düzenle.

## Hız kazandıran kullanım

- **`PATH` içine yalnız bu pencere için klasör ekle:** `set "PATH=%PATH%;C:\araclar"`, `$env:Path += ';C:\araclar'`, `export PATH="$PATH:$HOME/araclar"`.
- **`PATH` içinde ara:** `$env:Path -split ';' | Select-String 'python'` ya da `echo "$PATH" | tr ':' '\n' | grep local`.
- **Bash'te değişkeni tek komut için ver:** `LANG=C ls yok` hata iletisini İngilizce yazar, ayarın değişmez.

## Sık karşılaşılan sorunlar

- **Program kurulu ama komut bulunamıyor:** Önce yeni bir pencere aç. Sürüyorsa programın klasörü `PATH` içinde değildir.
- **Yanlış sürüm çalışıyor:** `where python` ya da `type -a python3` bütün bulunanları sıralar. İlk sıradaki çalışır.
- **CMD `%ad%` yazısını aynen gösteriyor:** Değişken tanımlı değildir. Yazımını `set ad` ile denetle.
- **`"$ad_yeni"` boş çıkıyor:** `_` adın parçası sayılır, kabuk `ad_yeni` değişkenini arar. PowerShell ve Bash'te sınırı `${ad}_yeni` ile belirt.

## Kendini dene

1. Adını ve bugünün tarihini iki değişkende tut, tek cümlede yazdır.
2. PowerShell'de `$renk` ile `$env:renk` tanımla. `cmd /c set renk` hangisini görüyor?
3. `PATH` listende kaç klasör var? 6. derste öğrendiğin saymayı kullan.

---

- **Önceki:** [Yönlendirme ve boru hattı](06-yonlendirme.md)
- **Sonraki:** [İlk betiğin](08-ilk-betik.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
