---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, basics]
---

# 04. Komut yapısı ve yardım alma

Bu dersin sonunda bilmediğin bir komutu bulacak, yardım metnini okuyacak ve internete bakmadan çalıştıracaksın.

## Neden önemli?

İnternette bulduğun bir komutu çalıştırmadan önce ne yaptığını bilmek istersin. Yanıt çoğu zaman bilgisayarındadır. Yardımı okumayı öğrenen kişi komut ezberlemek zorunda kalmaz.

## Bir komutun parçaları

Bir komut satırında üç parça bulunur:

- **Komut:** Yapılacak iş. İlk sırada yazılır.
- **Seçenek:** İşin nasıl yapılacağı. CMD'de `/`, PowerShell'de `-`, Bash'te `-` ya da `--` ile başlar.
- **Argüman:** İşin neye uygulanacağı. Çoğunlukla bir dosya, klasör veya addır.

| Kabuk | Örnek | Komut | Seçenek | Argüman |
| :--- | :--- | :--- | :--- | :--- |
| CMD | `dir /a C:\Windows` | `dir` | `/a` | `C:\Windows` |
| PowerShell | `Get-ChildItem -Path C:\Windows -Force` | `Get-ChildItem` | `-Path`, `-Force` | `C:\Windows` |
| Bash | `ls -l -a /etc` | `ls` | `-l`, `-a` | `/etc` |

PowerShell'de bu adlara **parametre** denir. `-Path` yanına değer ister, verdiğin değer (`C:\Windows`) onun argümanıdır. `-Force` tek başına yazılır, böylesine anahtar parametre denir. Geniş anlamda komuttan sonra yazılan her şeye argüman denir, seçenek de komutun davranışını değiştiren argümandır. Bash'te kısa seçenekler birleşir: `ls -la`, `ls -l -a` ile aynıdır.

PowerShell komutları "fiil-isim" düzenindedir: `Get-Date` tarihi alır, `Remove-Item` öğe siler. Bu yüzden adı tahmin edebilirsin.

## Yardım ve arama komutları

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Kısa yardım | `find /?` | `Get-Help Get-Item` | `ls --help` |
| Ayrıntılı yardım | Yok | `Get-Help Get-Item -Full` | `man ls` |
| Yalnız örnekler | Yok | `Get-Help Get-Item -Examples` | Yok |
| Yalnız yazım biçimi | Yok | `Get-Command Get-Item -Syntax` | Yok |
| Komut listesi | `help` | `Get-Command` | `compgen -c` |
| Konuya göre ara | `help \| findstr /i "file"` | `Get-Command *service*` | `man -k directory` |
| Bu komut nereden geliyor? | `where find` | `Get-Command find.exe` | `type ls` |

`|` işaretini 6. derste öğreneceksin. Şimdilik "soldakinin çıktısını sağdakine ver" diye oku.

`man` sayfasında boşluk tuşu ilerletir, `/kelime` arar, `q` çıkarır. Git Bash'te `man` bulunmaz, `--help` kullan. Bash'in kendi içindeki komutların yardımı `help cd` ile açılır.

## Yazım biçimini okuma

Yardım metninin başında komutun kalıbı yazar. CMD'de `find /?` şunu gösterir:

```text
FIND [/V] [/C] [/N] [/I] [/OFF[LINE]] "string" [[drive:][path]filename[ ...]]
```

| İşaret | Anlamı |
| :--- | :--- |
| `[ ]` | Yazmasan da olur |
| `< >` | Yerine kendi değerini yaz |
| `...` | Birden fazla yazabilirsin |
| `a \| b` | İkisinden birini seç |

Yani `find` için aranan metin zorunlu, geri kalanı isteğe bağlıdır. PowerShell'de `[-Path] <string[]>` görürsen değer zorunlu, `-Path` sözcüğü isteğe bağlıdır. `Get-Item -Path C:\` ile `Get-Item C:\` aynı işi yapar.

## Uygulama

Her kabukta bir komutu önce tanı, sonra kullan. Bu bloklar hiçbir şeyi değiştirmez.

**CMD**

```bat
where where
where /?
where notepad
```

Son satır Not Defteri'nin dosya yolunu yazar. Birden fazla yol çıkarsa CMD ilk sıradakini çalıştırır.

**PowerShell**

```powershell
Get-Command *random*
Get-Command Get-Random -Syntax
Get-Random -Minimum 1 -Maximum 7
```

Zar attın: 1 ile 6 arasında bir sayı görürsün. `-Maximum` değeri sonuca dahil değildir.

**Bash**

```bash
type seq
seq --help
seq 2 2 10
```

Yardımın ilk satırlarında `seq [OPTION]... FIRST INCREMENT LAST` yazar. Son satır 2'den 10'a ikişer sayar.

Şimdi sıra sende. Hiç kullanmadığın üç komutu yalnızca yardım metnine bakarak çalıştır. Fikir gerekirse: CMD'de `tree`, PowerShell'de `Get-Culture`, Bash'te `tac`, `nl` veya `factor`. Yardımında sildiği veya değiştirdiği yazan komutu bu aşamada çalıştırma.

## Hız kazandıran kullanım

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Adı tamamla | `Tab` | `Tab` | `Tab` (iki kez: seçenekleri listeler) |
| Bütün seçenekleri göster | Yok | `Ctrl + Boşluk` | `Tab Tab` |
| Önceki komut | Yukarı ok | Yukarı ok | Yukarı ok |
| Geçmişte ara | Komutun başını yaz, `F8` | `Ctrl + R` | `Ctrl + R` |
| Geçmişi listele | `doskey /history` | `Get-History` | `history` |

PowerShell'de `Tab` parametre adlarını da tamamlar: `Get-ChildItem -` yazıp `Tab` tuşuna bas.

> [!TIP]
> Parolayı komut satırına yazma. Geçmiş, yazdığın komutları saklar.

## Sık karşılaşılan sorunlar

- **`Get-Help` çok az bilgi veriyor:** Tam yardım dosyaları indirilmemiştir. `Get-Help Get-Item -Online` sayfayı tarayıcıda açar. `Update-Help` dosyaları indirir, yönetici penceresi ister.
- **PowerShell'de `where notepad` hiçbir şey yazmıyor:** `where` orada `Where-Object` komutunun kısaltmasıdır. `where.exe notepad` yaz.
- **`type` iki yerde farklı iş yapıyor:** Bash'te komutun türünü söyler, CMD'de dosya okur. Örneği hangi kabuk için bulduğuna bak.
- **Aramada sonuç çıkmıyor:** CMD yardımı Windows'un dilindedir. Türkçe Windows'ta `help | findstr /i "dosya"` dene.
- **`man: command not found`:** Küçük kurulumlarda `man` yoktur. `--help` kullan.

## Kendini dene

1. `dir` çıktısını yalnız dosya adlarına indiren seçeneği yardım metninden bul.
2. PowerShell'de adı `Stop` ile başlayan komutları listele.
3. `ls --help` içinde dosyaları boyuta göre sıralayan seçeneği bul.
4. `Get-Help Get-ChildItem` kalıbında zorunlu bir değer var mı? Nereden anladın?

---

- **Önceki:** [Dosya oluşturma, kopyalama, silme](03-dosya-islemleri.md)
- **Sonraki:** [Metin okuma ve arama](05-metin-okuma.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
