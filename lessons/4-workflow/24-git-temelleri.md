---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 24. Git temelleri

Bu dersin sonunda Git'in içeride ne tuttuğunu bilecek, dosyalarının geçmişini saklayacak ve hatadan geri döneceksin.

## Neden önemli?

`rapor-son.txt`, `rapor-son2.txt`, `rapor-gercekten-son.txt`. Hangisinde neyin değiştiğini bir hafta sonra kimse hatırlamaz. Git tek dosya adıyla bütün eski hâlleri, tarihi ve nedenini tutar. İnternet gerekmez, her şey kendi bilgisayarındadır.

## Git'in üç fikri

Komutları ezberleme, bu resmi aklında tut:

```text
C1 <--- C2 <--- C3        commit: projenin o anki fotoğrafı
                ^
               main       dal: bir commit'i gösteren etiket
                ^
               HEAD       bulunduğun yer
```

- **Commit** (kayıt) bir **anlık görüntüdür**: izlenen bütün dosyaların o anki hâlini, yazarı, tarihi ve açıklamayı tutar. Değişmeyen dosya yeniden saklanmaz, eskisi kullanılır. Her commit **bir öncekini gösterir**, geçmiş bu zincirdir.
- Commit'in adı, içeriğinden hesaplanan bir özettir (16. ders): `3f2a9c1` gibi. İçerik değişirse ad da değişir. Bu yüzden commit düzeltilmez, yerine yenisi yazılır.
- **Dal** (branch) dosyaların kopyası değildir. Bir commit'i gösteren etikettir, yeni commit'te kendiliğinden ilerler. Ana dalın adı çoğunlukla `main` olur.
- **HEAD** nerede olduğundur. Çoğunlukla bir dalı, o da son commit'i gösterir. `HEAD~1` bir öncekidir.

**Depo** (repository), içinde gizli `.git` klasörü olan klasördür. Bütün geçmiş, etiketler ve ayarlar oradadır. `.git` silinirse dosyalarının son hâli kalır, bütün geçmiş ve dallar gider. Tek kopya oysa geri gelmez. Uzak kopyayı bir sonraki derste kuracaksın.

## Üç alan

```text
çalışma klasörü  --git add-->  hazırlık alanı  --git commit-->  geçmiş
(düzenlediğin)                 (seçtiklerin)                    (.git içinde)
```

**Hazırlık alanı** (staging) neden var? Aynı anda bir hatayı düzeltip bir başlığı değiştirmiş olabilirsin. Yalnız düzeltmeyi seçersin, iki iş iki ayrı kayıt olur.

## İlk kurulum

`git --version` sürüm yazmıyorsa [19. dersteki](../3-sysadmin/19-paket-yonetimi.md) yolla kur: Windows'ta `Git.Git`, Ubuntu'da `git`. Git komutları CMD, PowerShell ve Bash'te aynıdır, bu yüzden aşağıda tek ortak blok var. CMD'de `#` ile başlayan satırı yazma.

Her commit adını ve e-postanı taşır. Bir kez tanıt:

```bash
# Sistemi değiştirir
git config --global user.name "Ali"
git config --global user.email "ali@example.com"
git config --global init.defaultBranch main
git config --global --list
```

`--global`, hesabındaki bütün depolar demektir. Yazmazsan ayar yalnız o depoda geçerli olur ve geneli ezer. Son ayar yeni depoların ilk dalını `main` yapar. Önceden ayarın varsa `git config --global user.name` eski değeri gösterir, not al. Geri alma: `git config --global --unset user.name`, öbürleri için de aynısı.

> [!WARNING]
> GitHub'a gönderdiğin commit'teki e-postayı herkes okuyabilir. Gizlemek için GitHub'da **Settings > Emails** altında **Keep my email addresses private** seçeneğini aç ve orada gösterilen `12345678+ali@users.noreply.github.com` biçimindeki adresi `user.email` yap. Yanındaki **Block command line pushes that expose my email** yanlışlıkla göndermeyi engeller. Bunu ilk commit'ten önce yap, eski commit'ler eski adresi taşır.

## Uygulama

Kabuklar yalnız dosya yazmada ayrılır. Adımlarda "yaz", "ekle", "oku" gördüğünde bu tabloyu kullan:

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Klasörü aç | `mkdir "%TEMP%\ders24"` | `mkdir $env:TEMP\ders24` | `d=$(mktemp -d)` |
| İçine gir | `cd /d "%TEMP%\ders24"` | `cd $env:TEMP\ders24` | `cd "$d"` |
| Yaz (eskisi silinir) | `echo metin>not.txt` | `Set-Content not.txt 'metin'` | `echo 'metin' > not.txt` |
| Sona ekle | `echo metin>>not.txt` | `Add-Content not.txt 'metin'` | `echo 'metin' >> not.txt` |
| Oku | `type not.txt` | `Get-Content not.txt` | `cat not.txt` |
| Klasörü sil | `rmdir /s /q ad` | `Remove-Item ad -Recurse -Force` | `rm -rf -- "$d"` |

Önce klasörü aç ve içine gir. Bütün adımları aynı terminalde sırayla yap. Kısa kimlikler (`3f2a9c1`) sende farklı çıkar.

### 1. Depoyu aç, ilk fotoğrafı çek

`not.txt` içine `ilk satir` yaz. **Tahmin et:** `git init` dosyayı kendiliğinden kaydeder mi?

```bash
git init -b main
git config user.name "Ali"
git config user.email "ali@example.com"
git status -s
```

Şimdi seç, kaydet ve geçmişe bak:

```bash
git add not.txt
git commit -m "docs: notu ekle"
git log --oneline
```

<details><summary>Beklenen çıktı</summary>

```text
?? not.txt
[main (root-commit) 19330be] docs: notu ekle
 1 file changed, 1 insertion(+)
 create mode 100644 not.txt
19330be docs: notu ekle
```

Kaydetmez. `??`, "bu dosyayı görüyorum ama izlemiyorum" demektir. Buradaki kimlik yalnız deneme deposunda geçerlidir.

**Farklıysa:** `not a git repository` yazıyorsa deneme klasöründe değilsin.

</details>

### 2. Seçtiğin ile seçmediğini ayır

`not.txt` sonuna `ikinci satir` ekle. **Tahmin et:** `git add` sonrasında düz `git diff` ne gösterir?

```bash
git diff
git add not.txt
git diff
git diff --staged
```

<details><summary>Beklenen çıktı</summary>

İlk ve son komut aynı farkı, ortadaki hiçbir şey göstermez:

```text
@@ -1 +1,2 @@
 ilk satir
+ikinci satir
```

`git diff` çalışma klasörünü hazırlık alanıyla, `--staged` hazırlık alanını son commit ile karşılaştırır. `+` gelen, `-` giden satırdır. Uzun farktan `q` ile çıkılır.

**Farklıysa:** `Binary files differ` görürsen dosyayı PowerShell'de `>` ile yazmışsındır. Tablodaki `Set-Content` komutunu kullan.

</details>

### 3. Commit'in içine bak

**Tahmin et:** İkinci commit, ilkini nasıl bilir?

```bash
git commit -m "docs: ikinci satiri ekle"
git cat-file -p HEAD
```

<details><summary>Beklenen çıktı</summary>

```text
tree fd299759eb55b8d3b849c40d94ebfb9c33f3c386
parent 19330be0bdfdc657b983058fdea8096481ba683d
author Ali <ali@example.com> 1798243275 +0300
committer Ali <ali@example.com> 1798243275 +0300

docs: ikinci satiri ekle
```

`tree` dosyaların fotoğrafı, `parent` önceki commit'tir. Zincir budur.

**Farklıysa:** `nothing to commit` yazıyorsa 2. adımdaki `git add` atlanmıştır.

</details>

### 4. Hatayı geri al

`not.txt` içine `yanlis` yaz. **Tahmin et:** `restore` dosyayı nereden getirir, `revert` commit sayısını azaltır mı?

```bash
git status -s
git restore not.txt
git revert --no-edit HEAD
git log --oneline
```

<details><summary>Beklenen çıktı</summary>

```text
 M not.txt
70dfba0 Revert "docs: ikinci satiri ekle"
c444c78 docs: ikinci satiri ekle
19330be docs: notu ekle
```

`restore`, kaydedilmemiş `yanlis` satırını atıp hazırlık alanındaki içeriği getirir. `revert` geçmişi silmez, son commit'in tersini yapan **yeni** bir commit ekler. `not.txt` tek satıra döner.

**Farklıysa:** `your local changes would be overwritten` diyorsa `yanlis` satırını `git add` ile seçmişsindir. `git restore --staged not.txt` ile seçimi kaldır, bloğu yinele.

</details>

### 5. Dalın etiket olduğunu gör

```bash
git switch -c deneme
```

`not.txt` sonuna `dal satiri` ekle. **Tahmin et:** `main` dalına dönünce bu satır dosyada durur mu?

```bash
git commit -am "docs: dal satirini ekle"
git switch main
git log --oneline --all
```

`not.txt` dosyasını oku, sonra dalı `main` içine kat:

```bash
git merge deneme
git branch -d deneme
```

<details><summary>Beklenen çıktı</summary>

```text
7d62e39 docs: dal satirini ekle
70dfba0 Revert "docs: ikinci satiri ekle"
c444c78 docs: ikinci satiri ekle
19330be docs: notu ekle
```

Dal değiştirince Git, dosyaları o commit'in fotoğrafına çevirir: satır görünmez. `merge` sonrası gelir. `branch -d` yalnız etiketi siler, commit `main` üzerinden erişilir kalır. `-am`, izlenen dosyalarda `add` ile `commit` işini birlikte yapar, yeni dosyayı almaz.

**Farklıysa:** `not fully merged` uyarısı, birleştirmenin atlandığını söyler. Dalı silme, `git merge deneme` çalıştır.

</details>

### 6. Git neyi görmesin?

`hata.log` içine `deneme` yaz. `.gitignore` içine `*.log` yaz. **Tahmin et:** `git status` hangi dosyaları listeler?

```bash
git status -s
git check-ignore -v hata.log
```

<details><summary>Beklenen çıktı</summary>

```text
?? .gitignore
.gitignore:1:*.log      hata.log
```

`.gitignore` görünür, çünkü kurallar da projenin parçasıdır, onu da commit et. İkinci komut dosyayı hangi kuralın gizlediğini söyler.

**Farklıysa:** `hata.log` listedeyse kural dosyasının adı `.gitignore.txt` olmuş olabilir.

</details>

Bitince üst klasöre çık (`cd ..`) ve açtığın deneme klasörünü (`ders24` ya da `"$d"`) tablodaki komutla sil.

## İyi commit

- **Tek iş:** Açıklamaya "ve" yazman gerekiyorsa iki commit yap.
- **Neden:** Farkı Git zaten gösterir. İlk satıra kısaca ne yaptığını, gerekirse ikinci bir `-m` ile nedenini yaz.
- **Tür öneki:** Bu depo `feat:` (yenilik), `fix:` (düzeltme), `docs:` (belge), `chore:` (bakım) kullanır. `düzeltme`, `son hali` gibi açıklamalar altı ay sonra bir şey anlatmaz.
- **Sır girmesin:** `.env`, anahtar ve parola dosyalarını baştan `.gitignore` içine yaz. Commit edilen sır, dosya silinse de eski fotoğrafta durur. Ne yapacağın [32. derste](32-git-kurtarma.md).

`.gitignore`, önceden izlenen dosyayı bırakmaz. `git rm --cached hata.log` ve commit gerekir, dosya diskinde kalır.

## Hangi geri alma?

| Durum | Komut | Ne olur? |
| :--- | :--- | :--- |
| Dosyayı bozdun, `add` yapmadın | `git restore not.txt` | Değişiklik **kalıcı** silinir, önce `git diff` ile bak |
| Yanlış dosyayı `add` ettin | `git restore --staged not.txt` | Seçim kalkar, dosya aynı kalır |
| Commit yanlış | `git revert --no-edit HEAD` | Tersini yapan commit eklenir |

Bütün komutlar tek sayfada: [Git ve GitHub rehberi](../../reference/git.md).

## Hız kazandıran kullanım

- `git status -sb` dalı ve durumu iki üç satırda gösterir.
- `git add -p` değişiklikleri parça parça sorar: `y` al, `n` atla, `q` bırak.
- `git log -p -- not.txt` yalnız o dosyanın geçmişini farklarıyla gösterir.
- `git show 3f2a9c1` tek commit'in açıklamasını ve farkını açar.

## Sık karşılaşılan sorunlar

- **`Author identity unknown`:** Kimlik ayarlı değil. "İlk kurulum" bölümünü uygula.
- **`LF will be replaced by CRLF`:** Hata değil, satır sonu uyarısıdır. Ayrıntısı [29. derste](29-wsl.md).
- **Commit yazınca bir düzenleyici açıldı:** `-m` yazmamışsındır. Vim ise `Esc`, `:q!` ve Enter ile çık, commit yapılmaz.
- **`dubious ownership`:** Klasörün sahibi başka bir hesap. Senin değilse içindekini çalıştırma, seninse iletideki `safe.directory` satırını uygula.

## Kendini dene

1. Bir dosyada iki ayrı yeri değiştir, `git add -p` ile yalnız birini kaydet. `git diff` neyi gösteriyor?
2. `git revert --no-edit HEAD` komutunu art arda iki kez çalıştır. Dosya neden ilk hâline döndü?
3. **Gerçek iş:** 8. dersten beri yazdığın betikleri `betiklerim` adlı kalıcı bir klasöre topla. Orayı depo yap, `.gitignore` ekle, her betiği ayrı commit ile kaydet. Sonraki derste bunu GitHub'a koyacaksın. Ölçüt: `git status -s` boş, `git log --oneline` her satırda tek işi anlatıyor.

---

- **Önceki:** [SSH ile uzak yönetim](../3-sysadmin/23-uzak-yonetim.md)
- **Sonraki:** [GitHub ve pull request](25-github-pr.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
