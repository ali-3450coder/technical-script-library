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

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sonucu dosyaya yaz | `dir > liste.txt` | `Get-ChildItem > liste.txt` | `ls > liste.txt` |
| Dosyanın sonuna ekle | `echo satir >> a.txt` | `Add-Content a.txt "satir"` | `echo satir >> a.txt` |
| Metni değiştirip yeni dosyaya yaz | Yok | `(Get-Content a.txt) -replace "eski","yeni" \| Set-Content b.txt` | `sed "s/eski/yeni/g" a.txt > b.txt` |

`>` hedef dosyanın eski içeriğini siler. Sonucu önce ekranda gör, sonra yeni bir dosyaya yaz.

## Bu konunun dersleri

- [05. Metin okuma ve arama](../dersler/1-temel/05-metin-okuma.md)
- [06. Yönlendirme ve boru hattı](../dersler/1-temel/06-yonlendirme.md)
- [15. Günlük kayıtlarını okuma](../dersler/2-guvenlik/15-gunluk-kayitlari.md)
- [27. İleri metin işleme](../dersler/4-gelistirici/27-metin-isleme.md)

---

**Diğer rehberler:** [Dosya ve klasör](dosya-ve-klasor.md) · [Süreç ve servis](surec-ve-servis.md) · [Ağ ve port](ag-ve-port.md) · [Sistem bilgisi](sistem-bilgisi.md) · [Harita](../HARITA.md)
