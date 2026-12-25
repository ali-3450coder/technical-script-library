---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, workflow]
---

# 24. Git temelleri

Bu dersin sonunda dosyalarının geçmişini tutacak, neyin değiştiğini görecek ve hatadan geri döneceksin.

## Neden önemli?

`rapor-son.txt`, `rapor-son2.txt`, `rapor-gercekten-son.txt`. Dosyaları böyle saklayınca hangisinde neyin değiştiğini kimse hatırlamaz. Git, her kaydı tarihi ve açıklamasıyla tutar. Çalışan hâle istediğin zaman dönersin.

## Üç durak

- **Depo (repository):** Git'in izlediği klasör. Geçmiş, içindeki gizli `.git` klasöründe durur.
- **Commit:** Açıklaması olan bir kayıt noktası.
- **Dal (branch):** Ana çalışmayı bozmadan ilerlediğin ayrı bir çizgi. Ana dalın adı çoğunlukla `main` olur.

Bir değişiklik geçmişe girene kadar üç duraktan geçer:

1. **Çalışma klasörü:** Dosyayı düzenlediğin yer.
2. **Hazırlık alanı (staging):** `git add` ile bir sonraki commit için seçtiklerin.
3. **Geçmiş:** `git commit` ile kaydettiklerin.

## Komutlar

Git komutları CMD, PowerShell ve Bash'te aynıdır. Kurulu olup olmadığını `git --version` ile gör. Kurulu değilse [Program kurma ve güncelleme](../3-sysadmin/19-paket-yonetimi.md) dersindeki yolu izle, paketin adı Windows'ta `Git.Git`, Ubuntu'da `git`.

| İş | Komut |
| :--- | :--- |
| Bu klasörü depo yap | `git init -b main` |
| Durumu gör | `git status` |
| Hazırlanmamış farkı oku | `git diff` |
| Hazırlanmış farkı oku | `git diff --staged` |
| Dosyayı commit için seç | `git add not.txt` |
| Kaydet | `git commit -m "docs: notu ekle"` |
| Geçmişi oku | `git log --oneline` |
| Dal aç ve geç | `git switch -c deneme/yeni` |
| Var olan dala geç | `git switch main` |
| Dalı bulunduğun dala kat | `git merge deneme/yeni` |

Farkta `-` ile başlayan satır gitti, `+` ile başlayan satır geldi. Uzun fark ekranı kaplarsa `q` ile çık.

## Geri alma

| Durum | Komut | Ne olur? |
| :--- | :--- | :--- |
| Dosyayı bozdun, `add` yapmadın | `git restore not.txt` | Kaydetmediğin değişiklik silinir |
| Yanlış dosyayı `add` ettin | `git restore --staged not.txt` | Seçim kalkar, dosya aynı kalır |
| Yanlış commit yaptın | `git revert --no-edit HEAD` | Tersini yapan yeni bir commit eklenir |

`HEAD`, bulunduğun son commit demektir.

> [!WARNING]
> `git restore not.txt` ile silinen değişiklik geri gelmez, çünkü hiç kaydedilmedi. Önce `git diff` ile ne kaybedeceğine bak. İnternette gördüğün `git reset --hard` ise bütün dosyalarda aynı şeyi yapar.

## Uygulama

Deneme deposu aç, dalda değişiklik yap, bir hatayı geri al, sonra dalı birleştir. Ad ve e-posta yalnız bu depo için ayarlanır. Bilgisayarındaki genel Git ayarına dokunulmaz.

**CMD**

```bat
cd /d %TEMP%
git init -b main git-deneme
cd git-deneme
git config user.name "Ali"
git config user.email "ali@example.com"
echo ilk satir> not.txt
git add not.txt
git commit -m "docs: notu ekle"
git switch -c deneme/ikinci-satir
echo ikinci satir>> not.txt
git diff
git commit -am "docs: ikinci satiri ekle"
echo yanlis> not.txt
git restore not.txt
type not.txt
git switch main
git merge deneme/ikinci-satir
git log --oneline
cd ..
rmdir /s /q git-deneme
```

**PowerShell**

```powershell
Set-Location $env:TEMP
git init -b main git-deneme
Set-Location git-deneme
git config user.name "Ali"
git config user.email "ali@example.com"
Set-Content not.txt 'ilk satir'
git add not.txt
git commit -m "docs: notu ekle"
git switch -c deneme/ikinci-satir
Add-Content not.txt 'ikinci satir'
git diff
git commit -am "docs: ikinci satiri ekle"
Set-Content not.txt 'yanlis'
git restore not.txt
Get-Content not.txt
git switch main
git merge deneme/ikinci-satir
git log --oneline
Set-Location ..
Remove-Item git-deneme -Recurse -Force
```

**Bash**

```bash
d=$(mktemp -d) && cd "$d"
git init -b main
git config user.name "Ali"
git config user.email "ali@example.com"
echo "ilk satir" > not.txt
git add not.txt
git commit -m "docs: notu ekle"
git switch -c deneme/ikinci-satir
echo "ikinci satir" >> not.txt
git diff
git commit -am "docs: ikinci satiri ekle"
echo "yanlis" > not.txt
git restore not.txt
cat not.txt
git switch main
git merge deneme/ikinci-satir
git log --oneline
cd / && rm -rf "$d"
```

`git diff` eklenen satırı şöyle gösterir:

```text
@@ -1 +1,2 @@
 ilk satir
+ikinci satir
```

`git restore` sonrasında dosyada yine iki satır görmelisin. `git log` iki commit listeler. `commit -am`, Git'in zaten izlediği dosyalarda `add` ile `commit` işini birlikte yapar, yeni dosyaları almaz.

Şimdi bu kütüphanenin kendi kopyanda gerçek bir düzeltme yap:

1. `git status` ile klasörün temiz olduğunu gör.
2. `git switch -c ders/yazim-duzeltmesi` ile dal aç.
3. Derslerden birinde küçük bir yazım hatası düzelt.
4. `git diff` ile yalnız o satırın değiştiğini doğrula, sonra `add` ve `commit` yap.

Git kimliğini sorarsa yukarıdaki iki `git config` satırını kendi bilgilerinle bu depoda çalıştır. Dalı silme, sonraki derste kullanacaksın.

## Git neyi görmesin?

Depo köküne koyduğun `.gitignore` dosyası, Git'in yok sayacağı dosyaları listeler:

```text
.env
*.log
node_modules/
```

Bir dosyanın neden yok sayıldığını `git check-ignore -v hata.log` söyler. `.gitignore`, önceden commit edilmiş dosyayı izlemeyi bırakmaz. Onun için `git rm --cached hata.log` çalıştırıp commit yap, dosya diskinde kalır.

Parola ya da anahtar bir kez commit edildiyse dosyayı silmek yetmez, eski commit'te durur. Anahtarı hemen iptal edip yenisini üret.

## Hız kazandıran kullanım

- `git status -sb` durumu iki üç satıra indirir.
- `git add -p` değişiklikleri parça parça sorar, ilgisiz satırlar commit'e girmez.
- `git log --oneline -- not.txt` yalnız o dosyanın geçmişini gösterir.

## Sık karşılaşılan sorunlar

- **`not a git repository`:** Depo klasöründe değilsin. Yerini `cd` ya da `pwd` ile kontrol et.
- **`Author identity unknown`:** Ad ve e-posta ayarlı değil. `git config user.name` ve `user.email` satırlarını çalıştır.
- **`LF will be replaced by CRLF`:** Hata değil. Git, Windows satır sonuna çevireceğini söylüyor. Ayrıntısı [WSL dersinde](29-wsl.md).
- **`git diff` metin yerine `Binary files differ` diyor:** PowerShell 5.1'de `>` dosyayı UTF-16 yazar. Yerine `Set-Content` kullan.

## Kendini dene

1. Deneme deposunda bir dosyayı `add` et, sonra seçimi kaldır. `git status` çıktısını önce ve sonra karşılaştır.
2. `git revert --no-edit HEAD` çalıştır. Commit sayısı azaldı mı, arttı mı? Nedenini açıkla.
3. `*.log` kuralını ekle, bir log dosyası oluştur ve `git status` listesinde çıkmadığını göster.

---

- **Önceki:** [SSH ile uzak yönetim](../3-sysadmin/23-uzak-yonetim.md)
- **Sonraki:** [GitHub ve pull request](25-github-pr.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
