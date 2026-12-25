---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, basics]
---

# 05. Metin okuma ve arama

Bu dersin sonunda bir dosyanın içine terminalden bakacak, aradığın satırı bulup sayacak ve bozuk Türkçe harfleri düzelteceksin.

## Neden önemli?

Programlar yaptıklarını **günlük** (log) adlı metin dosyalarına yazar. Bir program açılmadığında nedeni çoğu zaman orada durur. Dosya binlerce satır olabilir, sana yalnızca birkaçı gerekir.

## Okuma ve arama

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Tamamını oku | `type a.log` | `Get-Content a.log` | `cat a.log` |
| Sayfa sayfa oku | `more a.log` | `more a.log` | `less a.log` |
| İlk 5 satır | Yok | `Get-Content a.log -TotalCount 5` | `head -n 5 a.log` |
| Son 5 satır | Yok | `Get-Content a.log -Tail 5` | `tail -n 5 a.log` |
| Canlı izle | Yok | `Get-Content a.log -Wait -Tail 5` | `tail -f a.log` |
| Satır bul | `findstr /i "hata" a.log` | `Select-String "hata" a.log` | `grep -i "hata" a.log` |
| Satır numarasıyla bul | `findstr /i /n "hata" a.log` | Zaten yazar | `grep -in "hata" a.log` |
| Eşleşmeyenleri göster | `findstr /i /v "hata" a.log` | `Select-String "hata" a.log -NotMatch` | `grep -iv "hata" a.log` |
| Satır say | `find /c /v "" a.log` | `(Get-Content a.log).Count` | `wc -l a.log` |

Büyük ve küçük harf önemlidir: `findstr` ve `grep` ikisini farklı sayar, `/i` ve `-i` farkı kaldırır. `Select-String` farkı baştan yok sayar.

`less` içinde boşluk ilerletir, `/hata` arar, `q` çıkarır. Canlı izleme kendiliğinden bitmez, `Ctrl + C` ile durdur.

## Uygulama

Küçük bir günlük dosyası oluştur, hata satırlarını bul ve say. Bloğun sonundaki satırlar deneme klasörünü siler. `rmdir /s /q`, `Remove-Item -Recurse` ve `rm -r` klasörü **içindeki her şeyle birlikte** siler. Çalıştırmadan önce klasör adını iki kez oku. Sonuçlara bakmak istersen onları en son çalıştır.

**CMD**

```bat
mkdir "%TEMP%\ders05"
cd /d "%TEMP%\ders05"
echo 09:00 BILGI program acildi> a.log
echo 09:05 HATA disk dolu>> a.log
echo 09:07 BILGI yeniden denendi>> a.log
echo 09:08 HATA baglanti yok>> a.log
type a.log
findstr /n "HATA" a.log
find /c "HATA" a.log
cd ..
rmdir /s /q ders05
```

**PowerShell**

```powershell
New-Item -ItemType Directory "$env:TEMP\ders05"
Set-Location "$env:TEMP\ders05"
Set-Content a.log '09:00 BILGI program acildi'
Add-Content a.log '09:05 HATA disk dolu'
Add-Content a.log '09:07 BILGI yeniden denendi'
Add-Content a.log '09:08 HATA baglanti yok'
Get-Content a.log -Tail 2
Select-String 'HATA' a.log
(Select-String 'HATA' a.log).Count
Set-Location ..
Remove-Item ders05 -Recurse
```

**Bash**

```bash
mkdir /tmp/ders05
cd /tmp/ders05
echo '09:00 BILGI program acildi' > a.log
echo '09:05 HATA disk dolu' >> a.log
echo '09:07 BILGI yeniden denendi' >> a.log
echo '09:08 HATA baglanti yok' >> a.log
tail -n 2 a.log
grep -n 'HATA' a.log
grep -c 'HATA' a.log
cd ..
rm -r ders05
```

Üçünde de iki hata satırı görürsün, sayım `2` olur. `grep -n` çıktısı:

```text
2:09:05 HATA disk dolu
4:09:08 HATA baglanti yok
```

Baştaki sayı satır numarasıdır.

## Türkçe harfler neden bozulur?

Dosyada harf değil sayı saklanır. Hangi sayının hangi harf olduğunu **karakter kodlaması** belirler. Bir kodlamayla yazılan dosya başka bir kodlamayla okunursa harfler bozulur. Dosya sağlamdır, yanlış okunmuştur.

Bugün yaygın kodlama **UTF-8**'dir. Linux ve yeni Not Defteri bunu kullanır. Windows PowerShell 5.1 ve CMD ise varsayılan olarak eski Türkçe kod sayfalarıyla çalışır.

**PowerShell 5.1:** Okurken kodlamayı söyle.

```powershell
New-Item -ItemType Directory "$env:TEMP\ders05k"
Set-Location "$env:TEMP\ders05k"
# Not Defteri'nin varsayılanı gibi UTF-8 bir dosya oluşturur
[IO.File]::WriteAllText("$PWD\utf8.txt", 'Işık, güneş, çağrı')
Get-Content utf8.txt
Get-Content utf8.txt -Encoding UTF8
Set-Location ..
Remove-Item ders05k -Recurse
```

İlk okuma bozuk, ikincisi doğrudur:

```text
IÅŸÄ±k, gÃ¼neÅŸ, Ã§aÄŸrÄ±
Işık, güneş, çağrı
```

Yazarken de aynı seçeneği kullan: `Set-Content a.txt 'Işık' -Encoding UTF8`. Böylece dosyayı diğer programlar da doğru okur.

**CMD:** Pencerenin kod sayfasını değiştir. 65001, UTF-8 demektir.

```bat
chcp
chcp 65001
```

İlk satır şu anki sayıyı yazar, Türkçe Windows'ta çoğunlukla `857`. `chcp 65001` sonrasında `type`, UTF-8 dosyanın Türkçe harflerini doğru gösterir. Ayar yalnızca o pencerede geçerlidir. Eski sayıyla geri dönersin: `chcp 857`.

**Bash:** Linux'ta çoğunlukla ayar gerekmez. Eski bir Windows dosyasını dönüştürmek için `iconv -f WINDOWS-1254 -t UTF-8 eski.txt > yeni.txt` yaz.

## Hız kazandıran kullanım

- **Bulduğun satırın çevresini gör:** `Select-String 'HATA' a.log -Context 2` ya da `grep -C 2 'HATA' a.log`. Hatadan önce ne olduğunu gösterir.
- **İki sözcükten birini ara:** `findstr "HATA UYARI" a.log`, `Select-String 'HATA','UYARI' a.log`, `grep -E 'HATA|UYARI' a.log`.
- **Bütün klasörde ara:** `findstr /s /n "HATA" *.log`, `Get-ChildItem -Recurse -Filter *.log | Select-String 'HATA'`, `grep -rn 'HATA' .`

## Sık karşılaşılan sorunlar

- **`findstr "disk dolu"` fazla satır buluyor:** Boşluk "veya" sayılır. Tam ifade için `findstr /c:"disk dolu" a.log` yaz.
- **Nokta her harfle eşleşiyor:** Aramada `.` "herhangi bir karakter" demektir. Düz metin için `grep -F`, `Select-String -SimpleMatch` veya `findstr /l` kullan.
- **`Get-Content` bozuk, `Select-String` düzgün gösteriyor:** 5.1 sürümünde `Select-String` dosyayı UTF-8 sayar, `Get-Content` saymaz. `Get-Content` komutuna `-Encoding UTF8` ekle.
- **`findstr` Türkçe harfli sözcüğü bulmuyor:** UTF-8 dosyada `findstr "güneş"` satırı kaçırabilir, `chcp 65001` de yetmez. O aramayı PowerShell'de `Select-String` ile yap.
- **`chcp 65001` sonrası harfler yine bozuk:** Dosya UTF-8 değildir. `chcp 1254` dene.

## Kendini dene

1. Yalnız hata olmayan satırları göster ve say.
2. İki terminal aç. Birinde dosyayı canlı izle, diğerinden sonuna satır ekle.
3. Not Defteri'nde Türkçe harfli bir dosya kaydet. CMD ve PowerShell'de doğru okumayı başar.
4. `find /c /v ""` nasıl satır sayıyor? Yanıtı `find /?` içinde ara.

---

- **Önceki:** [Komut yapısı ve yardım alma](04-yardim-alma.md)
- **Sonraki:** [Yönlendirme ve boru hattı](06-yonlendirme.md)
- **Hızlı rehber:** [Metin ve arama](../../reference/text.md)
- **Tüm konular:** [Harita](../../MAP.md)
