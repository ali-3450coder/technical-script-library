---
tags: [rehber]
---

# Git ve GitHub

Kaydetme, dal, uzak depo, kurtarma ve sürüm.

`git` ve `gh` komutları CMD, PowerShell ve Bash'te aynıdır. `KIMLIK` yerine `git log --oneline` ya da `git reflog` satırının başındaki kısa kimliği yaz. PowerShell'de `HEAD@{1}` gibi süslü parantezli yazımı çift tırnak içine al.

## Bakma ve bulma

Bu komutlar dosyalarını ve dallarını değiştirmez. `git fetch` yalnız uzaktaki yenilikleri indirir.

| Ne yapmak istiyorsun? | Komut |
| :--- | :--- |
| Durum, kısa | `git status -sb` |
| Seçilmemiş fark | `git diff` |
| Commit'e girecek fark | `git diff --staged` |
| Geçmiş, bütün dallarla | `git log --oneline --graph --all` |
| Bir dosyanın geçmişi, farklarıyla | `git log -p -- dosya` |
| Bir metin ne zaman eklendi ya da çıktı? | `git log -S "metin" --oneline` |
| Tek commit'in içeriği | `git show KIMLIK` |
| Dosyanın eski hâlini oku | `git show KIMLIK:dosya` |
| Bu satırı kim, neden değiştirdi? | `git blame -w dosya` |
| Dosya neden yok sayılıyor? | `git check-ignore -v dosya` |
| Dallar ve uzak eşleri | `git branch -vv` |
| Ana dala birleşmiş dallar | `git branch --merged main` |
| Uzak adresler | `git remote -v` |
| Uzaktaki yenilikleri indir | `git fetch --prune` |
| Uzakta olup bende olmayanlar | `git log --oneline main..origin/main` |
| Göndermediklerim | `git log --oneline "@{upstream}.."` |
| PR'da görünecek fark | `git diff main...HEAD` |
| HEAD nerelerdeydi? | `git reflog` |
| Hangi ayar nereden geliyor? | `git config --list --show-origin` |
| GitHub'da kimim? | `gh auth status` |
| PR denetimleri | `gh pr checks --watch` |

## Kaydetme ve dal

> [!WARNING]
> Bu komutlar depoyu ya da çalışma klasörünü değiştirir.

| Ne yapmak istiyorsun? | Komut |
| :--- | :--- |
| Klasörü depo yap | `git init -b main` |
| Dosyayı seç, parça parça seç | `git add dosya`, `git add -p` |
| Kaydet | `git commit -m "fix: neyi düzelttin"` |
| İzlemeyi bırak, dosya diskte kalsın | `git rm --cached dosya` |
| Dal aç ve geç | `git switch -c dal` |
| Dala geç, önceki dala dön | `git switch dal`, `git switch -` |
| Dalı bulunduğun dala kat | `git merge dal` |
| Yarım birleştirmeden vazgeç | `git merge --abort` |
| Dalı `main` üstüne taşı, yalnız paylaşılmadıysa | `git rebase main` |
| Son 3 commit'i düzenle, yalnız paylaşılmadıysa | `git rebase -i HEAD~3` |
| Tek commit'i bu dala al | `git cherry-pick -x KIMLIK` |
| Birleşmiş dalı sil | `git branch -d dal` |

## Uzak depo ve GitHub

> [!WARNING]
> `push`, `gh repo create` ve `gh pr` komutları GitHub'a yazar. Göndermeden önce `git log --oneline "@{upstream}.."` ile ne gideceğine bak.

| Ne yapmak istiyorsun? | Komut |
| :--- | :--- |
| Giriş yap, Git'i bağla | `gh auth login`, `gh auth setup-git` |
| Depoyu indir | `git clone ADRES` |
| Yerel projeden GitHub deposu aç | `gh repo create ad --private --source=. --remote=origin --push` |
| Var olan boş depoya bağla | `git remote add origin ADRES` |
| İlk gönderim, sonrakiler | `git push -u origin dal`, `git push` |
| Al ve birleştir | `git pull` |
| Yeniden yazılmış kendi dalını gönder | `git push --force-with-lease --force-if-includes` |
| Uzak dalı sil | `git push origin --delete dal` |
| PR aç | `gh pr create --base main` |
| PR'ı yerelde dene | `gh pr checkout 12` |
| PR'ı birleştir, dalı sil | `gh pr merge --squash --delete-branch` |
| Fork'u güncelle | `git fetch upstream`, `git merge --ff-only upstream/main`, `git push` |

## Geri alma ve kurtarma

> [!WARNING]
> `git restore dosya`, `git reset --hard` ve `git clean -f` ile giden kaydedilmemiş iş geri gelmez. Önce `git status` ve `git diff` ile bak.

| Ne oldu? | Komut |
| :--- | :--- |
| Dosyayı bozdum, `add` yok | `git restore dosya` |
| Yanlış dosyayı `add` ettim | `git restore --staged dosya` |
| Dosyanın eski hâli lazım | `git restore --source KIMLIK dosya` |
| Son commit eksik, gönderilmedi | `git commit --amend` |
| Son commit'i boz, iş seçili kalsın | `git reset --soft HEAD~1` |
| Son commit'i ve değişikliği at | `git reset --hard HEAD~1` |
| Gönderilmiş commit yanlış | `git revert KIMLIK` |
| `reset` ya da `rebase` sonrası pişmanım | `git reflog`, `git reset --hard KIMLIK` |
| Dalı sildim | `git reflog`, `git branch dal KIMLIK` |
| `detached HEAD` içinde iş yaptım | `git switch -c dal` |
| Yarım işi kenara koy, geri al | `git stash push -u -m "neden"`, `git stash pop` |
| `add` ettiğim dosya kayboldu | `git fsck --lost-found` |
| Hatayı hangi commit getirdi? | `git bisect start HEAD SAGLAM`, `git bisect run KOMUT`, `git bisect reset` |
| İzlenmeyen dosyaları temizle | `git clean -nd` (prova), sonra `git clean -fd` |

**Sır gönderdiysen:** Önce anahtarı iptal et. Commit'i silmek sızıntıyı geri almaz.

## Sürüm

> [!WARNING]
> Etiketi gönderdikten sonra taşıma. Yanlışsa yeni bir yama sürümü çıkar.

| Ne yapmak istiyorsun? | Komut |
| :--- | :--- |
| Açıklamalı etiket koy | `git tag -a v1.2.0 -m "v1.2.0"` |
| Etiketleri listele | `git tag --sort=-v:refname` |
| Son etiketten beri ne değişti? | `git log --oneline v1.2.0..HEAD` |
| Etiketi gönder | `git push origin v1.2.0` |
| Yerel etiketi sil | `git tag -d v1.2.0` |
| GitHub sürümü yayımla | `gh release create v1.2.0 --generate-notes` |

## Bu konunun dersleri

- [24. Git temelleri](../lessons/4-workflow/24-git-temelleri.md)
- [25. GitHub ve pull request](../lessons/4-workflow/25-github-pr.md)
- [30. Betikleri test etme ve CI](../lessons/4-workflow/30-test-ci.md)
- [31. Dallar, çakışma ve geçmişi düzenleme](../lessons/4-workflow/31-git-dal-cakisma.md)
- [32. Git'te kaybolanı geri getirme](../lessons/4-workflow/32-git-kurtarma.md)
- [54. Depo yönetimi ve güvenli CI](../lessons/6-production/54-depo-yonetimi.md)
- [55. Bitirme projesi: betiğini yayımla](../lessons/6-production/55-bitirme-projesi.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
