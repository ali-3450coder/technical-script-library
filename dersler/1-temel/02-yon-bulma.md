---
durum: hazır
tags: [ders, temel]
---

# 02. Klasörlerde yön bulma

Bu dersin sonunda hangi klasörde olduğunu bilecek, istediğin klasöre gidip içini listeleyebileceksin.

## Bulunduğun yer

Terminal her zaman bir klasörün içindedir. Komutlar, başka bir yol yazmazsan o klasörde çalışır.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Neredeyim? | `cd` | `Get-Location` | `pwd` |
| İçinde ne var? | `dir` | `Get-ChildItem` | `ls` |
| Gizli dosyalar da | `dir /a` | `Get-ChildItem -Force` | `ls -la` |
| Klasöre gir | `cd Belgeler` | `Set-Location Belgeler` | `cd Belgeler` |
| Bir üst klasör | `cd ..` | `Set-Location ..` | `cd ..` |
| Kendi klasörüm | `cd /d %USERPROFILE%` | `Set-Location ~` | `cd ~` |

PowerShell'de `cd`, `ls` ve `pwd` de çalışır. Bunlar uzun adların kısaltmasıdır.

## Tam yol ve göreli yol

- **Tam yol** baştan başlar: `C:\Users\ali\Belgeler` veya `/home/ali/belgeler`.
- **Göreli yol** bulunduğun yerden başlar: `Belgeler\rapor.txt`.
- `.` bulunduğun klasör, `..` bir üst klasördür.

Boşluk içeren yolu tırnağa al: `cd "Yeni Klasör"`. Linux'ta büyük ve küçük harf farklıdır, `Belgeler` ile `belgeler` iki ayrı klasördür.

## Uygulama

Kendi klasörüne git, içeriği listele, bir klasöre girip geri çık.

**CMD**

```bat
cd /d %USERPROFILE%
dir
cd Downloads
cd ..
```

**PowerShell**

```powershell
Set-Location ~
Get-ChildItem
Set-Location Downloads
Set-Location ..
```

**Bash**

```bash
cd ~
ls
cd /tmp
cd -
```

`cd -` önceki klasöre döner.

## Sık karşılaşılan sorunlar

- **Yol bulunamadı:** Adı yazmaya başlayıp `Tab` tuşuna bas, terminal tamamlasın.
- **CMD'de sürücü değişmiyor:** `cd /d D:\` kullan.

## Kendini dene

1. Masaüstü klasörüne yalnızca terminalle git.
2. Oradan kendi klasörüne tek komutla dön.

---

- **Önceki:** [Terminal nedir, nasıl açılır?](01-terminal-nedir.md)
- **Sonraki:** [Dosya oluşturma, kopyalama, silme](03-dosya-islemleri.md)
- **Hızlı rehber:** [Dosya ve klasör](../../rehber/dosya-ve-klasor.md)
- **Tüm konular:** [Harita](../../HARITA.md)
