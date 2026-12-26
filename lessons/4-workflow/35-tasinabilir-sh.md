---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 35. Her yerde çalışan sh betiği

Bu dersin sonunda Bash'e özgü yazımı tanıyacak, onsuz da iş gören bir betik yazacak ve hangi durumda buna değdiğine karar vereceksin.

## Neden önemli?

Bilgisayarında çalışan betiği küçük bir kapsayıcıya koydun, `[[: not found` hatası aldın. Orada Bash yok, yalnız `sh` var. Ev yönlendiricisi, kurtarma ortamı ve Alpine kapsayıcısı da böyledir. Aynı betiği Mac'e götürünce bu kez `sed` itiraz eder. İki sorunun da nedeni bellidir, çözümü de.

## sh nedir?

**POSIX**, Unix benzeri sistemlerin uyduğu ortak standarttır. Kabuğun hangi yazımı, araçların hangi seçenekleri bilmesi gerektiğini yazar. `sh` tek bir program değil, bu standarda uyan kabuğun **adıdır**. Arkasında duran program değişir:

```text
/bin/sh --> dash          Debian, Ubuntu
        --> bash          Fedora (sh adıyla çağrılınca standarda yaklaşır)
        --> busybox ash   Alpine
        --> bash, dash ya da zsh   macOS, ayara göre
```

**dash** küçük ve hızlı bir kabuktur. Debian ve Ubuntu, açılışta çok sayıda betik çalıştığı için onu seçmiştir. Bash'in standarda eklediği yazıma **bashism** denir: `[[ ]]`, dizi, `<<<` gibi. Kendi sistemine bak:

```bash
readlink -f /bin/sh
echo 'l=(a b)' | dash 2>&1
echo 'l=(a b); echo "${l[1]}"' | bash
```

Ubuntu'da ilk satır `/usr/bin/dash` yazar. İkincisi `Syntax error: "(" unexpected` hatası verir, üçüncüsü `b` yazar.

**CMD ve PowerShell'de** `sh` yoktur. Windows'ta bu dersi WSL içinde çalış. Git Bash'in `sh` komutu Bash'tir, taşınabilirliği orada sınayamazsın.

## Tahmin et: hata görünür mü?

En tehlikeli bashism, betiği durdurmayandır. Bu betik `yedek` adını denetliyor. dash ile çalışınca ne yazar?

```bash
d=$(mktemp -d)
cat > "$d/karar.sh" <<'SON'
ad=yedek
if [[ $ad == yedek ]]; then echo 'Yedek var.'; else echo 'Yedek yok, siliniyor.'; fi
echo 'ileti' &> "$1"
SON
echo '--- bash'; bash "$d/karar.sh" "$d/bash.txt"
echo '--- dash'; dash "$d/karar.sh" "$d/dash.txt" 2>&1; sleep 1
wc -c "$d/bash.txt" "$d/dash.txt"
rm -r "$d"
```

<details>
<summary>Beklenen sonuç</summary>

Bash `Yedek var.` yazar. dash ise `[[: not found` iletisinden sonra **`Yedek yok, siliniyor.`** yazar. Onun için `[[` bulunamayan bir komuttur. Bulunamayan komut başarısız sayılır, `if` de `else` koluna gider.

`&>` da yanlış anlaşılır: dash komutu arka plana atar (`&`), sonra dosyayı boşaltır (`>`). `ileti` ekrana düşer, `dash.txt` 0 bayt kalır.

</details>

**Farklıysa:** İki çıktı aynıysa ikinci satırda da `bash` yazmışsındır. Koşulun sessizce tersine dönmesi, durduran bir hatadan kötüdür. Bu yüzden ilk satır ile yazım birbirini tutmalıdır.

## Bashism ve karşılığı

| Bash | Taşınabilir `sh` | dash'te sonuç |
| :--- | :--- | :--- |
| `[[ $a == b ]]` | `[ "$a" = b ]` | `not found`, koşul yanlış sayılır |
| `[[ $a == *.txt ]]` | `case $a in *.txt) ... ;; esac` | Aynı |
| `l=(a b)`, `"${l[@]}"` | `set -- a b`, `"$@"` | Sözdizimi hatası |
| `source ayar.sh` | `. ./ayar.sh` | `not found` |
| `komut <<< "$v"` | `printf '%s\n' "$v" \| komut` | Sözdizimi hatası |
| `echo -e 'a\tb'` | `printf 'a\tb\n'` | `-e` de ekrana yazılır |
| `$'a\tb'` | `"$(printf 'a\tb')"` | Baştaki `$` metinde kalır |
| `{1..5}` | `seq 1 5` ya da `while` | Olduğu gibi `{1..5}` |
| `function f { ...; }` | `f() { ...; }` | Sözdizimi hatası |
| `((i++))` | `i=$((i + 1))` | `not found`, `i` değişmez |
| `komut &> dosya` | `komut > dosya 2>&1` | Arka plana atar |
| `${v^^}`, `${v:0:3}` | `tr`, `cut` | `Bad substitution` |
| `read -p 'Ad: ' ad` | `printf 'Ad: '; read -r ad` | dash'te çalışır, standartta yok |

- `[ ]` içinde değişkeni **hep tırnakla**. Boş değer tırnaksızken koşulu bozar.
- `echo` ters bölüyü bir kabukta yorumlar, ötekinde yorumlamaz. Değişken yazdırırken hep `printf '%s\n' "$v"` kullan.
- `${v%.txt}` (sondan at), `${v##*/}` (baştan at) ve `${v:-yedek}` standarttadır, güvenle kullan.
- `local` standartta yoktur, ama dash ve Alpine tanır, Debian kuralları da ister. `local ad` yazmak pratikte güvenlidir.
- `seq` da standartta yoktur, Linux ve macOS'ta bulunur. Tam uyum gerekiyorsa `while` ile say.
- Program var mı diye `which` ile değil, standart olan `command -v` ile bak: `command -v jq > /dev/null 2>&1 || echo 'jq yok'`.

Standart da büyür: POSIX'in 2024 sürümü `$'...'` yazımını ve `set -o pipefail` seçeneğini ekledi. Ubuntu 24.04'teki dash ikisini de bilmez. Yeni kuralı kullanmadan önce hedef makinede dene.

## Dizi yerine argüman listesi

`sh` içinde tek liste vardır: `"$@"`. `set --` onu yeniden kurar. Boşluklu adlar da bozulmaz:

```bash
d=$(mktemp -d) && cd "$d"
cat > liste.sh <<'SON'
set -- 'ders notu.txt' plan.txt
set -- "$@" "son dosya.txt"
echo "Sayı: $#"
for ad in "$@"; do printf '[%s]\n' "$ad"; done
SON
dash liste.sh
cd - >/dev/null && rm -r -- "$d"
```

`Sayı: 3` ve köşeli parantez içinde üç ad görürsün. `for ad in "$@"` satırını kısaca `for ad do` diye de yazabilirsin.

Liste tek olduğu için betiğin kendi argümanları silinir. Önce onları değişkene al ya da işi bir işlevin içinde yap: işlevin kendi `"$@"` listesi vardır.

## Aynı ad, farklı araç: GNU ve BSD

Kabuk doğru olsa bile araçlar değişir. Linux'ta GNU, macOS'ta BSD sürümleri bulunur. Adları aynı, bazı seçenekleri ayrıdır:

| İş | GNU (Linux) | BSD (macOS) | Taşınabilir yol |
| :--- | :--- | :--- | :--- |
| Dosyayı yerinde değiştir | `sed -i 's/a/b/' f` | `sed -i '' 's/a/b/' f` | `sed 's/a/b/' f > f.yeni && mv f.yeni f` |
| Dünün tarihi | `date -d yesterday +%F` | `date -v-1d +%F` | Yok, iki sürümü ayrı ele al |
| Dosya boyutu | `stat -c %s f` | `stat -f %z f` | `wc -c < f` |
| Bağın son hedefi | `readlink -f f` | `readlink -f f`, macOS 12.3'ten beri | `cd -P` ve `pwd -P` ile klasörü bul |
| Boş alan | `df -h` | `df -h` | `df -kP`, sütunları sabittir |

`sed -i` tuzağı incedir: GNU'da eki `-i` harfine bitişik verirsin, BSD'de ayrı argüman beklenir. Mac'te `sed -i 's/a/b/' f` yazınca `s/a/b/` yedek eki sanılır. `sed -i.yedek 's/a/b/' f` ise ikisinde de çalışır ve yedek bırakır. `mv` ile taşınan yeni dosyanın izni eskisinden farklı olabilir. `cat f.yeni > f && rm f.yeni` izni korur ama **atomik değildir**: işlem ortada kesilirse `f` yarım ya da boş kalır. Hem izni koruyup hem atomik kalmak için önce `chmod` ile izni yeni dosyaya verip sonra `mv` ile taşımak gerekir ([49. derste](../6-production/49-saglam-betik.md)).

## Uygulama: taşınabilir betik

Betik bir klasördeki `.txt` dosyalarının satırını sayar. Çalıştırmadan önce bul: klasörde hiç `.txt` yoksa hangi satır yanlış sonucu önler?

```bash
d=$(mktemp -d) && cd "$d"
cat > satir-say.sh <<'SON'
#!/bin/sh
set -eu
klasor=${1:-.}
[ -d "$klasor" ] || { printf 'Klasör yok: %s\n' "$klasor" >&2; exit 2; }
toplam=0
for dosya in "$klasor"/*.txt; do
  [ -f "$dosya" ] || continue
  sayi=$(wc -l < "$dosya")
  toplam=$((toplam + sayi))
  printf '%s: %d\n' "${dosya##*/}" "$sayi"
done
printf 'Toplam: %d\n' "$toplam"
SON
```

Eşleşme yoksa `sh`, kalıbı olduğu gibi bırakır. `[ -f ]` satırı `*.txt` adlı dosyanın olmadığını görüp geçer. `set -eu`, 10. dersteki `-e` ve `-u` ayarlarıdır. `pipefail` burada yoktur, bu yüzden önemli komutu borunun soluna koyma.

Şimdi üç kabukta sına. Çıktılar aynı mı?

```bash
mkdir -p 'deneme alanı'
printf 'bir\niki\n' > 'deneme alanı/ders notu.txt'
printf 'uc\n' > 'deneme alanı/plan.txt'
echo '--- dash'; dash satir-say.sh 'deneme alanı'
echo '--- bash'; bash satir-say.sh 'deneme alanı'
echo '--- bash --posix'; bash --posix satir-say.sh 'deneme alanı'
dash satir-say.sh yok || echo "Kod: $?"
```

<details>
<summary>Beklenen sonuç</summary>

Üç kabuk da `ders notu.txt: 2`, `plan.txt: 1` ve `Toplam: 3` yazar. Son satır `Klasör yok: yok` ve `Kod: 2` verir.

</details>

**Farklıysa:** `satir-say.sh` bulunamıyorsa önceki bloğu aynı klasörde çalıştır.

Temizle: `cd - >/dev/null && rm -r -- "$d"`

`bash --posix` bashism'leri yasaklamaz, `[[ ]]` orada da çalışır. Asıl sınav dash'tir. Alpine'daki `busybox sh` da ayrı bir denemeye değer.

## Çalıştırmadan denetleme

- `dash -n betik.sh` sözdizimini denetler. `[[` satırını **yakalamaz**, çünkü onu olağan bir komut adı sayar.
- `shellcheck -s sh betik.sh`, belgeye göre dosyayı `sh` kurallarıyla inceler. İlk satır `#!/bin/sh` ise `-s` gerekmez.
- `checkbashisms betik.sh`, Debian'ın `devscripts` paketindedir. Belgesine göre bulgu yoksa `0`, varsa `1` (atlanan dosya varsa `2`) verir.

İkisi de kurulum ister. Denetim aracı koşulmayan satırı da görür, deneme ise gerçek davranışı gösterir. İkisini birlikte kullan.

## Ne zaman sh, ne zaman Bash?

| Durum | İlk satır |
| :--- | :--- |
| Alpine kapsayıcısı, yönlendirici, kurtarma ortamı | `#!/bin/sh` |
| Dizi, karma tablo, `pipefail`, süreç yerine koyma gerekiyor | `#!/usr/bin/env bash` |
| Elli satırı geçen, seçenek işleyen araç | `#!/usr/bin/env bash` |

Dizi gerekiyorsa `sh` içinde onu taklit etmeye çalışma. Bash'i seçmek hata değildir, Bash yazıp `#!/bin/sh` demek hatadır. macOS ile gelen `/bin/bash` 3.2 sürümüdür. Orada karma tablo (`declare -A`) yoktur, yeni Bash ayrıca kurulur.

## Hız kazandıran kullanım

- Bir satırı hemen sına: `dash -c 'komut'`.
- Depodaki bütün `sh` betiklerini listele: `grep -rlE '^#!/bin/sh' .`

## Sık karşılaşılan sorunlar

- **`[[: not found` ya da `source: not found`:** Betik Bash için yazılmış, `sh` ile çalıştırılmış. `sh betik.sh` ilk satırı yok sayar. `./betik.sh` ya da `bash betik.sh` yaz.
- **`Bad substitution`:** `${v^^}` ya da `${v:0:3}` gibi bir genişletme var.
- **`./betik.sh: not found`, ama dosya orada:** İlk satırdaki kabuk o makinede yok ya da satır sonları Windows biçiminde. [29. derse](29-wsl.md) bak.
- **`unexpected operator`:** `[ ]` içinde `==` var. Tek `=` yaz.

## Kendini dene

1. `for ((i=0; i<3; i++)); do echo $i; done` satırını dash'te çalışacak biçimde yaz.
2. `sh betik.sh` ile `./betik.sh` neden farklı sonuç verebilir?

## Betik görevin

- **Görev:** Sağlık raporunu Bash olmayan makinede de çalışır hâle getir.
- **Dosya:** `scripts/system/system-health.sh`
- **Gereksinimler:** İlk satır `#!/bin/sh` olur. `--dry-run` ve `--json` seçenekleri, alan adları ve çıkış kodları değişmez. GNU'ya özgü seçenek kalmaz. Bilgi alınamazsa boş değer yerine hata yazar.
- **Bitti sayılması için:**
  1. `dash scripts/system/system-health.sh --json` geçerli JSON verir.
  2. dash ve Bash çıktıları, zaman dışında aynıdır.
  3. Bilinmeyen seçenek standart hataya yazılır, kod `2` olur.
  4. `df` başarısız olunca betik `0` ile bitmez.

<details>
<summary>İpuçları</summary>

1. Önce eski çıktıyı sakla, sonra dosyayı `dash -n` ve `dash` ile çalıştırıp ilk hatadan başla. Her düzeltmeden sonra yeniden sına.
2. Kabuk yazımında üç yer değişecek: hata ayarları, `[[ ]]` koşulları ve `IFS` satırı. Sonuncusuna gerçekten gerek var mı?
3. `uname` seçeneklerinin hangileri standart? POSIX'in `uname` sayfasına bak. `df -kP` çıktısında dördüncü sütun boş alandır, birimi kilobayttır.
4. `pipefail` yok. `df` çıktısını önce değişkene al, sonra `awk` ile ayır.

</details>

---

- **Önceki:** [Zsh ile hızlı terminal](34-zsh.md)
- **Sonraki:** [Donanım envanteri](../5-hardware/36-donanim-envanteri.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
