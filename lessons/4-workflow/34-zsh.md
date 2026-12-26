---
durum: hazır
guncelleme: 2026-12-27
tags: [ders, workflow]
---

# 34. Zsh ile hızlı terminal

Bu dersin sonunda Zsh'in tamamlama, dosya seçme ve geçmiş gücünü kullanacak, kendi ayar dosyanı asıl ayarına dokunmadan deneyip kuracaksın.

## Neden önemli?

Klasörde yüzlerce günlük dosyası var ve sen son değişen beşini istiyorsun. Bash'te bunun için `find`, `sort` ve `head` bağlarsın. Zsh'te kalıbın sonuna birkaç harf eklersin. Bir Mac'in başına oturduğunda da karşına büyük olasılıkla Zsh çıkar.

## Zsh nedir, nerede var?

Zsh, Bash gibi bir **kabuktur**: komutunu okur, açar, çalıştırır. Boru, yönlendirme, `if`, `for` ve `$ad` bildiğin gibidir. Farkı, klavye başındaki insan için eklenmiş kolaylıklardır.

| Sistem | Varsayılan kabuk |
| :--- | :--- |
| macOS 10.15 ve sonrası | Zsh |
| Kali 2020.4 ve sonrası, masaüstü | Zsh |
| Ubuntu, Debian | Bash |
| Windows (CMD, PowerShell) | Zsh yoktur, WSL içine kurulur |

`echo $0` şu an çalışan kabuğu, `echo $SHELL` oturum açılışında başlayanı yazar. Zsh kurulu değilse Ubuntu ya da Debian'da:

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt update
sudo apt install zsh
```

Geri alma: `sudo apt remove zsh`. Kurulum varsayılan kabuğunu değiştirmez. `zsh` yazınca açılır, `exit` yazınca eski kabuğuna dönersin.

> [!IMPORTANT]
> Zsh'i **yazarken** kullan, betiği Bash ya da `sh` ile yaz. Betiğin gittiği makinede Zsh olmayabilir. İlk satırı `#!/usr/bin/env bash` olan dosyayı `./betik.sh` ile Zsh'ten başlatsan da Bash çalıştırır.

## Dosya seçme: niteleyiciler

Zsh'te jokerin sonuna parantez içinde süzgeç yazılır: `*.log(.Lm+1)`. Buna **niteleyici** denir. Önce `zsh -f` yazıp temiz bir Zsh aç, `-f` ayar dosyalarını okutmaz. Sonra deneme alanını kur:

```zsh
d=$(mktemp -d) && cd "$d"
mkdir -p a/b
print kisa > a/kisa.log
head -c 2000000 /dev/zero > a/b/buyuk.log
touch -t 202001010000 eski.txt
```

| Parça | Anlamı |
| :--- | :--- |
| `**/` | Bu klasör ve bütün alt klasörler |
| `(.)`, `(/)` | Yalnız dosya, yalnız klasör |
| `(Lm+1)`, `(Lk-10)` | 1 MB'tan büyük, 10 KB'tan küçük |
| `(mh-1)`, `(m+7)` | Son bir saatte değişen, 7 günden eski |
| `(om)`, `(Om)` | Yeniden eskiye, eskiden yeniye sırala |
| `([1,5])` | Sıranın ilk beşi |
| `(N)` | Eşleşme yoksa hata verme, boş dön |

Parçalar birleşir. Tahmin et: Aşağıdaki satırlar hangi dosyaları yazar? `print -l` her değeri ayrı satıra koyar.

```zsh
print -l **/*.log(.Lm+1)
print -l **/*(.m+7)
print -l **/*(.om[1,2])
print -l *.yok(N)
```

<details>
<summary>Beklenen sonuç</summary>

İlki `a/b/buyuk.log`, ikincisi `eski.txt` yazar. Üçüncüsü en yeni iki dosyayı, yani iki `.log` dosyasını verir. Sonuncusu boş bir satırdır.

</details>

**Farklıysa:** `no matches found` görüyorsan kalıba uyan dosya yoktur ya da deneme klasöründe değilsin. `pwd` ile bak.

Boyut yukarı yuvarlanır: 1 MB'ı bir bayt aşan dosya 2 sayılır ve `Lm+1` ona uyar. Silmeden önce aynı kalıbı hep `print -l` ile dene.

## Bash'ten farkları

| Konu | Bash | Zsh |
| :--- | :--- | :--- |
| Dizinin ilk öğesi | `${l[0]}` | `$l[1]` |
| Tırnaksız `$v` | Boşluktan bölünür | Bölünmez |
| Eşleşmeyen `*.yok` | Olduğu gibi geçer | Hata verir, komut çalışmaz |
| `[ a == b ]` | Çalışır | Hata verir, `[ a = b ]` yaz |
| Elle yazılan `# yorum` | Yok sayılır | `command not found: #` |

Tahmin et: `say` hangi üç sayıyı yazar?

```zsh
l=(bir iki uc); print $l[1] $l[-1] $#l
v='a b c'
say() { print $# }
say $v; say ${=v}; say "$v"
```

<details>
<summary>Beklenen sonuç</summary>

İlk satır `bir uc 3` yazar. Sonra `1`, `3`, `1` gelir. `$v` bölünmediği için tek argümandır, bölünmesini istersen `${=v}` yazarsın.

</details>

**Farklıysa:** `print` için `command not found` ya da `Command 'print' not found` görüyorsan Bash'tesin. `zsh -f` ile Zsh'e geç.

Tırnaksız yazma alışkanlığı seni Bash'te yakar, iki kabukta da `"$v"` yaz. Eşleşmeyen joker kuralı web adreslerinde de geçerlidir: `curl https://example.com/ara?q=1` Zsh'te çalışmaz, çünkü `?` jokerdir. Adresi tek tırnağa al.

Denemeyi temizle ve temiz Zsh'ten çık:

```zsh
cd / && rm -r "$d"
exit
```

## Ayar dosyaları

Hangi dosyanın okunacağı, kabuğun nasıl başladığına bağlıdır. **Etkileşimli** kabuk senden komut bekler. **Oturum açma** kabuğu, SSH ile girişte ya da macOS Terminal penceresinde başlayandır.

| Dosya | Ne zaman okunur? | Ne konur? |
| :--- | :--- | :--- |
| `~/.zshenv` | Her zaman, Zsh betiklerinde de | Çok az şey, çıktı yazan satır asla |
| `~/.zprofile` | Oturum açmada, `.zshrc`'den önce | `PATH`, ortam değişkenleri |
| `~/.zshrc` | Etkileşimli her pencerede | Takma ad, istem, tamamlama, geçmiş |

Zsh bu dosyaları `ZDOTDIR` değişkenindeki klasörde arar, boşsa ev klasörüne bakar. Bu sayede kendi ayarına dokunmadan deneme yapabilirsin.

## Uygulama: kendi ayarını dene

**1. Geçici bir ayar klasörü kur.** Önce oku: hangi satır klasör adını renkli yazar?

```bash
d=$(mktemp -d)
cat > "$d/.zshrc" <<'SON'
HISTFILE="${ZDOTDIR:-$HOME}/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt share_history hist_ignore_dups hist_ignore_space interactive_comments
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
bindkey -e
PROMPT='%F{cyan}%1~%f %(?..%F{red}%?%f )%# '
alias ll='ls -lh'
SON
```

- **Geçmiş:** `SAVEHIST` olmazsa geçmiş dosyaya yazılmaz. `share_history` açık pencereler arasında paylaşır. `hist_ignore_space`, başına boşluk koyduğun komutu dosyaya almaz.
- **Tamamlama:** `compinit`, komutların seçeneklerini de bilen tamamlamayı açar. `matcher-list` küçük harfle yazdığını büyük harfe de uydurur, `menu select` listede oklarla gezdirir.
- **İstem:** `%1~` klasör adı, `%F{cyan}` renk, `%(?..X)` yalnız hata varsa `X`, `%?` çıkış kodudur. `%#` normal kullanıcıda `%`, root'ta `#` yazar.
- `bindkey -e`, `Ctrl+A` ve `Ctrl+R` gibi [26. dersteki](26-terminal-ayarlari.md) tuşları açar.

**2. O ayarla bir Zsh aç:** `ZDOTDIR="$d" zsh`

**3. Sırayla dene.** Üçüncü satırın başındaki boşluğu da yaz:

```zsh
mkdir -p "$ZDOTDIR/Belgeler/Rapor" && cd "$ZDOTDIR"
false
 echo gizli
fc -l
```

`false` sonrasında istemde kırmızı `1` belirir, sonraki başarılı komutta kaybolur. `fc -l` geçmişi listeler, `echo gizli` orada yoktur. Şimdi `cd bel` yazıp `Tab` tuşuna bas: `cd Belgeler/` olur. `git che` ve `Tab`, `checkout` gibi alt komutları listeler.

**Farklıysa:** `Tab` hiçbir şey yapmıyorsa `compinit` satırı eksiktir. "insecure directories" uyarısı, tamamlama klasörüne başkasının yazabildiğini söyler. `compaudit` hangisi olduğunu gösterir.

**4. Temizle:** `exit` ile çık, sonra eski kabuğunda `rm -r "$d"` yaz.

## Eklentiler: önce oku

En yaygın iki eklenti `zsh-autosuggestions` (geçmişten soluk öneri) ve `zsh-syntax-highlighting` (yanlış komutu renkle gösterme) adını taşır. Eklenti bir programdır: her pencerede **senin yetkinle** çalışır, yazdığın her şeyi görebilir.

- Dağıtımının paketini seç. Ubuntu ve Debian'da ikisi de `apt` ile kurulur, güncellemesi sistemle gelir.
- `curl ... | sh` satırıyla kurma. İndir, oku, sonra çalıştır. [16. dersteki](../2-security/16-dosya-dogrulama.md) yol burada da geçerlidir.
- Oh My Zsh gibi hazır takımlar çok sayıda dosya getirir, açılışı yavaşlatabilir. Önce yukarıdaki kısa ayarla bir hafta çalış, eksik kalanı ekle.

**Fish**, bu önerileri ve renkleri hiç ayar yapmadan veren başka bir kabuktur. Yeni başlayana kolay gelir, ama yazımı Bash'e benzemez: değişken `set ad ali` ile atanır, döngü `end` ile biter. İnternetten bulduğun Bash satırlarının bir bölümü orada çalışmaz.

## Hız kazandıran kullanım

- Toplu yeniden adlandırma, önce provayla: `autoload -Uz zmv`, sonra `zmv -n '(*).txt' '$1.md'`. `-n` yalnız ne yapacağını yazar, onu silince gerçekten yapar.
- `ls -l =python3`: baştaki `=`, `PATH` içindeki programın tam yolunu koyar.
- `time zsh -i -c exit` açılış süresini ölçer. Uzunsa eklentileri teker teker kapat.

## Sık karşılaşılan sorunlar

- **`zsh: no matches found`:** Kalıba uyan dosya yok ya da argümanda özel işaret var. Tırnağa al veya `(N)` ekle.
- **İlk açılışta soru ekranı geliyor:** Hiç ayar dosyan yoktur. `q` ile çık, dosyayı kendin kur.
- **`source betik.sh` farklı çalışıyor:** `source` dosyayı Zsh olarak okur. `bash betik.sh` yaz.
- **Bash takma adlarım yok:** Zsh `.bashrc` okumaz. Yalnız takma adları kopyala, dosyanın tamamını yükleme.

## Kendini dene

1. Ev klasöründe 100 MB'tan büyük en yeni üç dosyayı tek kalıpla listele.
2. `echo ${l[1]}` iki kabukta neden farklı sonuç verir? Betikte nasıl bir hataya yol açar?

## Görevin: kendi `.zshrc` dosyan

- **Görev:** Yukarıdaki ayarı kendi işine göre değiştir ve kalıcı yap.
- **Dosya:** `~/.zshrc`
- **Gereksinimler:** Önce `ZDOTDIR` ile dene. Eski dosyan varsa tarihli yedeğini al. Kullandığın üç takma adı ve bir işlevi ekle. Her ayarın üstüne neden orada olduğunu yaz. Parola ya da anahtar koyma.
- **Bitti sayılması için:**
  1. `zsh -n ~/.zshrc` hata göstermez.
  2. `zsh -i -c 'print tamam'` yalnız `tamam` yazar, fazladan çıktı yoktur.
  3. İki pencere açıp birinde yazdığın komutu ötekinin geçmişinde bulursun.
  4. Yedekten eski hâline bir kez dönüp yeniden kurdun.

<details>
<summary>İpuçları</summary>

1. Dosyayı kaydettikten sonra eski pencereyi kapatma, denemeyi yeni pencerede yap.
2. Değişikliği açık pencerede görmek için `exec zsh` kullan.
3. Varsayılan kabuğu değiştirmek ayrı bir karardır: `chsh -s "$(command -v zsh)"`. Geri alma: `chsh -s /bin/bash`. Ayarın bir hafta sorunsuz çalışmadan yapma.

</details>

---

- **Önceki:** [PowerShell 7 ile 5.1 yan yana](33-powershell-7.md)
- **Sonraki:** [Her yerde çalışan sh betiği](35-tasinabilir-sh.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
