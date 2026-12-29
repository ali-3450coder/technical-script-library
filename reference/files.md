---
tags: [rehber]
---

# Dosya ve klasör

Dosyaları bulma, karşılaştırma, taşıma ve arşivleme.

## Bakma ve bulma

Bu komutlar yalnızca bilgi verir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Bulunduğum klasör | `cd` | `Get-Location` | `pwd` |
| İçeriği listele | `dir` | `Get-ChildItem` | `ls -la` |
| Ada göre dosya bul | `dir /s /b *.log` | `Get-ChildItem -Recurse -Filter *.log` | `find . -name "*.log"` |
| Son 7 günde değişenler | Yok | `Get-ChildItem -Recurse -File \| Where-Object LastWriteTime -gt (Get-Date).AddDays(-7)` | `find . -type f -mtime -7` |
| En büyük 10 dosya | Yok | `Get-ChildItem -Recurse -File \| Sort-Object Length -Descending \| Select-Object -First 10 FullName, Length` | `find . -type f -printf "%s %p\n" \| sort -rn \| head -10` |
| İki dosyanın farkı | `fc a.txt b.txt` | `Compare-Object (Get-Content a.txt) (Get-Content b.txt)` | `diff a.txt b.txt` |
| SHA-256 özeti | `certutil -hashfile a.zip SHA256` | `Get-FileHash a.zip` | `sha256sum a.zip` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Klasör oluştur | `mkdir yeni` | `New-Item -ItemType Directory yeni` | `mkdir -p yeni` |
| Klasörü kopyala | `robocopy kaynak hedef /e` | `Copy-Item kaynak hedef -Recurse` | `cp -r kaynak hedef` |
| Taşı, adını değiştir | `move a.txt b.txt` | `Move-Item a.txt b.txt` | `mv -i a.txt b.txt` |
| Arşiv oluştur (.zip / .tar.gz) | `tar -a -cf a.zip klasor` | `Compress-Archive klasor a.zip` | `tar -czf a.tar.gz klasor` |
| Arşivi aç | `tar -xf a.zip` | `Expand-Archive a.zip hedef` | `tar -xzf a.tar.gz` |
| Sorarak sil | `del /p *.tmp` | `Remove-Item *.tmp -Confirm` | `rm -i *.tmp` |

`tar -xf` ve `tar -xzf` arşivi bulunduğun klasöre açar (var olan başka bir klasör için `-C hedef` eklenir); `Expand-Archive` hedef klasörü kendisi oluşturur.

`robocopy kaynak hedef /e /l` ve `Remove-Item *.tmp -WhatIf` hiçbir şeyi değiştirmeden ne olacağını gösterir. Bash'te silmeden önce aynı kalıbı `ls` ile listele.

`robocopy` 0-7 arası çıkış kodlarını başarı sayar. Örneğin 1, dosyaların kopyalandığını söyler.

Hazır betikler: [folder-integrity](../scripts/security/folder-integrity.md) (klasör bütünlük denetimi) · [verified-backup](../scripts/system/verified-backup.md) (doğrulamalı klasör yedeği) · [organize-files](../scripts/files/organize-files.md) (türüne göre klasörleme) · [duplicate-files](../scripts/files/duplicate-files.md) (kopya bulma) · [bulk-rename](../scripts/files/bulk-rename.md) (toplu ad değiştirme).

## Bu konunun dersleri

- [02. Klasörlerde yön bulma](../lessons/1-basics/02-yon-bulma.md)
- [03. Dosya oluşturma, kopyalama, silme](../lessons/1-basics/03-dosya-islemleri.md)
- [16. Dosya doğrulama ve betik güvenliği](../lessons/2-security/16-dosya-dogrulama.md)
- [18. Disk ve depolama](../lessons/3-sysadmin/18-disk-depolama.md)
- [21. Yedekleme ve geri yükleme](../lessons/3-sysadmin/21-yedekleme.md)
- [29. WSL ile iki dünyayı birleştirme](../lessons/4-workflow/29-wsl.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
