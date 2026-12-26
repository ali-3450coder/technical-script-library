---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 52. Güvenli betik yazma

Bu dersin sonunda betiğine gelen girdinin komuta dönüşmesini önleyecek, dosya yollarını sınırlayacak ve sırları açığa çıkarmadan kullanacaksın.

## Neden önemli?

Betiğin dosya adını kullanıcıdan alıyor. Biri `rapor.txt; rm -r belgeler` adını verdi. Betik bu metni dosya adı mı sayacak, komut mu? Yanıt, satırı nasıl yazdığına bağlı.

Buradaki örnekler yalnız zararsız `echo` kullanır ve kendi betiğini korumak içindir. Başkasının sistemini izinsiz deneme.

## Tehdit nasıl düşünülür?

Betiğe dışarıdan gelen her şey **veridir**: argüman, dosya içeriği, dosya adı, web yanıtı, ortam değişkeni. Sorulacak üç soru:

1. Bu değeri benden başka kim belirleyebilir?
2. Değer nerede yorumlanıyor: kabukta mı, yolda mı, bir programın seçeneğinde mi?
3. Betik hangi yetkiyle çalışıyor, hata olursa ne kaybedilir?

## Komut enjeksiyonu

Komut enjeksiyonu, girdinin veri yerine komut olarak çalışmasıdır. Neden hep aynıdır: komut ile veri tek bir metinde birleştirilir, sonra bir kabuk bu metni baştan yorumlar.

| Tehlikeli | Güvenli |
| :--- | :--- |
| `eval "ls $dosya"` | `ls -- "$dosya"` |
| `bash -c "denetle $ad"` | `bash -c 'denetle "$1"' _ "$ad"` |
| `Invoke-Expression "git $secenek"` | `& git @secenekler` |
| `cmd /c "type $dosya"` | `Get-Content -LiteralPath $dosya` |

Güvenli sütunda komut sabittir, değer ayrı bir argüman olarak gider. Üç terminalde de farkı gör. CMD bloğunu `deneme.bat` dosyasına kaydedip çalıştır, `setlocal` açık pencerede etkisizdir:

```bat
setlocal EnableDelayedExpansion
set "girdi=rapor.txt & echo ENJEKTE"
echo Dosya: %girdi%
echo Dosya: !girdi!
```

`%girdi%` satır yorumlanmadan önce yerine konur, `&` ikinci komutu başlatır. `!girdi!` yorumlamadan sonra açılır ve metin olarak kalır. Yine de CMD'de dış girdiyi güvenle işlemek zordur, böyle işi PowerShell ile yap.

```powershell
$girdi = 'rapor.txt; Write-Output ENJEKTE'
'--- tehlikeli'
Invoke-Expression "Write-Output $girdi"
'--- güvenli'
& 'Write-Output' $girdi
```

```bash
girdi='rapor.txt; echo ENJEKTE'
echo '--- tehlikeli'
eval "echo $girdi"
echo '--- güvenli'
komut=(printf 'Dosya: %s\n' "$girdi")
"${komut[@]}"
```

Tehlikeli bölümde `ENJEKTE` ayrı satırda, yani komut olarak çalışır. Güvenli bölümde metnin parçasıdır. Komutu parça parça kuracaksan metin değil [dizi](46-veri-yapilari.md) kullan. `&` çağrı işleci bir programı adıyla çalıştırır, metni yorumlamaz. Program `cmd` ya da `bash -c` ise sabit metnin içine yine girdi koyma.

**Seçenek gibi görünen ad:** `-rf` adlı bir dosya, `rm "$ad"` için seçenektir. Tırnak bunu önlemez. `--` "seçenekler bitti" demektir: `rm -- "$ad"`.

**Bash'te sayı karşılaştırma:** `(( ))` ve `[[ -gt ]]` içindeki metin hesap olarak yorumlanır, içine komut da saklanabilir. Önce biçimi denetle:

```bash
yas_denetle() {
  [[ $1 =~ ^[0-9]{1,3}$ ]] || { echo "Sayı değil: $1"; return 2; }
  (( 10#$1 >= 18 )) && echo 'yetişkin' || echo 'çocuk'
}
yas_denetle 20
yas_denetle 'a[$(echo ENJEKTE)]' || true
```

`10#`, `08` gibi sıfırla başlayan sayıyı onluk okutur. PowerShell'de `param([ValidateRange(1, 150)][int]$Yas)` sayı olmayanı ve aralık dışını geri çevirir. Yalnız `[int]` yetmez: boş metni 0, `0x10` değerini 16 sayar. Kural: izin verdiğini tanımla. "Şu işaretler yasak" listesi hep eksik kalır.

## Yolu sınırla

Betik yalnız `veri` klasörüne dokunmalıysa `../gizli.txt` adını kabul etmemelidir. `..` metnini aramak yetmez, bağlar ve tam yollar da dışarı çıkarabilir. Önce iki yolu tam hâline çevir, sonra karşılaştır.

```bash
d="$(mktemp -d)" && mkdir "$d/veri" "$d/veri2"
icinde_mi() {
  local kok hedef
  [[ $2 != /* ]] || return 1
  kok="$(realpath -- "$1")" || return 2
  hedef="$(realpath -m -- "$kok/$2")" || return 2
  [[ $hedef != "$kok" && $hedef == "${kok%/}"/* ]]
}
for ad in 'a.txt' '../gizli.txt' '../veri2/a.txt' '/etc/passwd'; do
  if icinde_mi "$d/veri" "$ad"; then echo "izin: $ad"; else echo "ret: $ad"; fi
done
rm -r -- "$d"
```

```powershell
function Test-InRoot([string]$Kok, [string]$Ad) {
  if ([IO.Path]::IsPathRooted($Ad)) { return $false }
  $k = [IO.Path]::GetFullPath($Kok).TrimEnd('\') + '\'
  $hedef = [IO.Path]::GetFullPath((Join-Path $k $Ad))
  $hedef.StartsWith($k, [StringComparison]::OrdinalIgnoreCase)
}
foreach ($ad in 'a.txt', '..\gizli.txt', '..\veri2\a.txt', 'C:\a.txt') {
  '{0,-16} {1}' -f $ad, (Test-InRoot (Join-Path $env:TEMP 'veri') $ad)
}
```

Yalnız `a.txt` geçer. Kökün sonundaki `/` ya da `\` önemlidir, yoksa `veri2` de `veri` ile başladığı için geçerdi. `realpath` sembolik bağları çözer (`-m` GNU aracına özgüdür). `GetFullPath` bağları çözmez, bu yüzden başkasının yazabildiği klasörde tek başına yetmez. `$Kok` için tam yol ver.

## PATH güveni

Kabuk `ls` adını `PATH` listesindeki klasörlerde sırayla arar. Listenin başına başkasının yazabildiği bir klasör girerse aynı adlı başka bir program çalışır:

```bash
d="$(mktemp -d)"
printf '#!/bin/sh\necho "sahte date çalıştı"\n' > "$d/date"
chmod +x "$d/date"
( PATH="$d:$PATH"; date )
( PATH=/usr/bin:/bin; date +%Y )
rm -r -- "$d"
```

- Yetkili çalışan Bash betiğinin başında `PATH=/usr/sbin:/usr/bin:/sbin:/bin` yaz.
- `PATH` içine `.` ekleme. CMD, `PATH` listesinden önce bulunduğun klasöre bakar. PowerShell ve Bash bakmaz, `.\` ya da `./` ister. İndirilenler klasöründe komut çalıştırma.

## Geçici dosya ve izinler

Tahmin edilen ad (`/tmp/rapor.txt`) tehlikelidir. Aynı makinedeki biri o adı önceden oluşturabilir. `mktemp` benzersiz bir ad seçer ve dosyayı yalnız sana açık yaratır. `umask`, yeni dosyalardan kaldırılacak izinleri belirler. `022` ile dosyayı herkes okur (644), `077` ile yalnız sen (600). Gizli veri yazacak betiğin başına `umask 077` koy, sonucu `stat -c %a dosya` ile gör. Windows'ta `$env:TEMP` kendi profilindedir, dosya klasörün izinlerini alır.

## Sırlar nereden sızar?

| Yer | Nasıl görünür? | Önlem |
| :--- | :--- | :--- |
| Argüman | Süreç listesi | Standart girdiden ya da dosyadan oku |
| Komut geçmişi | Geçmiş dosyası | Gizli sor, satıra yazma |
| Günlük | `set -x`, `Start-Transcript`, hata iletisi | İzlemeyi kapat, değeri maskele |
| Ortam değişkeni | Başlattığın her program okur | Kısa tut, işten sonra sil |
| Depo | Eski commit | Sırrı iptal et, yenisini üret |

Argümanın görünmesini kendin dene: `sleep 60 &` çalıştır, sonra `ps -ef | grep sleep` satırındaki `60` değerine bak.

Gizli sorma ve ortam değişkenini [28. derste](../4-workflow/28-json-api.md) kurdun. Ortam değişkeni diske yazılmadığı için dosyadan iyidir, ama kasa değildir.

PowerShell'de `$kimlik = Get-Credential` ad ve parolayı birlikte sorar. Nesneyi `-Credential` parametresi olan komuta ver. `$kimlik.GetNetworkCredential().Password` parolayı açık metin yapar, bu satırı yalnız mecbur kalınca kullan. Gözetimsiz betik parola soramaz, bir kasadan okumalıdır. Microsoft'un **SecretManagement** modülü farklı kasalar için ortak komut sağlar: `Get-Secret -Name ApiAnahtari`. Ayrıca kurulur ve yanında bir kasa eklentisi ister. Microsoft modülü tamamlanmış sayıyor: yeni özellik eklemeyecek, yalnız güvenlik sorunlarını gidereceğini söylüyor.

## En az yetki

- Betiğin tamamını `sudo` ile çalıştırma. Yalnız gereken komuta yaz: `sudo systemctl restart nginx`.
- Yetki gerekmiyorsa reddet: Bash'te `[[ $EUID -ne 0 ]] || exit 1`. Yetki şartsa erken söyle: PowerShell'de `#Requires -RunAsAdministrator` satırı, yetkisiz oturumda betiği hiç başlatmaz.
- `root` ya da SYSTEM olarak çalışan betiğe, onun kaynak aldığı dosyalara ve bulunduğu klasöre sıradan kullanıcı yazamamalı. Yazabilen kişi o yetkiyi de alır.

## İmza ve çalıştırma ilkesi

Betiğini kod imzalama sertifikasıyla imzalarsan (`Set-AuthenticodeSignature`) alan kişi kimden geldiğini ve değişmediğini denetleyebilir. İmza kodun iyi olduğunu söylemez. Kendi ürettiğin sertifika yalnız sana güvenen makinelerde geçerlidir, deneme içindir. Çalıştırma ilkesi (`ExecutionPolicy`) güvenlik sınırı değildir. Kişi betiğin içeriğini pencereye yazarak da çalıştırabilir. İlke kazayı önler, saldırganı durdurmaz. Asıl sınır, hesabın yetkileri ve dosya izinleridir.

## Hız kazandıran kullanım

- `grep -nE '\beval\b|curl.*\|.*(ba)?sh' *.sh` Bash betiklerinde ilk bakılacak satırları bulur.
- `Select-String -Path *.ps1 -Pattern 'Invoke-Expression|\biex\b'` aynısını PowerShell için yapar.

## Sık karşılaşılan sorunlar

- **Komutu değişkene koydum, tırnaklar bozuldu:** `eval` ekleme, diziye geç.
- **`sudo` içinde komut bulunamıyor:** `sudo` çoğu dağıtımda kendi güvenli `PATH` değerini kullanır. Programın tam yolunu yaz.

## Kendini dene

1. `eval` örneğindeki girdiyi iki enjeksiyon satırı yazdıracak biçimde değiştir. Güvenli yolda ne oldu?
2. `icinde_mi` fonksiyonunu, `veri` içinden dışarıyı gösteren bir sembolik bağla dene.
3. Eski betiklerinden birini aç ve dış girdinin geçtiği her satır için baştaki üç soruyu yanıtla.

## Betik görevin

- **Görev:** Betiklerde riskli kalıpları ara ve raporla.
- **Dosya:** `scripts/security/script-audit.ps1` ve `.sh`
- **Gereksinimler:** Dosya ya da klasör alır, `.sh` ve `.ps1` dosyalarını okur, **çalıştırmaz ve değiştirmez**. Her bulguda dosya, satır numarası, kural adı ve önem derecesi yazar. JSON seçeneği vardır. Bulgu yoksa 0, varsa 1, hata olursa 2 ile çıkar.
- **Bitti sayılması için:**
  1. `eval`, `Invoke-Expression`, indirip çalıştırma ve sabit yazılmış parola örneklerini buluyor.
  2. Temiz bir betikte bulgu yok, kod 0.
  3. Boşluklu dosya adında satır numarası doğru.
  4. Olası bir sırrın değerini raporda maskeliyor.

<details>
<summary>İpuçları</summary>

1. Kuralları koda gömmeden bir listede tut: ad, düzenli ifade, önem, açıklama.
2. Bash: `find -print0`, `grep -nE`. PowerShell: `Get-ChildItem -Recurse -File`, `Select-String`, `ConvertTo-Json`.
3. Desen araması yorumdaki sözcüğü de bulur ve gizlenmiş kodu kaçırır. Kartında "bulgu yok" sonucunun güvenli anlamına gelmediğini yaz.

</details>

---

- **Önceki:** [Performans ve paralel çalışma](51-paralel-performans.md)
- **Sonraki:** [Modül ve ortak kütüphane](53-modul-kutuphane.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
