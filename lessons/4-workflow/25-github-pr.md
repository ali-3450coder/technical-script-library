---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, workflow]
---

# 25. GitHub ve pull request

Bu dersin sonunda kendi projeni GitHub'a koyacak, değişikliğini inceletip ana dala alacak ve başkasının projesine katkı gönderebileceksin.

## Neden önemli?

Geçmişin tek kopyası dizüstündeyse disk bozulunca o da gider. Uzak kopya hem yedektir hem ortak çalışma yeridir. Ekipte ise `main` herkesin kullandığı daldır: oraya doğrudan yazdığın hata herkese gider. **Pull request** (PR), "bu dalı ana dala alalım mı?" sorusudur. Fark okunur, denetimler çalışır, sonra birleştirilir.

## Uzak depo nasıl çalışır?

```text
Senin bilgisayarın                         GitHub (origin)
main         ---> C3                       main ---> C2
origin/main  ---> C2
                     --- git push  --->    C3 gider, main ilerler
                     <-- git fetch ---     yeni commit'ler gelir, origin/main ilerler
```

- **Uzak depo** (remote), aynı deponun başka yerdeki tam kopyasıdır. Kısa adı çoğunlukla `origin` olur.
- **`origin/main`**, "GitHub'daki `main` son baktığımda buradaydı" diyen yerel bir işarettir. Kendiliğinden yenilenmez.
- **`git fetch`** yenilikleri indirir, yalnız bu işareti ilerletir. Dosyalarına dokunmaz.
- **`git pull`** ise `fetch` yapar, sonra gelenleri bulunduğun dala katar. Dosyaların değişir.
- **`git push`** commit'lerini gönderir. Uzakta sende olmayan commit varsa reddedilir.

## Uygulama 1: GitHub'sız prova

`uzak.git` klasörü GitHub'ın, `ali` ve `ayse` klasörleri iki kişinin yerini tutar. `--bare`, içinde çalışılmayan, yalnız geçmişi tutan depo açar.

[24. dersteki](24-git-temelleri.md#uygulama) tabloyla `ders25` klasörünü aç ve içine gir. Yazma ve okumayı da oradaki komutlarla yap. Bloklar üç kabukta aynıdır.

### 1. İlk gönderim

```bash
git init --bare -b main uzak.git
git clone -c user.name=Ali -c user.email=ali@example.com uzak.git ali
cd ali
```

`selam.txt` içine `Merhaba` yaz. **Tahmin et:** `commit` sonrasında dosya `uzak.git` içinde midir?

```bash
git add selam.txt
git commit -m "docs: selami ekle"
git push -u origin main
git status -sb
git remote -v
```

<details><summary>Beklenen çıktı</summary>

`git status -sb` satırı `## main...origin/main` olur: iki işaret aynı yerde. Commit yalnız yereldir, `push` olmadan gitmez. `-u` yerel dalı uzaktakiyle eşler, sonraki seferlerde `git push` yeter. `remote -v` alma ve gönderme adresini yazar.

**Farklıysa:** `src refspec main does not match any` henüz commit olmadığını ya da dalın adının farklı olduğunu söyler.

</details>

### 2. Ayşe değişiklik gönderir

```bash
cd ..
git clone -c user.name=Ayse -c user.email=ayse@example.com uzak.git ayse
cd ayse
```

`selam.txt` sonuna `Ben Ayse` ekle.

```bash
git commit -am "docs: Ayse kendini tanitir"
git push
```

### 3. `fetch` ile `pull` farkı

**Tahmin et:** `git fetch` sonrasında Ali'nin `selam.txt` dosyasında kaç satır olur?

```bash
cd ../ali
git fetch
git status -sb
git log --oneline main..origin/main
```

`selam.txt` dosyasını oku, sonra gelenleri al:

```bash
git pull
```

`selam.txt` dosyasını yeniden oku.

<details><summary>Beklenen çıktı</summary>

```text
## main...origin/main [behind 1]
6851d25 docs: Ayse kendini tanitir
```

`behind 1`, uzakta sende olmayan bir commit var demektir. Dosya `fetch` sonrası tek, `pull` sonrası iki satırdır. `main..origin/main`, "ikincide olup birincide olmayanlar" diye okunur.

**Farklıysa:** `behind` görünmüyorsa 2. adımdaki `git push` başarısız olmuştur.

</details>

### 4. Dal gönder, birleştir, temizle

```bash
git switch -c ders/selam
```

`selam.txt` sonuna `Hos geldiniz` ekle ve dalı gönder:

```bash
git commit -am "docs: karsilama ekle"
git push -u origin ders/selam
```

GitHub'da burada PR açılırdı. İnceleyen Ayşe farkı okur ve birleştirir:

```bash
cd ../ayse
git fetch
git diff main...origin/ders/selam
git merge --no-ff --no-edit origin/ders/selam
git push
```

**Tahmin et:** Ali'nin yerel `main` dalı şu anda yeni mi?

```bash
cd ../ali
git switch main
git pull
git branch -d ders/selam
git push origin --delete ders/selam
```

<details><summary>Beklenen çıktı</summary>

`git pull` olmadan eskidir, sonra üç satır gelir. Dal hem yerelde hem uzakta silinir, commit'leri `main` içinde kalır. Üç noktalı `main...dal`, dalın ayrıldığı yerden beri eklediğini gösterir. PR sayfasındaki fark budur.

**Farklıysa:** `not yet merged to HEAD` uyarısı çıktıysa `git pull` atlanmıştır. Dal yine silinir, çünkü commit'leri uzaktaki eşinde vardır. `git pull` çalıştır, satırlar gelir.

</details>

Bitince `cd ../..` ile çık ve `ders25` klasörünü sil.

## Uygulama 2: İlk projen GitHub'da

Buradan sonrası gerçektir. CMD'de `#` ile başlayan satırı yazma.

### Hesap ve giriş

1. Hesabı [github.com](https://github.com) üzerinde kendin aç. Kullanıcı adın herkese görünür.
2. **Settings > Password and authentication** altında iki adımlı doğrulamayı aç. Doğrulama uygulaması SMS'ten güvenlidir. **Kurtarma kodlarını** indirip telefonundan ayrı yerde sakla, telefon kaybolursa tek yolun onlar olabilir.
3. 24. dersteki noreply adresini ayarladığını denetle: `git config user.email`

Git'in GitHub'a kim olduğunu kanıtlaması için iki yol var. Hesap parolan ikisinde de kullanılmaz:

| | HTTPS ve `gh` | SSH anahtarı |
| :--- | :--- | :--- |
| Adres | `https://github.com/ali/betiklerim.git` | `git@github.com:ali/betiklerim.git` |
| Kanıt | Tarayıcıdan onaylanan erişim anahtarı | [23. dersteki](../3-sysadmin/23-uzak-yonetim.md) anahtar çifti |
| Ne zaman? | Başlangıç için kolay yol | SSH kullanıyorsan, sunucularda |

`gh`, GitHub'ın komut satırı aracıdır. Windows'ta paket adı `GitHub.cli`, Ubuntu'da `gh` (19. ders).

```bash
# Sistemi değiştirir
gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
gh auth status
```

İlk komut tek kullanımlık bir kod verir, tarayıcıda girersin. İkincisi genel Git ayarına "kimliği `gh` aracına sor" satırını yazar. Geri alma: `gh auth logout` ve `git config --global --remove-section credential.https://github.com` (aynısını `credential.https://gist.github.com` için de yap).

SSH istersen açık anahtarını (`.pub`) **Settings > SSH and GPG keys** altına ekle, `ssh -T git@github.com` ile sına. İlk bağlantıdaki parmak izini [GitHub'ın yayımladığıyla](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints) karşılaştır.

### Göndermeden önce

24. derste kurduğun `betiklerim` klasörüne geç ve üç şeye bak:

```bash
git status -s
git ls-files
git log --format=fuller
```

İlki boş olmalı. İkincisi gidecek dosyaları listeler: parola, anahtar ya da `.env` olmamalı. Üçüncüsü herkesin göreceği ad ve e-postadır. `push` yalnız son hâli değil, **bütün geçmişi** gönderir.

Kök klasöre iki dosya ekle ve commit et. `README.md` ne işe yaradığını ve nasıl çalıştırıldığını anlatır. `LICENSE` başkasının neye izinli olduğunu söyler. Lisans yoksa kod herkese açık olsa bile başkasına kullanma ve değiştirme izni vermiş olmazsın. Seçmek için [choosealicense.com](https://choosealicense.com) yeter.

### Depoyu oluştur ve gönder

**Özel** (private) depoyu yalnız sen ve eklediklerin görür. **Herkese açık** (public) depoyu herkes okur ve kopyalar, sonradan özele çevirmek alınmış kopyaları silmez. Emin değilsen özel başla.

```bash
# Sistemi değiştirir
gh repo create betiklerim --private --source=. --remote=origin --push
```

Depoyu GitHub sitesinde açtıysan **boş** oluştur (README ekletme) ve elle bağla:

```bash
# Sistemi değiştirir
git remote add origin https://github.com/ali/betiklerim.git
git push -u origin main
```

`git remote -v` ile adresi, `gh repo view --web` ile sayfayı gör. Bağlantıyı geri almak için `git remote remove origin`, GitHub'daki depoyu silmek için **Settings > Danger Zone**. İkinci bilgisayarda `git clone` adresi yeter.

## PR akışı

```bash
# Sistemi değiştirir
git switch -c fix/bosluklu-ad
git add yedek.sh
git commit -m "fix: boşluklu adları kopyala"
git push -u origin fix/bosluklu-ad
gh pr create --base main
```

1. **Aç:** Küçük PR daha iyi incelenir. Açıklamaya ne değişti, neden değişti, nasıl denedin yaz. Vazgeçersen `gh pr close NUMARA` (ya da dal adını yaz).
2. **Denetimleri izle:** `gh pr checks --watch`. **CI** (sürekli entegrasyon), her değişiklikte denetimleri temiz bir makinede çalıştırır, 30. derste kuracaksın. Kırmızıysa bağlantıyı aç, hatayı oku. Yeşil, yalnız sorulan soruların yanıtıdır.
3. **İncelemeyi işle:** Aynı dalda düzelt, `commit` ve `git push` yap. PR kendiliğinden güncellenir.
4. **Birleştir**, sonra yerelde `git switch main`, `git pull`, `git branch -d fix/bosluklu-ad`.

| Birleştirme türü | `main` geçmişinde ne olur? | Ne zaman? |
| :--- | :--- | :--- |
| `gh pr merge --merge` | Bütün commit'ler ve bir birleştirme commit'i kalır | Her commit kendi başına anlamlıysa |
| `gh pr merge --squash` | Hepsi tek yeni commit olur | Dalda "düzelttim, yine düzelttim" kayıtları varsa |
| `gh pr merge --rebase` | Commit'ler yeni kimlikle sona dizilir, birleştirme commit'i olmaz | Düz geçmiş isteniyorsa |

Son ikisi yeni commit yazar. O dalda çalışmayı sürdürme, `main` üzerinden yenisini aç. Birleştirmenin geri alınması da PR'dır: sayfadaki **Revert** düğmesi tersini yapan bir PR açar.

## Başkasının projesine katkı

Yazma iznin yoksa **fork**, yani kendi hesabında bir kopya açarsın. Senin kopyan `origin`, asıl depo `upstream` adını alır:

```bash
# Sistemi değiştirir
gh repo fork SAHIP/DEPO --clone
```

Geri alma: yerel klasörü sil, GitHub'daki fork'u kendi deponun **Settings > Danger Zone** bölümünden sil.

Dalını `origin` içine gönderir, PR'ı `upstream` için açarsın. Asıl depo ilerledikçe kopyan eskir. Yeni işe başlamadan güncelle:

```bash
# Sistemi değiştirir
git switch main
git fetch upstream
git merge --ff-only upstream/main
git push origin main
```

`--ff-only`, `main` içinde sana özel commit varsa birleştirmek yerine durur. `main` dalını hep temiz tut, işini dalda yap. Bu kütüphanenin kuralları [Katkı](../../docs/contributing.md) sayfasındadır, PR'da çalışan denetimler [lint.yml](../../.github/workflows/lint.yml) dosyasındadır.

## Yapay zekâ ile inceleme

- **Sır gönderme.** Farkı paylaşmadan önce oku. Parola, anahtar, müşteri bilgisi ve özel sunucu adı olmasın.
- **Dar soru sor.** "İyi mi?" yerine "Boşluklu dosya adında bu betik nerede bozulur? Satır göster" de.
- **Kanıt iste.** Olmayan bir parametre önerebilir. Komutu yardım sayfasından doğrula ve deneme klasöründe çalıştır.
- **Önerinin farkını oku.** Testi silerek ya da hatayı susturarak "düzeltilmiş" olabilir.
- **Başkasının metnine dikkat et.** PR içindeki bir yazı yapay zekâya talimat vermeye çalışabilir. Araca birleştirme ya da silme yetkisi verme.
- **Karar sende.** Açıklayamadığın satırı birleştirme.

## Hız kazandıran kullanım

- `git diff main...HEAD` PR'da görünecek farkı göndermeden gösterir.
- `gh pr create --fill` başlığı ve açıklamayı commit'lerden doldurur, `--draft` taslak açar.
- `gh pr checkout 12` başkasının PR'ını yerelde açar. Çalıştırmadan önce kodu oku.
- `git fetch --prune` uzakta silinmiş dalların `origin/...` işaretlerini temizler.

## Sık karşılaşılan sorunlar

- **`rejected ... fetch first`:** Uzakta sende olmayan commit var. `git pull --no-rebase` ile birleştir, sonra gönder. `--force` kullanma, başkasının commit'i kaybolabilir (31. ders).
- **`Need to specify how to reconcile divergent branches`:** İki taraf da ilerlemiş. Birleştirmek için `git pull --no-rebase` yaz.
- **`remote origin already exists`:** Adres kayıtlı. `git remote -v` ile bak, yanlışsa `git remote set-url origin ADRES`.
- **`Permission denied` ya da 403:** Yanlış hesaptasın ya da yazma iznin yok. `gh auth status` ile bak.
- **`GH007` ile reddedildi:** Commit'te gizli e-postan var. Noreply adresini ayarla, son commit için `git commit --amend --reset-author --no-edit` çalıştır.
- **`git branch -d` dalı silmiyor:** PR `squash` ya da `rebase` ile birleşmişse commit kimlikleri farklıdır. Sayfada birleştiğini gördükten sonra `-D` kullan.

## Kendini dene

1. Provada Ali ile Ayşe aynı anda farklı dosyalara commit yapsın. İkinci gönderen ne görür, nasıl çözer?
2. `git log --oneline origin/main..main` boş değilse bu ne demektir?
3. **Gerçek iş:** `betiklerim` deposunda bir dal aç, bir betiği düzelt, PR ile birleştir. Ölçüt: `git status -sb` yerelde `## main...origin/main` gösteriyor, dal iki tarafta da silinmiş, başka bir klasöre `git clone` yapınca betik çalışıyor.

---

- **Önceki:** [Git temelleri](24-git-temelleri.md)
- **Sonraki:** [Terminalini hızlandırma](26-terminal-ayarlari.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
