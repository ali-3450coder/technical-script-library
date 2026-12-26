---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 31. Dallar, çakışma ve geçmişi düzenleme

Bu dersin sonunda çakışmayı iki tarafı da koruyarak çözecek, dağınık geçmişini paylaşmadan önce toparlayacak ve ekip geçmişini bozmadan göndereceksin.

## Neden önemli?

İki kişi aynı satırı değiştirdi, Git `CONFLICT` yazıp durdu. Panikleyen biri dosyanın kendi hâlini koyar ve öbürünün işini sessizce siler. Çakışma hata değildir. Git, kararı sana bıraktığını söyler.

## Birleştirmenin iki yolu

Dal bir commit'i gösteren etikettir (24. ders). Dal ayrıldıktan sonra `main` hiç ilerlemediyse etiketi ileri almak yeter. Buna **ileri sarma** (fast-forward) denir. İkisi de ilerlediyse Git, iki öncekisi olan bir **birleştirme commit'i** yazar:

```text
İleri sarma:            A---B---C        main, B'den C'ye kayar. Yeni commit yok.

Birleştirme commit'i:   A---B---D---M    M'nin iki öncekisi var:
                             \     /     D (main) ve C (dal).
                              C---
```

Git birleştirirken üç hâle bakar: **ortak ata** (dalların ayrıldığı commit), **bizim** taraf (bulunduğun dal) ve **onların** tarafı (gelen dal). Bir satırı yalnız bir taraf değiştirdiyse onu alır. İkisi de farklı değiştirdiyse çakışma olur.

## Uygulama

[24. dersteki](24-git-temelleri.md#uygulama) tabloyla `ders31` klasörünü aç ve içine gir. Yazma ve okumayı oradaki komutlarla yap. Bloklar üç kabukta aynıdır.

### 1. İleri sarma

`saat.txt` içine `Toplanti saat onda` yaz.

```bash
git init -b main
git config user.name "Ali"
git config user.email "ali@example.com"
git add saat.txt
git commit -m "docs: toplanti saati"
```

`yer.txt` içine `Oda bir` yaz. **Tahmin et:** `merge` yeni bir commit yazar mı?

```bash
git switch -c yer
git add yer.txt
git commit -m "docs: toplanti yeri"
git switch main
git merge yer
```

<details><summary>Beklenen çıktı</summary>

`Fast-forward` yazar. Yeni commit yoktur, `main` etiketi `yer` ile aynı commit'e gelir.

**Farklıysa:** `Already up to date` diyorsa commit'i `main` üzerinde yapmışsındır.

</details>

### 2. Çakışma çıkar

```bash
git switch -c ogle
```

`saat.txt` içine `Toplanti saat on ikide` yaz.

```bash
git commit -am "docs: saati ogleye al"
git switch main
```

`saat.txt` içine `Toplanti saat onda, cevrim ici` yaz. **Tahmin et:** Git hangi satırı seçer?

```bash
git commit -am "docs: toplanti cevrim ici"
git -c merge.conflictStyle=zdiff3 merge ogle
git status -s
```

Şimdi `saat.txt` dosyasını oku.

<details><summary>Beklenen çıktı</summary>

Hiçbirini seçmez. `UU`, iki tarafın da değiştirdiği dosyadır:

```text
<<<<<<< HEAD
Toplanti saat onda, cevrim ici
||||||| 15ecd58
Toplanti saat onda
=======
Toplanti saat on ikide
>>>>>>> ogle
```

En üstte bizim, en altta onların satırı durur. `zdiff3` ortadaki `|||||||` bölümünü, yani **ortak atayı** ekler. Varsayılan gösterimde bu bölüm yoktur ve kimin neyi değiştirdiği anlaşılmaz. Burada bir taraf saati, öbür taraf biçimi değiştirmiş.

**Farklıysa:** `unknown style 'zdiff3'` diyorsa Git sürümün 2.35'ten eski, `diff3` yaz.

</details>

### 3. Vazgeç, sonra çöz

**Tahmin et:** `--abort` sonrasında `saat.txt` hangi hâldedir?

```bash
git merge --abort
git status -s
git merge ogle
```

Çakışma yeniden çıkar. İki niyeti de koru: `saat.txt` içine `Toplanti saat on ikide, cevrim ici` yaz.

```bash
git diff --check
git add saat.txt
git commit --no-edit
git log --oneline --graph
```

<details><summary>Beklenen çıktı</summary>

`--abort`, dosyayı birleştirme öncesine, `onda, cevrim ici` hâline döndürür. Çözümden sonra:

```text
*   fa43d58 Merge branch 'ogle'
|\
| * ceb671a docs: saati ogleye al
* | d9b16eb docs: toplanti cevrim ici
|/
* 15ecd58 docs: toplanti yeri
* 3b52d91 docs: toplanti saati
```

`git diff --check`, unutulan `<<<<<<<` işaretlerini bulur, sessizse temizdir. `git add` burada "bu dosyayı çözdüm" demektir.

**Farklıysa:** `unmerged files` yazıyorsa çözdüğün dosyayı `git add` ile işaretlememişsindir. Betikte çakışma çözdüysen commit'ten önce çalıştır, iki taraf ayrı ayrı doğru, birlikte yanlış olabilir.

</details>

### 4. Rebase: dalı yeni yere taşı

**Rebase**, dalındaki commit'leri tek tek alıp başka bir commit'in üstüne yeniden yazar:

```text
önce:   A---B---D  main            sonra:  A---B---D  main
             \                                      \
              C  liste                               C'  liste   (içerik aynı, kimlik yeni)
```

```bash
git switch -c liste
```

`liste.txt` içine `Gundem` yaz.

```bash
git add liste.txt
git commit -m "docs: gundem listesi"
git switch main
```

`yer.txt` içine `Oda iki` yaz. **Tahmin et:** `gundem listesi` commit'inin kimliği aynı kalır mı?

```bash
git commit -am "docs: oda degisti"
git log --oneline -1 liste
git switch liste
git rebase main
git log --oneline --graph -2
```

<details><summary>Beklenen çıktı</summary>

```text
ea19fd6 docs: gundem listesi        (önce)
* cb9a5a2 docs: gundem listesi      (sonra)
* a8a301a docs: oda degisti
```

Kimlik değişir, çünkü önceki commit değişti. Geçmiş düz çizgidir, birleştirme commit'i yoktur.

**Farklıysa:** Çakışma çıktıysa dosyayı düzelt, `git add`, sonra `git rebase --continue`. Vazgeçmek için `git rebase --abort`. Rebase'de "bizim" ve "onların" **yer değiştirir**: bizim taraf `main` olur.

</details>

### 5. Commit'leri toparla

`liste.txt` sonuna `Butce` ekle. **Tahmin et:** Dalda sonunda kaç commit olur?

```bash
git commit -a --fixup HEAD
git log --oneline main..liste
git -c sequence.editor=: rebase -i --autosquash main
git log --oneline main..liste
```

<details><summary>Beklenen çıktı</summary>

```text
acb03ff fixup! docs: gundem listesi
cb9a5a2 docs: gundem listesi
3622ed9 docs: gundem listesi        (rebase sonrası tek commit)
```

İki commit bir olur. `--fixup`, "bu, şu commit'in düzeltmesidir" diye işaret koyar, `--autosquash` onu yerine katar.

**Farklıysa:** Bir düzenleyici açıldıysa `sequence.editor=:` bölümünü atlamışsındır. Kaydedip kapat.

</details>

### 6. Tek commit'i al

**Cherry-pick**, bir commit'in değişikliğini bulunduğun dala yeni commit olarak uygular. Düzeltmeyi eski sürüme taşırken gerekir. `main~1`, `main` dalının bir önceki commit'idir.

```bash
git switch -c eski-surum main~1
git cherry-pick -x main
git log -1
```

<details><summary>Beklenen çıktı</summary>

`docs: oda degisti` commit'i yeni kimlikle gelir. `-x`, açıklamaya `(cherry picked from commit ...)` satırını ekler, nereden geldiği unutulmaz.

**Farklıysa:** Çakışmada yol aynıdır: düzelt, `git add`, `git cherry-pick --continue` ya da `--abort`.

</details>

Bitince `cd ..` ile çık ve `ders31` klasörünü sil.

## Etkileşimli rebase

`git rebase -i HEAD~3` son üç commit'i bir düzenleyicide, eskiden yeniye listeler. Satır başındaki sözcüğü değiştirip kaydedersin:

| Sözcük | Ne yapar? |
| :--- | :--- |
| `pick` | Olduğu gibi alır. Satırların sırasını değiştirirsen commit'ler de yer değiştirir. |
| `reword` | Açıklamayı yeniden sorar |
| `squash`, `fixup` | Öncekine katar. `squash` açıklamaları birleştirir, `fixup` atar. |
| `edit` | O commit'te durur, düzeltip `git rebase --continue` dersin |
| `drop` | Commit'i çıkarır |

Betikte düzenleyici beklenmez, iş takılır. 5. adımdaki `sequence.editor=:` "listeyi olduğu gibi kabul et" demektir. Açıklama soran komutlara `--no-edit` ya da `-m` ver.

## Altın kural: paylaşılan geçmişi yeniden yazma

`rebase`, `commit --amend` ve `reset` commit'leri yenisiyle değiştirir. Başkası eskilerin üstüne iş yaptıysa onun geçmişi seninkinden ayrılır, eski commit'ler geri döner. **Yalnız sende olan ya da yalnız senin kullandığın dalı** yeniden yaz. `main` gibi ortak dalda hatayı `git revert` ile düzelt.

Kendi PR dalını toparladıysan düz `git push` reddedilir. İki zorlama vardır:

| Komut | Ne yapar? |
| :--- | :--- |
| `git push --force` | Uzakta ne varsa ezer, başkasının yeni commit'i de gider |
| `git push --force-with-lease` | Uzaktaki dal son `fetch` ile gördüğün yerdeyse yazar, değilse reddeder |

İkincisini kullan. Düzenleyicin arka planda `fetch` yapıyorsa bu güvence zayıflar. `--force-if-includes` eklersen Git, gelen commit'i yerelde işlediğini de denetler.

**Uzun yaşayan dal:** Çakışma, dalın yaşıyla büyür. Üç haftalık dal, üç haftalık farkı bir günde çözmek demektir. İşi küçük PR'lara böl, dalı günler içinde birleştir. Uzuyorsa her gün `main` dalını içine al: dal yalnız seninse `rebase`, paylaşılıyorsa `merge`.

## Hız kazandıran kullanım

- `git blame -w saat.txt` her satırı son değiştiren commit'i gösterir. Suçlu aramak için değil: kimliği `git show` ile aç, **nedenini** oku.
- `git log --oneline --graph --all` bütün dalları tek resimde çizer.
- `git merge-base main ogle` ortak atanın kimliğini verir.
- `git config --global merge.conflictStyle zdiff3` gösterimi kalıcı yapar (genel ayarı değiştirir, geri alma `--unset`).

## Sık karşılaşılan sorunlar

- **`MERGE_HEAD exists`:** Yarım bir birleştirme var. `git status` ne yapacağını yazar: bitir ya da `git merge --abort`.
- **Rebase'de aynı çakışma tekrar tekrar çıkıyor:** Her commit ayrı uygulanır. Önce commit'leri birleştir ya da `git rebase --abort` ile dönüp `merge` kullan.
- **`rejected (stale info)`:** `--force-with-lease` işini yaptı, uzakta görmediğin commit var. `git fetch`, sonra bak.
- **Rebase sonrası işin kayboldu:** Eski hâli `git reflog` içindedir, [32. ders](32-git-kurtarma.md).

## Kendini dene

1. Çakışmayı bu kez `git rebase` sırasında çıkar. `<<<<<<<` altında hangi tarafın satırı var?
2. 25. dersteki `uzak.git` düzenini kur. Ali dalını `--amend` ile değiştirsin, Ayşe aynı dala commit göndersin. `--force-with-lease` ne yapıyor? Ali `git fetch` yaptıktan sonra yine korur mu?
3. Dört dağınık commit'i `git rebase -i` ile iki anlamlı commit'e indir. `git diff eski-uc HEAD` boş çıkmalı. Eski ucu önce `git branch eski-uc` ile işaretle.

## Betik görevin

- **Görev:** Ana dala birleşmiş yerel dalları raporla, hiçbirini silme.
- **Dosya:** `scripts/git/merged-branches.ps1` ve `.sh`
- **Gereksinimler:** Depo yolunu ve ana dalın adını alır, verilmezse bulunduğun klasör ve `main`. Her dal için ad, son commit tarihi ve durumu yazar. Ana dalı ve üzerinde olduğun dalı listelemez. Depo değilse ya da ana dal yoksa anlaşılır hata ve 0'dan farklı kod verir.
- **Bitti sayılması için:**
  1. `merge` ile birleşen dalı bulur, birleşmemiş dalı "birleşmiş" diye göstermez.
  2. `squash` ile birleşmiş olabilecek dala "birleşmemiş" değil "kesinleşmedi" der.
  3. İki sürüm aynı depoda aynı dalları listeler.
  4. Çalışmadan önceki ve sonraki `git branch` çıktısı aynıdır.

<details><summary>İpuçları</summary>

- `git for-each-ref` insan için değil betik için biçimlenir: `--merged`, `--format`, `refs/heads`. Süslü `git branch` çıktısını ayrıştırma.
- Uzak eşi silinmiş dal, `upstream:track` alanında `[gone]` gösterir. Bu yalnız bir ipucudur, kanıt değildir.
- `git -C YOL` klasör değiştirmeden çalışır. `git rev-parse --verify` dalın varlığını, çıkış koduyla söyler.
- Sıra: girdiyi doğrula, birleşenleri al, kalanları ayır, biçimlendir. Geçici depoda her durumdan bir dal kur ve sına.

</details>

---

- **Önceki:** [Betikleri test etme ve CI](30-test-ci.md)
- **Sonraki:** [Git'te kaybolanı geri getirme](32-git-kurtarma.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
