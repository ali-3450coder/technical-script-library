---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, workflow]
---

# 25. GitHub ve pull request

Bu dersin sonunda değişikliğini uzak depoya gönderecek, inceletecek ve denetimler geçince ana dala alacaksın.

## Neden önemli?

`main` herkesin kullandığı daldır. Oraya doğrudan yazdığın hata herkese gider. Pull request (PR), "bu değişikliği ana dala alalım mı?" sorusudur. Fark okunur, denetimler çalışır, sonra birleştirilir.

## Kelimeler

- **Uzak depo (remote):** Deponun başka bir yerdeki kopyası, burada GitHub. Kısa adı çoğunlukla `origin` olur.
- **Push:** Yerel commit'leri uzak depoya gönderir.
- **Pull:** Uzaktaki commit'leri alır ve bulunduğun dala katar. Yalnız almak için `git fetch` kullanılır.
- **CI:** Her PR'da kendiliğinden çalışan denetimler.
- **Fork:** Yazma iznin olmayan bir deponun kendi hesabındaki kopyası.

## Bu deponun akışı

Kurallar [Katkı](../../docs/contributing.md) sayfasında. `git` ve `gh` komutları üç terminalde aynıdır. `gh`, GitHub'ın kendi komut satırı aracıdır, ayrıca kurulur ve bir kez `gh auth login` ister.

| Sıra | İş | Komut |
| :--- | :--- | :--- |
| 1 | Dal aç | `git switch -c ders/konu-adi` |
| 2 | Değişikliği kaydet | `git add dosya.md`, `git commit -m "docs: konuyu düzelt"` |
| 3 | Dalı gönder | `git push -u origin ders/konu-adi` |
| 4 | PR aç | `gh pr create --base main` |
| 5 | Denetimleri izle | `gh pr checks --watch` |
| 6 | İnceleme isteklerini işle | Aynı dalda düzelt, `commit` ve `git push` |
| 7 | Birleştir | GitHub'daki düğme ya da `gh pr merge` |
| 8 | Yerel ana dala dön | `git switch main`, `git pull` |
| 9 | Biten dalı sil | `git branch -d ders/konu-adi` |

`-u`, yerel dalı uzaktakiyle eşler. Sonraki seferlerde `git push` yeter. `gh` kurulu değilse push sonrası terminalde çıkan bağlantıdan PR'ı tarayıcıda açabilirsin.

Bu depoya yazma iznin yoksa önce GitHub'da **Fork** düğmesine bas, kendi kopyanı `git clone` ile indir. PR'ı oradan açarsın.

### CI ne denetliyor?

[lint.yml](../../.github/workflows/lint.yml) her PR'da betiklerin sözdizimine, Linux betiklerinin çalışmasına, dosya başındaki BOM işaretine ve sayfa bağlantılarına bakar. Göndermeden önce bağlantıları kendin de denetle:

```bash
python .github/check_links.py
```

Bu komut depo kökünde çalışır. Linux'ta `python3` yaz.

Denetim kırmızıysa `gh pr checks` satırındaki bağlantıyı aç, hatayı oku, aynı dalda düzelt ve yeniden push et. PR kendiliğinden güncellenir. Yeşil denetim yalnız sorduğu soruyu yanıtlar, anlatımın doğru olduğunu kanıtlamaz.

## Uygulama

GitHub'a dokunmadan bütün akışı dene. `uzak.git` klasörü GitHub'ın, `ali` ve `ayse` klasörleri iki kişinin yerini tutar. İkisi aynı satırı değiştirir, Ali çakışmayı çözer.

**CMD**

```bat
cd /d %TEMP%
mkdir pr-deneme
cd pr-deneme
git init --bare -b main uzak.git
git clone -c user.name=Ali -c user.email=ali@example.com uzak.git ali
cd ali
echo Merhaba> selam.txt
git add selam.txt
git commit -m "docs: selami ekle"
git push -u origin main
git switch -c ders/selam
echo Merhaba dostum> selam.txt
git commit -am "docs: selami genislet"
git push -u origin ders/selam
cd ..
git clone -c user.name=Ayse -c user.email=ayse@example.com uzak.git ayse
cd ayse
echo Merhaba dunya> selam.txt
git commit -am "docs: herkese selam ver"
git push
cd ..\ali
git fetch
git merge origin/main
type selam.txt
echo Merhaba dunya ve dostum> selam.txt
git add selam.txt
git commit -m "merge: iki selami birlestir"
git push
cd ..\ayse
git pull
git merge origin/ders/selam
git push
cd ..\ali
git switch main
git pull
git branch -d ders/selam
type selam.txt
cd ..\..
rmdir /s /q pr-deneme
```

**PowerShell**

```powershell
Set-Location $env:TEMP
New-Item -ItemType Directory pr-deneme | Out-Null
Set-Location pr-deneme
git init --bare -b main uzak.git
git clone -c user.name=Ali -c user.email=ali@example.com uzak.git ali
Set-Location ali
Set-Content selam.txt 'Merhaba'
git add selam.txt
git commit -m "docs: selami ekle"
git push -u origin main
git switch -c ders/selam
Set-Content selam.txt 'Merhaba dostum'
git commit -am "docs: selami genislet"
git push -u origin ders/selam
Set-Location ..
git clone -c user.name=Ayse -c user.email=ayse@example.com uzak.git ayse
Set-Location ayse
Set-Content selam.txt 'Merhaba dunya'
git commit -am "docs: herkese selam ver"
git push
Set-Location ..\ali
git fetch
git merge origin/main
Get-Content selam.txt
Set-Content selam.txt 'Merhaba dunya ve dostum'
git add selam.txt
git commit -m "merge: iki selami birlestir"
git push
Set-Location ..\ayse
git pull
git merge origin/ders/selam
git push
Set-Location ..\ali
git switch main
git pull
git branch -d ders/selam
Get-Content selam.txt
Set-Location ..\..
Remove-Item pr-deneme -Recurse -Force
```

**Bash**

```bash
d=$(mktemp -d) && cd "$d"
git init --bare -b main uzak.git
git clone -c user.name=Ali -c user.email=ali@example.com uzak.git ali
cd ali
echo "Merhaba" > selam.txt
git add selam.txt
git commit -m "docs: selami ekle"
git push -u origin main
git switch -c ders/selam
echo "Merhaba dostum" > selam.txt
git commit -am "docs: selami genislet"
git push -u origin ders/selam
cd ..
git clone -c user.name=Ayse -c user.email=ayse@example.com uzak.git ayse
cd ayse
echo "Merhaba dunya" > selam.txt
git commit -am "docs: herkese selam ver"
git push
cd ../ali
git fetch
git merge origin/main
cat selam.txt
echo "Merhaba dunya ve dostum" > selam.txt
git add selam.txt
git commit -m "merge: iki selami birlestir"
git push
cd ../ayse
git pull
git merge origin/ders/selam
git push
cd ../ali
git switch main
git pull
git branch -d ders/selam
cat selam.txt
cd / && rm -rf "$d"
```

Beklediğin sonuçlar:

1. `git merge origin/main`, `CONFLICT` yazıp durur. Bu denemede hata beklenir.
2. Ayşe'nin son birleştirmesi, GitHub'daki **Merge** düğmesinin yerini tutar.
3. Ali `main` dalında `git pull` yapınca `Merhaba dunya ve dostum` satırını görür.

Kendi düzeltmeni göndermek istersen önceki derste açtığın dalla tablodaki 3. adımdan devam et. Bu adımlar GitHub'da herkesin görebileceği bir PR açar.

## Çakışma çözme

Aynı satır iki dalda farklı değişince Git karar veremez ve dosyaya işaret koyar:

```text
<<<<<<< HEAD
Merhaba dostum
=======
Merhaba dunya
>>>>>>> origin/main
```

Üstteki bölüm senin dalın, alttaki bölüm gelen değişikliktir.

1. `git status` ile çakışan dosyaları bul.
2. Dosyayı düzenle, doğru son hâli yaz ve üç işaret satırını da sil.
3. Betikse çalıştır, metinse baştan oku.
4. `git add`, `git commit` ve `git push` yap.

Vazgeçersen `git merge --abort` birleştirme öncesine döndürür.

## İnceleme isteme

Küçük PR daha iyi incelenir. Açıklamaya ne değişti, neden değişti ve nasıl denedin bilgisini yaz. İnceleyici satıra yorum bırakır, sen aynı dalda düzeltirsin.

Yapay zekâ ile inceletirken:

- **Sır gönderme.** Farkı paylaşmadan önce oku. Parola, anahtar, müşteri bilgisi ve özel sunucu adı olmasın.
- **Dar soru sor.** "İyi mi?" yerine "Boşluklu dosya adında bu betik nerede bozulur? Satır göster" de.
- **Kanıt iste.** Olmayan bir parametre önerebilir. Komutu yardım sayfasından doğrula ve deneme klasöründe çalıştır.
- **Önerinin farkını oku.** Testi silerek ya da hatayı susturarak "düzeltilmiş" olabilir.
- **Başkasının metnine dikkat et.** PR içindeki bir yazı yapay zekâya talimat vermeye çalışabilir. Araca birleştirme ya da silme yetkisi verme.
- **Karar sende.** Açıklayamadığın satırı birleştirme.

## Hız kazandıran kullanım

- `git diff main...HEAD` PR'da görünecek farkı göndermeden gösterir.
- `gh pr create --fill` başlığı ve açıklamayı commit'lerden doldurur.
- `gh pr checkout 12` başkasının PR'ını yerelde denemen için açar. Çalıştırmadan önce kodu oku.

## Sık karşılaşılan sorunlar

- **`rejected ... fetch first`:** Uzakta sende olmayan commit var. `git pull --no-rebase` yap, varsa çakışmayı çöz, sonra yeniden `git push` et. `--no-rebase` iki tarafı birleştirir, yazmazsan Git `Need to specify how to reconcile divergent branches` deyip durabilir. Zorla gönderme (`--force`) başkasının commit'ini silebilir.
- **`has no upstream branch`:** İlk gönderimde `-u origin dal-adi` ekle.
- **`Permission denied` ya da 403:** Depoya yazma iznin yok ya da yanlış hesaptasın. Hesabı `gh auth status` ile gör.
- **`git branch -d` dalı silmiyor:** GitHub commit'leri tek commit'e sıkıştırıp (squash) birleştirmiş olabilir. PR'ın birleştiğini gördükten sonra `-D` kullan.

## Kendini dene

1. Denemede Ayşe aynı satır yerine yeni bir dosya eklesin. Çakışma çıkıyor mu?
2. Çakışma sırasında `git merge --abort` çalıştır ve dosyanın hangi hâle döndüğünü göster.
3. lint.yml içindeki denetimlerden hangisi Windows betiklerine bakıyor, bul.

---

- **Önceki:** [Git temelleri](24-git-temelleri.md)
- **Sonraki:** [Terminalini hızlandırma](26-terminal-ayarlari.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
