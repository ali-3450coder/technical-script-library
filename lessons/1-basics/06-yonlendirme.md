---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, basics]
---

# 06. Yönlendirme ve boru hattı

Bu dersin sonunda komut çıktısını dosyaya yazacak, hataları ayıracak ve küçük komutları birleştirip tek başına yapamadıkları işi yaptıracaksın.

## Neden önemli?

Diskin doldu ve en büyük dosyaları arıyorsun. Bunu tek başına yapan bir komut bilmiyorsun ama listeleyen, sıralayan ve ilk satırları alan komutları tanıyorsun. Onları birbirine bağlarsan iş biter.

## Çıktı iki yoldan akar

Komutların iki ayrı çıkışı vardır. **Standart çıktı** (1) sonucu, **standart hata** (2) hata iletilerini taşır. İkisi de ekrana düştüğü için aynı görünürler. Yönlendirme onları ayırır.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Dosyaya yaz, eskisini sil | `dir > a.txt` | `Get-ChildItem > a.txt` | `ls > a.txt` |
| Dosyanın sonuna ekle | `dir >> a.txt` | `Get-ChildItem >> a.txt` | `ls >> a.txt` |
| Yalnız hatayı dosyaya yaz | `dir yok 2> hata.txt` | `Get-ChildItem yok 2> hata.txt` | `ls yok 2> hata.txt` |
| İkisini aynı dosyaya yaz | `dir yok > a.txt 2>&1` | `Get-ChildItem yok > a.txt 2>&1` | `ls yok > a.txt 2>&1` |
| Hatayı at | `dir yok 2> NUL` | `Get-ChildItem yok 2> $null` | `ls yok 2> /dev/null` |
| Hem göster hem yaz | Yok | `Get-ChildItem \| Tee-Object a.txt` | `ls \| tee a.txt` |

`2>&1`, "hatayı da 1'in gittiği yere gönder" demektir. Bu yüzden sonda durur.

## Boru hattı

`|` işareti soldaki komutun standart çıktısını sağdakine girdi olarak verir. Zinciri soldan sağa oku:

| Adım | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Süz | `findstr` | `Where-Object`, `Select-String` | `grep` |
| Sırala | `sort` | `Sort-Object` | `sort` |
| İlk 5 | Yok | `Select-Object -First 5` | `head -n 5` |
| Tekrarları say | Yok | `Group-Object` | `sort \| uniq -c` |
| Satır say | `find /c /v ""` | `Measure-Object` | `wc -l` |

`uniq` yalnız yan yana duran tekrarları görür. Bu yüzden önünde `sort` olur.

## Metin akışı ve nesne akışı

CMD ve Bash'te borudan **metin** geçer. Sağdaki komut yalnızca karakter görür. PowerShell'de **nesne** geçer: her öğe adı, boyutu, tarihi gibi ayrı alanlarıyla taşınır.

Fark sayıları sıralarken görünür. Bash bunları metin sayar, `100` ile `10` rakamı `1` ile başladığı için `9`'un önüne geçer:

```bash
printf '9\n10\n100\n' | sort
printf '9\n10\n100\n' | sort -n
```

İlk satır `10 100 9`, ikincisi `9 10 100` sırasını verir. `-n` "bunlar sayı" demektir, söylemek sana düşer.

PowerShell'de sayı, sayı olarak gelir. Tırnak içine alırsan metne döner ve aynı hata oluşur:

```powershell
9, 10, 100 | Sort-Object
'9', '10', '100' | Sort-Object
```

Dosyalarda da aynısı geçerlidir. "1000 bayttan büyük dosyalar" sorusunu iki dünya şöyle çözer:

```powershell
Get-ChildItem $env:WINDIR -File | Where-Object Length -gt 1000 | Select-Object -First 3 Name, Length
```

```bash
find /etc -maxdepth 1 -type f -size +1000c | head -n 3
```

PowerShell'de `Length` alanını adıyla sordun. `-gt` "büyüktür" demektir. Bash'te boyutu satırdan ayıklamak zor olduğu için süzmeyi `find` komutunun kendisine bıraktın. Bir nesnede hangi alanlar olduğunu `Get-ChildItem | Get-Member -MemberType Property` gösterir.

## Uygulama

Farklı boyutta altı dosya oluştur, en büyük beşini listele ve sonucu dosyaya yaz.

**CMD**

```bat
mkdir "%TEMP%\ders06"
cd /d "%TEMP%\ders06"
fsutil file createnew a.txt 100 > NUL
fsutil file createnew b.txt 9000 > NUL
fsutil file createnew c.txt 700 > NUL
fsutil file createnew d.txt 5000 > NUL
fsutil file createnew e.txt 1200 > NUL
fsutil file createnew f.txt 30 > NUL
dir /b /a-d /o-s | findstr /n "^" | findstr /b "1: 2: 3: 4: 5:" > ..\rapor.txt
type ..\rapor.txt
cd ..
del rapor.txt
rmdir /s /q ders06
```

`dir /o-s` büyükten küçüğe sıralar. `findstr /n "^"` her satıra numara koyar, sonuncusu 1 ile 5 arasını seçer. Rapor dosyasını bir üst klasöre yazıyoruz ki kendi kendini listeye katmasın.

**PowerShell**

```powershell
New-Item -ItemType Directory "$env:TEMP\ders06"
Set-Location "$env:TEMP\ders06"
Set-Content a.txt ('x' * 100)
Set-Content b.txt ('x' * 9000)
Set-Content c.txt ('x' * 700)
Set-Content d.txt ('x' * 5000)
Set-Content e.txt ('x' * 1200)
Set-Content f.txt ('x' * 30)
Get-ChildItem -File | Sort-Object Length -Descending | Select-Object -First 5 Name, Length | Tee-Object rapor.txt
Set-Location ..
Remove-Item ders06 -Recurse
```

**Bash**

```bash
mkdir /tmp/ders06
cd /tmp/ders06
head -c 100 /dev/zero > a.txt
head -c 9000 /dev/zero > b.txt
head -c 700 /dev/zero > c.txt
head -c 5000 /dev/zero > d.txt
head -c 1200 /dev/zero > e.txt
head -c 30 /dev/zero > f.txt
find . -type f -printf '%s %p\n' | sort -rn | head -n 5 | tee ../rapor.txt
cd ..
rm -r ders06 rapor.txt
```

`-printf '%s %p\n'` her dosya için boyut ve yol yazar. Bash çıktısı:

```text
9000 ./b.txt
5000 ./d.txt
1200 ./e.txt
700 ./c.txt
100 ./a.txt
```

`f.txt` en küçük olduğu için listede yoktur.

## Hız kazandıran kullanım

- **En çok yinelenen satırlar:** `sort a.log | uniq -c | sort -rn | head` ya da `Get-Content a.log | Group-Object | Sort-Object Count -Descending`.
- **Sonucu panoya kopyala:** `dir | clip` ya da `Get-ChildItem | Out-String | Set-Clipboard`. `Out-String` olmadan listenin metni değil, dosyaların kendisi kopyalanır.
- **Tabloyu Excel'e taşı:** `Get-ChildItem | Select-Object Name, Length | Export-Csv liste.csv -NoTypeInformation -UseCulture -Encoding UTF8`. `-UseCulture`, Windows'un bölge ayarındaki ayırıcıyı kullanır, Türkçede `;`.

## Sık karşılaşılan sorunlar

- **`sort a.txt > a.txt` dosyayı boşalttı:** Bash'te kabuk hedef dosyayı komuttan önce siler. Sonucu başka bir dosyaya yaz.
- **`echo sayi 5> a.txt` 5'i yazmadı:** CMD ve Bash `5>` yazısını çıkış numarası sayar. `>` öncesine boşluk koy ya da `> a.txt echo sayi 5` yaz.
- **PowerShell'in yazdığı dosya Bash'te aranmıyor:** 5.1 sürümünde `>` dosyayı UTF-16 yazar. `| Out-File a.txt -Encoding UTF8` kullan.
- **`Format-Table` sonrası sıralama çalışmıyor:** Bu komut nesneyi ekran biçimine çevirir. Onu zincirin en sonuna koy.
- **Hata iletisi borudan geçmiyor:** Boru yalnız standart çıktıyı taşır. CMD ve Bash'te `komut 2>&1 | findstr ...` veya `grep ...` yaz.

## Kendini dene

1. İndirilenler klasöründe alt klasörler dahil en büyük beş dosyayı bul.
2. Var olan ve olmayan iki dosyayı aynı anda listele. Sonucu bir dosyaya, hatayı başka dosyaya yaz.
3. İçinde yinelenen adlar olan bir liste hazırla ve en çok geçen adı ilk satıra getir.

---

- **Önceki:** [Metin okuma ve arama](05-metin-okuma.md)
- **Sonraki:** [Değişkenler ve ortam](07-degiskenler.md)
- **Hızlı rehber:** [Metin ve arama](../../reference/text.md)
- **Tüm konular:** [Harita](../../MAP.md)
