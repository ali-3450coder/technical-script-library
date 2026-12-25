---
durum: hazır
guncelleme: 2026-12-25
tags: [ders, production]
---

# 49. Sağlam betik: temizlik, kilit, yeniden deneme

Bu dersin sonunda betiğin yarıda kesilince çöp bırakmayacak, iki kopyası birbirini bozmayacak ve geçici ağ sorununda hemen pes etmeyecek.

## Neden önemli?

Betiğin elinde hep çalıştı, çünkü yanındaydın. Gece çalışırken disk dolar, ağ kopar, önceki kopya hâlâ sürer, biri `Ctrl + C` yapar. Sağlam betik bu anların her birinde ne olacağını baştan bilir.

## Hatada durmanın sınırları

10. dersteki `set -euo pipefail` iyi bir ağdır, ama delikleri vardır. Bash, sonucunu zaten **sınadığın** komutta durmaz. `if`, `while` ve `until` koşulu, `&&` ve `||` listesinin son komutu dışındakiler ve `!` ile başlayan komutlar böyledir. Bu yerlerde çağrılan fonksiyonun **bütün gövdesinde** de ayar etkisizdir:

```bash
(
  set -euo pipefail
  yedekle() { cp yok.txt hedef.txt 2> /dev/null; echo 'Yedek alındı.'; }
  if yedekle; then echo 'Başarılı sanıldı.'; fi
  yedekle
  echo 'Bu satır çalışmaz.'
)
echo "Kod: $?"
```

`if` içindeki çağrı kopyalama hatasını atlar ve iki iletiyi de yazar. Yalın çağrı `Kod: 1` ile durur. Bu yüzden önemli adımın sonucunu fonksiyonda kendin denetle: `cp a b || return 1`.

İki tuzak daha var. `local x="$(komut)"` hatayı gizler, çünkü son çalışan `local` başarılıdır. Tanımı ve atamayı ayır: `local x; x="$(komut)"`. `((sayi++))` ise değer 0 iken `1` kodu verir ve betiği durdurur, `sayi=$((sayi + 1))` yaz.

PowerShell'de `$ErrorActionPreference = 'Stop'` cmdlet hatasını istisnaya çevirir. Windows PowerShell 5.1'de dış programın çıkış kodu **istisna değildir**, denetim senindir. PowerShell 7.4 ve sonrasında `$PSNativeCommandUseErrorActionPreference = $true` bunu açar, varsayılanı kapalıdır.

```powershell
& {
  $ErrorActionPreference = 'Stop'
  try {
    cmd /c 'exit 3'
    "Betik sürüyor, kod: $LASTEXITCODE"
    if ($LASTEXITCODE -ne 0) { throw "Program $LASTEXITCODE koduyla bitti." }
  } catch { "Yakalandı: $($_.Exception.Message)" } finally { 'Temizlik her durumda yapılır.' }
}
```

5.1'de `Stop` açıkken programın hata akışını `2>` ile yönlendirirsen, program başarılı olsa bile yazdığı ilk hata satırı betiği durdurabilir. Böyle bir çağrıda ayarı geçici olarak `Continue` yap.

## Dört güvence

**Temizlik.** Bash'te `trap 'komut' EXIT` betik biterken çalışır. `INT` (`Ctrl + C`) ve `TERM` (`kill`) sinyallerinde de doğru kodla çıkmak için bunları `exit 130` ve `exit 143` yap, temizlik yine `EXIT` ile çalışır. PowerShell karşılığı `finally` bloğudur, `Ctrl + C` ve `exit` durumunda da çalışır. `kill -9`, Görev Yöneticisi ile sonlandırma ve elektrik kesintisinde **hiçbiri çalışmaz**. Sonraki çalıştırma eski kalıntıya hazırlıklı olmalıdır.

**Atomik yazma.** `>` hedefi önce boşaltır, kesilirsen yarım dosya kalır. Yeni içeriği hedefle **aynı klasörde** geçici dosyaya yaz, sonra adını değiştir:

| Yol | Güvencesi ve sınırı |
| :--- | :--- |
| `mv gecici hedef` | Aynı dosya sisteminde atomiktir. Farklı diskte kopyala ve sil yapar, güvence kalkar. |
| `[IO.File]::Replace()` | Hedef var olmalı, iki dosya aynı birimde durmalı. Birkaç adımı tek çağrıda yapar ve hedefin izinlerini korur. Belgesi, kesintide yarım kalmaz sözü vermez. |
| `Move-Item -Force` | Hedef varsa önce siler, sonra taşır. Arada hedefin olmadığı bir an vardır, atomik değildir. |

Atomik olmak kalıcı olmak değildir: elektrik kesilirse son yazılan diske inmemiş olabilir. `mktemp` dosyayı yalnız sana açık izinle oluşturur. Hedefin izni önemliyse taşımadan önce `chmod --reference="$hedef" "$gecici"` çalıştır.

**Kilit.** "Dosya var mı, yoksa oluştur" denetimi yarış durumudur: iki kopya aynı anda "yok" görebilir. Denetimi ve almayı tek adımda işletim sistemine yaptır. Linux'ta `flock`, PowerShell'de dosyayı paylaşımsız açmak (`FileShare` değeri `None`) bunu yapar. Süreç ölünce sistem kilidi bırakır, kilit dosyasının diskte kalması sorun değildir. Bash'te betiğin başlattığı program kilidi devralır, o da bitince kilit kalkar. Kilit dosyasını silme, silersen iki kopya farklı dosyaları kilitleyebilir.

**Eşgüçlülük.** Betik ikinci kez çalışınca sonuç değişmemelidir. "Ekle" yerine "böyle olsun" de: `mkdir -p`, `New-Item -ItemType Directory -Force`, `grep -qxF -- "$satir" dosya || printf '%s\n' "$satir" >> dosya`. Yarıda kalan işi düzeltmek, o zaman yalnız yeniden çalıştırmaktır.

## Uygulama

Bir sayacı artıran betik, güvenceleri birlikte kullanır. Ortasındaki bekleme, kesmen için zaman bırakır.

**Bash**

```bash
d=$(mktemp -d) && cd "$d"
cat > sayac.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
hedef=sayac.txt gecici=''
temizle() { if [[ -n $gecici ]]; then rm -f -- "$gecici"; fi; }
trap temizle EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
exec 9> "$hedef.lock"
flock -n 9 || { echo 'Başka bir kopya çalışıyor.' >&2; exit 3; }
sayi=0
if [[ -s $hedef ]]; then read -r sayi < "$hedef"; fi
gecici="$(mktemp "$hedef.XXXXXX")"
echo "$((sayi + 1))" > "$gecici"
sleep "${1:-0}"
mv -- "$gecici" "$hedef"
EOF
bash sayac.sh
bash sayac.sh 2 & pid=$!
sleep 0.5
bash sayac.sh || echo "İkinci kopya: $?"
kill -TERM "$pid"
wait "$pid" || echo "Kesilen kopya: $?"
echo "Sayaç: $(cat sayac.txt)"
echo "Geçici dosya: $(find . -name 'sayac.txt.??????' | wc -l)"
cd / && rm -r -- "$d"
```

İkinci kopya `3`, kesilen kopya `143` koduyla biter. Sayaç `1` kalır ve geçici dosya sayısı `0` olur.

`exec 9>` dosyayı 9 numaralı akışa bağlar, `flock -n` kilidi beklemeden ister. Bash, `trap` komutunu o an çalışan program (`sleep`) bitince işler.

**PowerShell**

```powershell
function Add-Sayac([string]$Hedef) {
  $ErrorActionPreference = 'Stop'
  $gecici = "$Hedef.$([guid]::NewGuid()).tmp"; $kilit = $null
  try {
    $kilit = [IO.File]::Open("$Hedef.lock", 'OpenOrCreate', 'ReadWrite', 'None')
    $var = Test-Path -LiteralPath $Hedef
    $sayi = if ($var) { [int](Get-Content -LiteralPath $Hedef) } else { 0 }
    Set-Content -LiteralPath $gecici ($sayi + 1)
    if ($var) { [IO.File]::Replace($gecici, $Hedef, [NullString]::Value) }
    else { [IO.File]::Move($gecici, $Hedef) }
  } finally {
    if (Test-Path -LiteralPath $gecici) { Remove-Item -LiteralPath $gecici }
    if ($kilit) { $kilit.Dispose() }
  }
}
$k = (New-Item -ItemType Directory "$env:TEMP\ders49").FullName
Add-Sayac "$k\sayac.txt"; Add-Sayac "$k\sayac.txt"
"Sayaç: $(Get-Content "$k\sayac.txt")"
$tut = [IO.File]::Open("$k\sayac.txt.lock", 'Open', 'ReadWrite', 'None')
try { Add-Sayac "$k\sayac.txt" } catch [IO.IOException] { 'Başka bir kopya çalışıyor.' }
$tut.Dispose(); Remove-Item $k -Recurse
```

`[IO.File]` göreli yolu PowerShell'in klasörüne göre çözmez, tam yol ver. Dosya yerine `Mutex` de kullanılabilir. Adı `Global\` ile başlayan mutex bütün oturumlarda, `Local\` yalnız kendi oturumunda geçerlidir.

**CMD:** Hazır bir temizlik ya da kilit yapısı yoktur. Bu güvenceler gerekiyorsa işi PowerShell betiğine taşı.

## Zaman aşımı ve yeniden deneme

Her dış çağrının bir üst sınırı olsun: `curl --max-time`, `Invoke-RestMethod -TimeoutSec`, Bash'te herhangi bir program için `timeout 10 komut`. `timeout` kendi yazdığın fonksiyonu çalıştıramaz, `127` verir. Süre dolunca `timeout` `124` verir.

Yeniden deneme yalnız **geçici** sorunu çözer. Bekleme her seferinde iki katına çıkar ki zorlanan sunucuya yük bindirmeyesin.

| Yeniden dene | Deneme, hemen dur |
| :--- | :--- |
| Zaman aşımı, kopan bağlantı | Yanlış adres, olmayan dosya |
| 429, 502, 503, 504 | 400, 401, 403, 404 |
| Başka programın geçici kilitlediği dosya | Yetki hatası, geçersiz girdi |

Ödeme ya da kayıt ekleme gibi eşgüçlü olmayan isteği körlemesine yineleme. Yanıt kaybolmuş ama iş yapılmış olabilir.

```bash
yeniden_dene() {
  local en_cok="$1" deneme=1 bekle=1; shift
  until "$@"; do
    [[ $deneme -lt $en_cok ]] || return 1
    echo "Deneme $deneme olmadı, $bekle sn bekleniyor." >&2
    sleep "$bekle"
    deneme=$((deneme + 1)) bekle=$((bekle * 2))
  done
}
kayit="$(mktemp)"
kararsiz() { echo x >> "$kayit"; [[ $(wc -l < "$kayit") -ge 3 ]]; }
yeniden_dene 4 kararsiz && echo 'Üçüncü denemede oldu.'
rm -- "$kayit"
timeout 1 sleep 5 || echo "Kod: $?"
```

PowerShell'de aynı döngüyü `for`, `try` ve `Start-Sleep` ile kurarsın. Çok sayıda makine aynı anda deniyorsa beklemeye rastgele bir pay ekle: `$((RANDOM % 3))`, `Get-Random -Maximum 3`.

## Hız kazandıran kullanım

- Betiği değiştirmeden kilitle: `flock -n /tmp/yedek.lock ./yedek.sh`. Zamanlanmış görevde kullanışlıdır.
- `timeout -k 5 60 komut`, 60 saniyede kapanmasını ister, 5 saniye sonra hâlâ sürüyorsa zorla bitirir.

## Sık karşılaşılan sorunlar

- **`komut | head` betiği 141 ile durduruyor:** `head` erken kapanınca soldaki program sinyal alır, `pipefail` bunu hata sayar. O satırda beklenen durumsa `|| true` ekle.
- **PowerShell'de `timeout 10 komut` hata veriyor:** Windows'taki `timeout` yalnız bekler. `Start-Process -PassThru` ile başlat, `WaitForExit(10000)` `False` dönerse `Kill()` çağır.
- **`flock` ağ klasöründe ya da macOS'ta çalışmıyor:** Bazı ağ dosya sistemlerinde desteği sınırlıdır, macOS'ta ve Git Bash'te komut yoktur. Orada `sayac.sh` yanlışlıkla "Başka bir kopya çalışıyor." yazar, bloğu WSL'de ya da Linux'ta dene. Kilidi yerel diskte tut.

## Kendini dene

1. `sayac.sh` içindeki `trap temizle EXIT` satırını sil ve betiği ortasında kes. Klasörde ne kaldı?
2. Bir ayar satırını dosyaya ekleyen komutu üç kez çalıştır, satırın bir kez yazıldığını göster.

## Betik görevin

- **Görev:** 21. dersteki yedekleme betiğini sağlamlaştır.
- **Dosya:** `scripts/system/verified-backup.ps1` ve `.sh`
- **Gereksinimler:** Aynı hedefe tek kopya çalışır, ikincisi beklemeden belgelenmiş bir kodla çıkar. Arşiv önce geçici adla yazılır, doğrulanınca gerçek adını alır. Kopyalama hatası en çok üç kez denenir, yanlış yol hiç denenmez.
- **Bitti sayılması için:**
  1. Arşivlerken kesince hedefte `.zip` ya da `.tar.gz` adlı yarım dosya ve geçici klasör kalmaz.
  2. Aynı anda başlatılan iki kopyadan yalnız biri arşiv üretir.
  3. Bash sürümü `kill -9` ile öldürüldükten sonra yeniden çalışır, elle kilit silmek gerekmez.
  4. Dış programın hata kodu PowerShell sürümünde de betiği durdurur.

<details>
<summary>İpuçları</summary>

- Sıra: girdiyi denetle, kilidi al, geçici klasör ve `trap` ya da `finally`, arşivle, doğrula, adını değiştir.
- Bash: `flock`, `mktemp -d`, `trap`, `mv -n`. PowerShell: `[IO.File]::Open`, `[IO.File]::Move`, `$LASTEXITCODE`.

</details>

---

- **Önceki:** [Profesyonel komut arayüzü](48-komut-arayuzu.md)
- **Sonraki:** [Hata ayıklama ve günlük tutma](50-hata-ayiklama.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
