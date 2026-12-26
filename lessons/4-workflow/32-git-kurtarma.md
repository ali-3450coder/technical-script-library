---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, workflow]
---

# 32. Git'te kaybolanı geri getirme

Bu dersin sonunda "bozdum, nasıl dönerim?" sorusuna panikle değil doğru komutla yanıt verecek, neyin geri gelmeyeceğini de bileceksin.

## Neden önemli?

Yanlış dalda `reset --hard` yazdın, üç saatlik iş ekrandan silindi. Çoğu kişi burada klasörü silip depoyu yeniden indirir ve işini **asıl o anda** kaybeder. Oysa commit edilmiş iş neredeyse her zaman hâlâ oradadır.

## Git neden kolay kaybetmez?

`reset`, `rebase`, `branch -D` commit'leri silmez, **etiketleri** oynatır. Etiketi kalmayan commit `git log` çıktısında görünmez ama `.git` içinde durur:

```text
önce:   A---B---C  main          sonra:  A---B  main
                                              \
        git reset --hard HEAD~1                C   etiketsiz, ama duruyor
```

**Reflog**, HEAD'in ve dalların bulunduğu yerlerin yerel günlüğüdür. C'nin kimliğini oradan bulur, yeniden etiketlersin. Kayıtlar varsayılan olarak 90 gün, hiçbir dala bağlı olmayanlar 30 gün tutulur. Reflog yalnız senin bilgisayarındadır, `push` ve `clone` ile taşınmaz.

**İlk kural:** Dur. `git status` ve `git reflog` ile bak, bulunduğun yeri `git branch yedek` ile işaretle, sonra dene. Kaydedilmemiş işin varsa önce klasörü kopyala.

## Karar tablosu

| Ne oldu? | Komut | Dikkat |
| :--- | :--- | :--- |
| Dosyayı bozdum, `add` yok | `git restore dosya` | Kaydedilmemiş hâli kalıcı gider |
| Son commit'in açıklaması ya da bir dosyası eksik | `git commit --amend` | Yalnız gönderilmediyse |
| Son commit erken oldu, iş kalsın | `git reset --soft HEAD~1` | Yalnız gönderilmediyse |
| Yanlış commit gönderildi | `git revert KIMLIK` | Geçmişi bozmaz |
| Yanlış dala commit yaptım | `git branch yeni`, sonra `git reset --hard HEAD~1` | Yalnız gönderilmediyse; önce `git status` boş olsun |
| `reset`, `rebase`, `amend` sonrası pişmanım | `git reflog`, `git reset --hard KIMLIK` | Önceki yerin kimliğini açıklamasından tanı. Kaydedilmemiş iş gider |
| Dalı sildim | `git branch ad KIMLIK` | Kimlik `git reflog` içinde |
| Eski bir dosya lazım | `git restore --source KIMLIK dosya` | Yalnız o dosya değişir |
| `detached HEAD` yazıyor | `git switch -c ad` | Dal açmadan ayrılma |
| İş yarım, acil başka iş var | `git stash push -m "neden"` | Uzun süre bırakma |

Seçim sorusu tektir: **commit başkasına ulaştı mı?** Ulaştıysa `revert`, yeni commit ekler. Ulaşmadıysa `reset` ya da `--amend`, geçmişi yeniden yazar.

## `reset` neyi değiştirir?

`git reset`, dal etiketini geri taşır. Seçenek, 24. dersteki üç alanın kaçına dokunacağını belirler:

| | Dal etiketi | Hazırlık alanı | Çalışma klasörü | Sonuç |
| :--- | :--- | :--- | :--- | :--- |
| `--soft` | taşınır | kalır | kalır | Değişiklik seçili bekler |
| `--mixed` (varsayılan) | taşınır | **değişir** | kalır | Değişiklik dosyada, seçim kalkmış |
| `--hard` | taşınır | **değişir** | **değişir** | İzlenen dosyalardaki kaydedilmemiş her şey gider |

## Uygulama

[24. dersteki](24-git-temelleri.md#uygulama) tabloyla `ders32` klasörünü aç ve içine gir. Bloklar üç kabukta aynıdır. Kimliği kendi çıktından al.

### 1. Kur ve son commit'i düzelt

`rapor.txt` içine `birinci surum` yaz.

```bash
git init -b main
git config user.name "Ali"
git config user.email "ali@example.com"
git add rapor.txt
git commit -m "docs: raporu ekle"
```

`rapor.txt` sonuna `ikinci surum` ekle. **Tahmin et:** `--amend` eski commit'i siler mi?

```bash
git commit -am "docs: ikinic"
git commit --amend -m "docs: ikinci surum"
git log --oneline
git reflog
```

<details><summary>Beklenen çıktı</summary>

```text
69c0561 docs: ikinci surum
2e3340c docs: raporu ekle

69c0561 HEAD@{0}: commit (amend): docs: ikinci surum
4488c70 HEAD@{1}: commit: docs: ikinic
2e3340c HEAD@{2}: commit (initial): docs: raporu ekle
```

`log` iki commit gösterir, yazım hatalı olanı `reflog` hâlâ bilir. `HEAD@{1}`, "HEAD'in bir önceki yeri" demektir.

**Farklıysa:** Düzenleyici açıldıysa `-m` atlanmıştır.

</details>

### 2. `soft` ve `mixed`

**Tahmin et:** `M` harfi iki çıktıda aynı sütunda mı?

```bash
git reset --soft HEAD~1
git status -s
git reset
git status -s
git commit -am "docs: ikinci surum"
```

<details><summary>Beklenen çıktı</summary>

Önce `M  rapor.txt` (sol sütun, seçili), sonra ` M rapor.txt` (sağ sütun, seçilmemiş). Dosyanın içi hiç değişmez.

**Farklıysa:** Çıktı boşsa `--hard` yazmışsındır, 3. adımdaki yolla dön.

</details>

### 3. `hard` ve geri dönüş

```bash
git reset --hard HEAD~1
git log --oneline
git reflog -3
```

`rapor.txt` dosyasını oku. **Tahmin et:** İkinci satır geri gelir mi?

```bash
git reset --hard "HEAD@{1}"
git log --oneline
```

<details><summary>Beklenen çıktı</summary>

```text
2e3340c HEAD@{0}: reset: moving to HEAD~1
5f4595b HEAD@{1}: commit: docs: ikinci surum
2e3340c HEAD@{2}: reset: moving to HEAD
```

Gelir, çünkü commit edilmişti. Tırnak PowerShell için gereklidir, `@{` orada özel anlam taşır.

**Farklıysa:** Araya başka komut girdiyse sıra kayar. Numara yerine satırın başındaki kimliği yaz. `rebase` tek işte birçok satır yazar, orada da kimlik kullan.

</details>

### 4. Yarım iş ve eski dosya

`rapor.txt` sonuna `yarim is` ekle. **Tahmin et:** `stash` sonrasında dosyada bu satır durur mu?

```bash
git stash push -m "yarim rapor"
git status -s
git stash list
git stash pop
```

Yarım satırı bilerek at, sonra dosyanın yalnız kendisini bir önceki commit'teki hâline getir:

```bash
git restore rapor.txt
git restore --source HEAD~1 rapor.txt
git diff
git restore rapor.txt
```

<details><summary>Beklenen çıktı</summary>

`stash` sonrası durum boştur, listede `stash@{0}: On main: yarim rapor` vardır, `pop` satırı geri getirir. İzlenmeyen yeni dosyalar için `-u` eklenir. `pop` çakışırsa kayıt listeden düşmez. İkinci blokta `git diff`, `-ikinci surum` gösterir ama `git log` aynı kalır: dal oynamadı. Eski hâli isteseydin `add` ve `commit` yapardın.

**Farklıysa:** `No local changes to save` dosyanın kaydedilmediğini ya da yeni olduğunu söyler.

</details>

### 5. Hatayı getiren commit'i bul

**Bisect**, geçmişi ikiye bölerek arar (50. dersteki "daralt" adımı). 1000 commit'te yaklaşık 10 deneme yeter. `durum.txt` içine `calisiyor` yaz.

```bash
git add durum.txt
git commit -m "feat: durum"
git tag saglam
git commit --allow-empty -m "docs: bir"
```

`durum.txt` içine `bozuk` yaz.

```bash
git commit -am "feat: hizlandir"
git commit --allow-empty -m "docs: iki"
git commit --allow-empty -m "docs: uc"
```

**Tahmin et:** Git hangi commit'i suçlar?

```bash
git bisect start HEAD saglam
git bisect run git grep -q calisiyor durum.txt
git bisect reset
```

<details><summary>Beklenen çıktı</summary>

`... is the first bad commit` satırı (yeni Git'te `first 'bad' commit`) ve altında `feat: hizlandir`. `run` ardındaki komut 0 verirse commit sağlam, 1-127 arası verirse bozuk sayılır, 125 "sınanamıyor, atla" demektir. Kendi test betiğini buraya yazarsın. `bisect reset` başladığın dala döndürür.

**Farklıysa:** `git bisect start` önce **bozuk**, sonra **sağlam** commit'i ister, sırayı denetle.

</details>

## Ayrık HEAD

`git switch --detach KIMLIK`, HEAD'i dala değil doğrudan commit'e bağlar (**detached HEAD**). Eski sürüme bakmak için iyidir. Orada yaptığın commit'i hiçbir dal göstermez, başka dala geçince etiketsiz kalır. İşin varsa `git switch -c ad`, yoksa `git switch main`.

## Geri gelmeyenler

| Kayıp | Neden? |
| :--- | :--- |
| Hiç `add` edilmemiş değişiklik (`restore`, `reset --hard` sonrası) | Git içeriği hiç görmedi |
| `git clean -f` ile silinen yeni dosyalar | İzlenmiyordu. Önce `git clean -n` ile prova yap |
| `.git` klasörü, uzak kopya yoksa | Geçmişin kendisiydi |
| Süresi geçmiş etiketsiz commit'ler | `git gc` temizliği atar |

`add` edilip commit edilmeyen içerik arada kalır: adı kaybolur, içeriği bir süre bulunabilir. Şansın düzenleyicinin yerel geçmişi ya da yedektir (21. ders). Ders açık: sık commit et, gönder. Dağınıklığı 31. dersteki gibi sonra toplarsın.

## Gönderilmiş sır

Parola ya da anahtar GitHub'a gittiyse sıra önemlidir. Commit'i silmek ilk iş değildir, çünkü birisi çoktan almış olabilir.

1. **İptal et:** Anahtarı veren yerde hemen geçersiz kıl, yenisini üret. Sızıntıyı bitiren tek adım budur.
2. **Bak:** Hizmetin kayıtlarında anahtarın kullanılıp kullanılmadığını denetle.
3. **Koddan çıkar:** Sırrı ortam değişkenine taşı, dosyayı `.gitignore` içine yaz, commit et.
4. **Geçmişi temizle, yalnız gerekiyorsa:** Kişisel veri gibi iptal edilemeyen bilgi için `git filter-repo --sensitive-data-removal` (dosya için `--path ... --invert-paths` ya da metin için `--replace-text` ile) kullanılır (ayrıca kurulur). Bütün kimlikler değişir, ekiple anlaşmadan yapma. Fork'larda, başkalarının kopyalarında ve GitHub'ın önbelleğinde kalabilir, sonuncusu için GitHub Support gerekir.

Henüz göndermediysen commit'i `--amend` ya da `rebase -i` ile gönderilmeden düzelt ve `git log -p` ile doğrula.

## Kurtarma tatbikatı

Beş arıza kur, ölçütü sağlayana kadar uğraş. Aynı `ders32` klasöründe devam et. Yanıt verilmez, ipuçları en alttadır, takılınca aç. Önce ortak başlangıç:

### Tatbikat 0. Hazırlık

`ayar.txt` içine `dil=tr` yaz. `notlar.txt` içine `onemli notlar` yaz.

```bash
git add ayar.txt notlar.txt
git commit -m "feat: ayar ve notlar"
```

### Tatbikat 1. Kaybolan commit

```bash
git mv notlar.txt arsiv.txt
git commit -m "chore: notlari arsivle"
git reset --hard HEAD~1
```

**Ölçüt:** `arsiv.txt` yerinde, `git log --oneline -1` satırında `notlari arsivle` yazıyor.

### Tatbikat 2. Silinen dal

```bash
git switch -c ozellik
git mv ayar.txt ayarlar.txt
git commit -m "feat: ayar adini degistir"
git switch main
git branch -q -D ozellik
```

**Ölçüt:** `git log --oneline main..ozellik` tek satır gösteriyor ve `main` değişmemiş.

### Tatbikat 3. Dalsız commit

```bash
git switch --detach
git mv rapor.txt rapor-son.txt
git commit -m "docs: raporu adlandir"
git switch main
```

**Ölçüt:** Commit `kurtarilan` adlı dalda duruyor, `git status -sb` ilk satırda `main` yazıyor.

### Tatbikat 4. Geçmişte silinen dosya

```bash
git rm ayar.txt
git commit -m "chore: temizlik"
git mv durum.txt durum-son.txt
git commit -m "chore: durumu adlandir"
```

**Ölçüt:** `ayar.txt` geri gelmiş ve commit edilmiş, `durumu adlandir` commit'i geçmişte duruyor.

### Tatbikat 5. Commit edilmemiş iş

`taslak.txt` içine `uc saatlik is` yaz.

```bash
git add taslak.txt
git reset --hard
```

**Ölçüt:** `taslak.txt` içinde yine `uc saatlik is` yazıyor. Reflog neden işe yaramıyor, açıkla.

<details><summary>İpuçları (önce kendin dene)</summary>

1. HEAD bir adım önce neredeydi? Bu günlüğü tutan komuta bak.
2. Dal bir etiketti. Commit'in kimliğini açıklamasından tanı, etiketi yeniden yapıştır. `reset` gerekmez.
3. Git ayrılırken bir uyarı yazdı, içinde gereken komut da var. Ekran kapandıysa ikinci tatbikattaki yolu izle.
4. `git log --oneline -- ayar.txt` dosyaya dokunan commit'leri listeler. Silen commit'te dosya yoktur, **bir öncekinde** vardır.
5. `git add` içeriği `.git` içine yazmıştı. `git fsck --lost-found` sahipsiz içerikleri `.git/lost-found/other` klasörüne çıkarır. `git show KIMLIK` ile bak, doğru dosyayı kopyala.

</details>

Bitince `cd ..` ile çık ve `ders32` klasörünü sil. Ertesi gün beşini bakmadan yeniden yap.

## Hız kazandıran kullanım

- `git reflog --date=relative` "ne kadar önce" bilgisini gösterir.
- `git reflog show main` yalnız o dalın hareketlerini listeler.
- `git log -S "dil=tr" --oneline` bu metnin eklendiği ya da çıktığı commit'leri bulur.
- `git switch -` önceki dala döner.

## Sık karşılaşılan sorunlar

- **`reflog` boş ya da kısa:** Depo yeni indirilmiştir. Reflog, işi yaptığın bilgisayardadır.
- **`Your local changes would be overwritten`:** Git seni koruyor. Önce commit et ya da `stash` yap.
- **Birleştirme commit'inde `revert` hata veriyor:** `-m 1` ekle, "ilk öncekini koru" demektir.
- **`stash drop` yaptım:** Kayıt etiketsiz bir commit'tir. `git fsck --no-reflogs` ile bul, `git stash apply KIMLIK` ile uygula.

## Kendini dene

1. `git reset --soft HEAD~3` ve ardından tek `commit`, 31. dersteki hangi işin kısa yoludur?
2. `revert` ettiğin bir dalı yeniden birleştirince değişiklikler neden gelmez? Provada dene.
3. Seviye sınavındaki soruyu yanıtla: kendi projende şu an geri getiremeyeceğin ne var? `git status -s` ve `git log --oneline "@{upstream}.."` çıktısıyla göster.

---

- **Önceki:** [Dallar, çakışma ve geçmişi düzenleme](31-git-dal-cakisma.md)
- **Sonraki:** [PowerShell 7 ile 5.1 yan yana](33-powershell-7.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
