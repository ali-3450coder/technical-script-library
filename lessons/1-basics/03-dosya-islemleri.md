---
durum: hazır
tags: [ders, basics]
---

# 03. Dosya oluşturma, kopyalama, silme

Bu dersin sonunda dosya ve klasör oluşturacak, kopyalayacak, taşıyacak ve güvenle sileceksin.

> [!WARNING]
> Terminalden silinen dosya Geri Dönüşüm Kutusu'na gitmez. Bu derste yalnızca açtığın deneme klasöründe çalış.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Klasör oluştur | `mkdir deneme` | `New-Item -ItemType Directory deneme` | `mkdir deneme` |
| Dosyaya yaz | `echo merhaba > not.txt` | `Set-Content not.txt 'merhaba'` | `echo merhaba > not.txt` |
| Oku | `type not.txt` | `Get-Content not.txt` | `cat not.txt` |
| Kopyala | `copy not.txt yedek.txt` | `Copy-Item not.txt yedek.txt` | `cp not.txt yedek.txt` |
| Taşı, adını değiştir | `move not.txt yeni.txt` | `Move-Item not.txt yeni.txt` | `mv not.txt yeni.txt` |
| Sil | `del yeni.txt` | `Remove-Item yeni.txt` | `rm yeni.txt` |

`>` dosyanın eski içeriğini siler. Sonuna eklemek için `>>` kullan.

## Önce prova

Silmeden önce neyin silineceğini gör:

- **CMD:** Aynı kalıbı önce `dir` ile listele: `dir *.txt`, sonra `del /p *.txt`. `/p` her dosyada sorar.
- **PowerShell:** `Remove-Item *.txt -WhatIf` yalnızca ne yapacağını yazar.
- **Bash:** Önce `ls *.txt`, sonra `rm -i *.txt`. `-i` her dosyada sorar.

## Uygulama

**CMD**

```bat
cd /d %TEMP%
mkdir deneme
cd deneme
echo merhaba > not.txt
copy not.txt yedek.txt
dir *.txt
del /p *.txt
cd ..
rmdir deneme
```

**PowerShell**

```powershell
Set-Location $env:TEMP
New-Item -ItemType Directory deneme
Set-Location deneme
Set-Content not.txt 'merhaba'
Copy-Item not.txt yedek.txt
Remove-Item *.txt -WhatIf
Remove-Item *.txt -Confirm
Set-Location ..
Remove-Item deneme
```

**Bash**

```bash
cd "$(mktemp -d)"
echo merhaba > not.txt
cp not.txt yedek.txt
ls *.txt
rm -i *.txt
```

Son iki satır, boşalan deneme klasörünü de kaldırır. Klasörde dosya kaldıysa CMD silmez, PowerShell sorar.

## Sık karşılaşılan sorunlar

- **Dosya başka bir program tarafından kullanılıyor:** Dosyayı açan programı kapat.
- **Kopyalama eski dosyanın üstüne yazdı:** Bash'te `cp -n` ve `mv -n` var olan dosyaya dokunmaz.

## Kendini dene

1. Üç dosya oluştur, yalnızca birini kopyala, diğerlerini prova ederek sil.
2. `>` ile `>>` farkını aynı dosyada göster.

---

- **Önceki:** [Klasörlerde yön bulma](02-yon-bulma.md)
- **Sonraki:** [Komut yapısı ve yardım alma](04-yardim-alma.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
