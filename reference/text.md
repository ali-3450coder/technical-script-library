---
tags: [rehber]
---

# Metin ve arama

Dosya içinde arama, süzme, sayma ve değiştirme.

## Bakma ve bulma

Bu komutlar yalnızca bilgi verir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Dosyayı oku | `type a.txt` | `Get-Content a.txt` | `cat a.txt` |
| İlk 20 satır | Yok | `Get-Content a.txt -TotalCount 20` | `head -20 a.txt` |
| Son 20 satır | Yok | `Get-Content a.txt -Tail 20` | `tail -20 a.txt` |
| Canlı izle | Yok | `Get-Content a.log -Wait -Tail 20` | `tail -f a.log` |
| İçinde ara | `findstr /i /n "hata" a.log` | `Select-String "hata" a.log` | `grep -in "hata" a.log` |
| Klasörde ara | `findstr /s /i /n "hata" *.log` | `Get-ChildItem -Recurse -Filter *.log \| Select-String "hata"` | `grep -rin --include="*.log" "hata" .` |
| Satır say | `find /c /v "" a.txt` | `(Get-Content a.txt).Count` | `wc -l < a.txt` |
| Tekrarları say | Yok | `Get-Content a.txt \| Group-Object \| Sort-Object Count -Descending` | `sort a.txt \| uniq -c \| sort -rn` |
| CSV sütunu seç | Yok | `Import-Csv a.csv \| Select-Object ad` | `cut -d, -f1 a.csv` |

`cut -d, -f1` başlık satırını da yazar ve tırnak içindeki virgülleri ayırmaz; başlık ve tırnaklı alanları doğru işlemek için `Import-Csv` ya da CSV destekli bir araç kullan.

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sonucu dosyaya yaz | `dir > liste.txt` | `Get-ChildItem > liste.txt` | `ls > liste.txt` |
| Dosyanın sonuna ekle | `echo satir >> a.txt` | `Add-Content a.txt "satir"` | `echo satir >> a.txt` |
| Metni değiştirip yeni dosyaya yaz | Yok | `(Get-Content a.txt -Encoding UTF8) -replace "eski","yeni" \| Set-Content b.txt -Encoding UTF8` | `sed "s/eski/yeni/g" a.txt > b.txt` |

`>` hedef dosyanın eski içeriğini siler. Sonucu önce ekranda gör, sonra yeni bir dosyaya yaz.

Windows PowerShell 5.1'de Türkçe harfler bozuk görünüyorsa `Get-Content` komutuna `-Encoding UTF8` ekle.

## Bu konunun dersleri

- [05. Metin okuma ve arama](../lessons/1-basics/05-metin-okuma.md)
- [06. Yönlendirme ve boru hattı](../lessons/1-basics/06-yonlendirme.md)
- [15. Günlük kayıtlarını okuma](../lessons/2-security/15-gunluk-kayitlari.md)
- [27. İleri metin işleme](../lessons/4-workflow/27-metin-isleme.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
