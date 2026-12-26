---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, basics]
---

# 01. Terminal nedir, nasıl açılır?

Bu dersin sonunda üç kabuğu tanıyacak, ilk komutunu çalıştırıp sonucunu okuyacak ve takılan bir komutu durduracaksın.

## Neden önemli?

Yüz fotoğrafın adını fareyle tek tek değiştirmek uzun sürer. Terminalde aynı iş birkaç satırdır, üstelik o satırları saklayıp yarın yeniden kullanabilirsin. Uzaktaki sunucuların çoğunda ise fare ve pencere hiç yoktur, yalnız terminal vardır.

## Terminal, kabuk ve istem

Bu üç sözcük sık karıştırılır, oysa üç ayrı şeydir:

- **Terminal:** Metin girip çıktı gördüğün pencere. Yazıyı gösterir, komuttan anlamaz.
- **Kabuk** (shell): Yazdığın komutu yorumlayıp çalıştıran program. Pencerenin içinde çalışır.
- **İstem** (prompt): Kabuğun komut beklediğini gösteren satır başı.

Aynı terminalde farklı kabuklar açabilirsin. Bu kütüphanede üç kabuk var:

| Kabuk | Nerede | Ne zaman | İstemi |
| :--- | :--- | :--- | :--- |
| CMD | Windows | Basit komutlar ve eski `.bat` dosyaları | `C:\Users\ali>` |
| PowerShell | Windows (Linux ve macOS'a da kurulur) | Windows yönetimi ve yeni betikler | `PS C:\Users\ali>` |
| Bash | Linux, WSL, Git Bash | Linux, sunucular ve geliştirme | `ali@pc:~$` |

Her kabuğun dili farklıdır. Komutu yazmadan önce isteme bak. İnternetteki örneklerde baştaki `$`, `C:\>` ya da `PS>` istemdir, onu yazmazsın.

## Nasıl açılır?

- **CMD:** Başlat menüsüne `cmd` yaz, Enter'a bas.
- **PowerShell:** Başlat menüsüne `powershell` yaz, Enter'a bas.
- **Bash:** Linux'ta Terminal uygulamasını aç. Windows'ta Git Bash ya da WSL kurman gerekir.

**Windows Terminal**, kabukları tek pencerede sekmeler hâlinde açan uygulamadır. Windows 11'de hazır gelir, Windows 10'a Microsoft Store'dan kurulur. Başlat menüsüne `terminal` yaz. Sekme çubuğundaki aşağı ok, açabileceğin kabukları listeler.

### Windows'ta Bash

| Seçenek | Ne verir? | Kime uygun? |
| :--- | :--- | :--- |
| Git Bash | Bash ve temel Linux araçları. Windows dosyalarında çalışır. | Hızlıca başlamak ve Git kullanmak isteyene |
| WSL | Windows içinde gerçek bir Linux | Bütün Bash örneklerini aynen denemek isteyene |

İkisi de şimdi şart değil, CMD ve PowerShell ile başlayabilirsin. Git Bash'i kurmak için `winget` ile başlayan satırı CMD'de ya da PowerShell'de çalıştır. `#` ile başlayan satır komut değil, okuyana nottur. CMD'de onu yazma:

```powershell
# Sistemi değiştirir
winget install --id Git.Git -e --source winget
```

Geri alma: `winget uninstall --id Git.Git -e`. Kurucuyu [resmî sayfadan](https://git-scm.com/install/windows) da indirebilirsin.

WSL kurulumu yönetici penceresi ve yeniden başlatma ister:

```powershell
# Yönetici gerekir
# Sistemi değiştirir
wsl --install
```

Bu komut Ubuntu dağıtımını kurar. Ayrıntısı, dosya yolları ve kaldırma uyarısı [29. derstedir](../4-workflow/29-wsl.md).

## Bir komut nasıl okunur?

Komutu yazar, Enter'a basarsın. Kabuk çalıştırır, çıktıyı yazar ve istem geri gelir. İstem döndüyse iş bitmiştir.

```text
PS C:\Users\ali> Get-Date -Format yyyy
2026
PS C:\Users\ali>
```

- `Get-Date` **komuttur**: yapılacak iş.
- `-Format` **seçenektir**: işin nasıl yapılacağı.
- `yyyy` **argümandır**: verdiğin değer. Burada dört haneli yıl demektir.

Parçaları boşluk ayırır. `Get-Date-Format` yazarsan kabuk bunu tek ve bilinmeyen bir ad sayar.

**Büyük ve küçük harf:** CMD ile PowerShell komut adında fark gözetmez, `get-date` de çalışır. Bash'te `date` ile `Date` farklıdır.

Bazı komutlar başarılı olunca hiçbir şey yazmaz. Hata iletisi yoksa bu normaldir.

## Yönetici terminali

Normal pencere kısıtlı yetkiyle çalışır. **Yönetici terminali** sistem ayarlarını ve başka kullanıcıların dosyalarını değiştirebilir. Windows'ta uygulamaya sağ tıklayıp **Yönetici olarak çalıştır** ile açılır, pencere başlığında "Yönetici" yazar. Linux'ta tek komutu yükseltmek için başına `sudo` yazılır.

Varsayılan olmamasının nedeni basit: sisteme zarar verecek yanlış bir komut normal pencerede çoğunlukla "erişim engellendi" der, yönetici penceresinde ise çalışır. Kendi dosyaların iki durumda da korunmaz. Yönetici penceresini yalnız gerektiğinde aç, işin bitince kapat. Bu derslerde böyle bloklar `Yönetici gerekir` satırıyla başlar.

## Uygulama

Kim olduğunu sor, tarihi al, ekrana yazı yaz. Bu komutlar hiçbir şeyi değiştirmez. Satırları tek tek yaz.

**CMD**

```bat
whoami
echo %DATE%
echo Merhaba terminal
```

**PowerShell**

```powershell
whoami
Get-Date -Format yyyy-MM-dd
Write-Output 'Merhaba terminal'
```

**Bash**

```bash
whoami
date +%F
echo "Merhaba terminal"
```

PowerShell çıktısı şöyle görünür:

```text
pc\ali
2026-12-25
Merhaba terminal
```

Windows `whoami` yanıtında önce bilgisayarın, sonra kullanıcının adını yazar. Linux yalnız `ali` yazar. CMD'deki tarih biçimi Windows'un bölge ayarına bağlıdır, örneğin `25.12.2026`.

Şimdi bir komutu durdur. Windows'ta `ping -t 127.0.0.1`, Bash'te `sleep 300` yaz. İstem geri gelmez, çünkü komut sürüyor. `Ctrl + C` tuşlarına bas, istem dönsün. Sonra `exit` yazıp Enter'a bas: kabuk kapanır.

## Hız kazandıran kullanım

| İş | Windows Terminal | Git Bash penceresi | Linux terminallerinin çoğu |
| :--- | :--- | :--- | :--- |
| Kopyala | Metni seç, `Ctrl + C` | Seç, `Ctrl + Insert` | Seç, `Ctrl + Shift + C` |
| Yapıştır | `Ctrl + V` | `Shift + Insert` | `Ctrl + Shift + V` |
| Yeni sekme | `Ctrl + Shift + T` | Yok | `Ctrl + Shift + T` |

- Windows Terminal'de `Ctrl + C`, seçili metin varsa kopyalar, yoksa komutu durdurur.
- Yukarı ok önceki komutu getirir. `Tab` yarım yazdığın adı tamamlar.
- Ekranı temizlemek için CMD'de `cls`, PowerShell'de `Clear-Host`, Bash'te `clear` yaz. Dosyalarına dokunmaz.
- CMD içinde `powershell` yazarsan PowerShell aynı pencerede açılır, `exit` seni CMD'ye döndürür.

> [!WARNING]
> Yapıştırdığın metnin içindeki satır sonu Enter yerine geçer ve komut hemen çalışabilir. İnternetten aldığın metni önce Not Defteri'ne yapıştırıp oku.

## Sık karşılaşılan sorunlar

- **Komut tanınmıyor** (`is not recognized`, `command not found`)**:** Yazımı denetle, sonra isteme bakıp doğru kabukta olduğundan emin ol.
- **Bash'te `>`, PowerShell'de `>>` çıktı, komut çalışmıyor:** Tırnağı ya da parantezi kapatmamışsın, kabuk devamını bekliyor. `Ctrl + C` ile vazgeç.
- **Parola yazarken ekranda bir şey görünmüyor:** `sudo` parolayı çoğunlukla göstermez. Yazıp Enter'a bas.
- **Pencere açılıp hemen kapanıyor:** Komutu Başlat menüsünden çalıştırmışsındır, işi bitince pencere kapanır. Önce kabuğu aç, komutu içine yaz.

## Kendini dene

1. Açabildiğin her kabukta `whoami` çalıştır. Çıktılar arasındaki farkı yaz.
2. Bilerek yanlış bir komut yaz. Hata iletisi hangi sözcüğü tanımadığını söylüyor mu?
3. CMD içinde `powershell`, onun içinde yeniden `cmd` aç. Kaç `exit` ile ilk kabuğa dönersin?

---

- **Sonraki:** [Klasörlerde yön bulma](02-yon-bulma.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
