---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, basics]
---

# 02. Klasörlerde yön bulma

Bu dersin sonunda hangi klasörde olduğunu bilecek, istediğin klasöre gidecek ve listedeki her sütunu okuyacaksın.

## Neden önemli?

"Dosya bulunamadı" hatası çoğu zaman dosyanın yokluğundan değil, terminalin başka bir klasörde durmasından gelir. Silme komutlarında bu daha da önemlidir: doğru komut yanlış klasörde yanlış dosyayı siler.

## Dosya ağacı

Klasörler iç içe durur ve ters çevrilmiş bir ağaca benzer. En üstteki noktaya **kök** denir.

```text
Windows                      Linux
C:\                          /
├── Program Files            ├── etc
├── Windows                  ├── tmp
└── Users                    └── home
    └── ali                      └── ali
        ├── Documents                ├── belgeler
        │   └── rapor.txt            │   └── rapor.txt
        └── Downloads                └── indirilenler
```

- **Windows'ta** her sürücünün kendi kökü vardır: `C:\`, `D:\`. Klasörleri `\` ayırır.
- **Linux'ta** tek kök vardır: `/`. Başka diskler bu ağacın içinde bir klasör olarak görünür. Klasörleri `/` ayırır.
- **Ev klasörü** sana ait alandır: `C:\Users\ali` ya da `/home/ali`.
- **Çalışma klasörü** kabuğun o an durduğu yerdir. Komutlar, başka bir yol yazmazsan orada çalışır.

## Tam yol ve göreli yol

- **Tam yol** kökten başlar, nerede olursan ol aynı yeri gösterir: `C:\Users\ali\Documents\rapor.txt`.
- **Göreli yol** çalışma klasöründen başlar: `Documents\rapor.txt`.

| İşaret | Anlamı | Örnek |
| :--- | :--- | :--- |
| `.` | Bulunduğun klasör | `.\rapor.txt` |
| `..` | Bir üst klasör | `..\Downloads` |
| `~` | Ev klasörün (PowerShell ve Bash) | `~/Downloads` |

`Documents` içindeysen `..\Downloads` şöyle okunur: "bir yukarı çık, oradan `Downloads` klasörüne gir." CMD `~` işaretini tanımaz, yerine `%USERPROFILE%` yazılır.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Neredeyim? | `cd` | `Get-Location` | `pwd` |
| İçinde ne var? | `dir` | `Get-ChildItem` | `ls -l` |
| Gizli dosyalar da | `dir /a` | `Get-ChildItem -Force` | `ls -la` |
| Başka klasöre bak | `dir C:\Windows` | `Get-ChildItem C:\Windows` | `ls -l /etc` |
| Klasöre gir | `cd Documents` | `Set-Location Documents` | `cd belgeler` |
| Bir üst klasör | `cd ..` | `Set-Location ..` | `cd ..` |
| Ev klasörüm | `cd /d %USERPROFILE%` | `Set-Location ~` | `cd ~` |
| Sürücü değiştir | `D:` | `D:` | WSL'de `cd /mnt/d`, Git Bash'te `cd /d` |

- **Kısa adlar:** PowerShell'de `cd`, `ls` ve `pwd` de çalışır. Bunlar uzun adların takma adıdır.
- **Sürücü:** CMD'de `cd D:\Yedek` seni D sürücüsüne geçirmez. `cd /d D:\Yedek` hem sürücüyü hem klasörü değiştirir.
- **Boşluklu ad:** Kabuk parçaları boşluktan ayırır. Boşluk içeren yolu tırnağa al: `cd "Yeni Klasör"`.
- **Büyük ve küçük harf:** Linux'ta `Belgeler` ile `belgeler` iki ayrı klasördür. Windows bunları normalde aynı sayar.

## Listeyi okuma

CMD'de `dir`. Sırayla son değişiklik tarihi, saati, tür ya da boyut ve ad yazar. `<DIR>` klasör demektir. Sayı ise dosyanın bayt cinsinden boyutudur:

```text
25.12.2026  23:28                 9 not.txt
25.12.2026  23:28    <DIR>          Yeni Klasör
```

PowerShell türü `Mode` sütununda gösterir. `d` klasör, `a` arşiv işareti (sıradan dosyaların çoğunda vardır), `r` salt okunur, `h` gizli demektir:

```text
Mode                 LastWriteTime         Length Name
----                 -------------         ------ ----
d-----     25.12.2026     23:28                Yeni Klasör
-a----     25.12.2026     23:28              9 not.txt
```

Linux'ta `ls -l`:

```text
-rw-r--r-- 1 ali ali    8 Dec 25 23:28 not.txt
drwxr-xr-x 2 ali ali 4096 Dec 25 23:28 'Yeni Klasör'
```

| Parça | Anlamı |
| :--- | :--- |
| `d`, `-`, `l` (ilk harf) | Klasör, dosya, sembolik bağ (başka bir yolu gösteren dosya) |
| `rw-r--r--` | Kimin okuyup yazabildiği, [11. derste](../2-security/11-kullanici-izin.md) açıklanır |
| `ali ali` | Sahibi ve grubu |
| `8`, `Dec 25 23:28` | Bayt cinsinden boyut (klasörde içindekilerin toplamı değildir) ve son değişiklik |

**Gizli dosya:** Windows'ta gizlilik dosyanın üstündeki bir işarettir. Linux'ta adı noktayla başlayan dosya gizlidir: `.bashrc`. İkisi de yalnız listeyi sadeleştirir, dosyayı korumaz.

## Uygulama

Sistem klasörlerinde gez, her adımda nerede olduğunu denetle. Hiçbir şey değişmez.

**CMD**

```bat
cd /d C:\Windows\System32
cd
cd drivers\etc
cd
cd ..\..\..
cd
cd /d "C:\Program Files"
cd
```

**PowerShell**

```powershell
Set-Location C:\Windows\System32
(Get-Location).Path
Set-Location drivers\etc
(Get-Location).Path
Set-Location ..\..\..
(Get-Location).Path
Set-Location 'C:\Program Files'
(Get-Location).Path
```

`.Path`, sonucun yalnız yol bölümünü yazdırır. `..\..\..` üç kat yukarı çıkar: `etc`, `drivers`, `System32`. İki kabuk da aynı dört yolu gösterir:

```text
C:\Windows\System32
C:\Windows\System32\drivers\etc
C:\Windows
C:\Program Files
```

**Bash**

```bash
cd /usr/share
pwd
cd ../lib
pwd
cd -
```

Son satırı `cd -` yazar: önceki klasöre döner ve adını gösterir.

```text
/usr/share
/usr/lib
/usr/share
```

## Hız kazandıran kullanım

- Adın ilk harflerini yazıp `Tab` tuşuna bas. Boşluklu adlarda gerekli işaretleri de kabuk koyar.
- Bir yere gidip dönmek için `pushd C:\Windows`, sonra `popd` yaz. Bash'te de vardır: `pushd /etc`.
- `explorer .` bulunduğun klasörü Dosya Gezgini'nde açar. Gezgin'in adres çubuğuna `cmd` yazmak da tersini yapar.
- En yeni dosyayı CMD'de `dir /o-d` üstte, Bash'te `ls -ltr` altta gösterir.

## Sık karşılaşılan sorunlar

- **Yol bulunamadı:** Önce çalışma klasörüne bak, sonra `dir` ya da `ls` ile adı denetle.
- **`Belgeler` ya da `Masaüstü` bulunamıyor:** Gezgin bu adları Türkçe gösterir, diskteki adları `Documents` ve `Desktop` olur. OneDrive yedeklemesi açıksa `OneDrive` klasörünün içinde olabilirler. PowerShell'de `[Environment]::GetFolderPath('Desktop')` gerçek yolu yazar.
- **Tek başına `cd` yol yazmıyor:** Yalnız CMD'de yazar. PowerShell ve Bash'te `pwd` kullan.

## Kendini dene

1. Masaüstü klasörüne yalnız terminalle git, sonra ev klasörüne tek komutla dön.
2. `C:\Windows\System32` içindeyken `C:\Users` klasörüne göreli yolla geç. Linux'ta `/usr/share` içinden `/etc` klasörüne geç.
3. Ev klasöründeki gizli dosyaları listele. Kaçını tanıyorsun?

---

- **Önceki:** [Terminal nedir, nasıl açılır?](01-terminal-nedir.md)
- **Sonraki:** [Dosya oluşturma, kopyalama, silme](03-dosya-islemleri.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
