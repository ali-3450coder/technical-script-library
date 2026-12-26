---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 54. Depo yönetimi ve güvenli CI

Bu dersin sonunda testlerin Windows ve Linux'ta kendiliğinden çalışacak, ana dala denetimden geçmeyen değişiklik giremeyecek ve sırların iş akışından sızmayacak.

## Neden önemli?

Betiğin senin Windows makinende geçiyor, Linux'ta çalışmıyor. Bir gece yorgunken `main` dalına doğrudan push yaptın. Eklediğin hazır bir eylem de deponun yazma yetkisini alıyor. Üçü de birer ayarla önlenir. Bir kez kurarsın, sonra kural senin yerine hatırlar.

## İçeride ne oluyor?

[30. derste](../4-workflow/30-test-ci.md) tek makinede çalışan bir iş akışı okudun. Her iş (job) GitHub'da boş bir makinede başlar, bitince makine silinir.

```text
PR açıldı -> iş akışı dosyası okunur -> matris: [ubuntu] [windows]
                                          |  her makineye geçici GITHUB_TOKEN
                                          v
              ruleset: ikisi de yeşil mi? -> evet: birleştir düğmesi açılır
                                          -> hayır: main değişmez
```

**GITHUB_TOKEN**, iş boyunca geçerli olan geçici anahtardır. İşteki **her adım**, başkasının yazdığı eylem de, onun yetkisini kullanabilir. Dersin geri kalanı şu soruya dayanır: Bu adım kötü niyetli olsa ne yapabilirdi?

## 1. İki işletim sisteminde test

Bu dosya `.github/workflows/betik-test.yml` olur. Okurken tahmin et: kaç iş çalışır, Windows kalırsa Linux sonucu görünür mü?

```yaml
name: Betik testleri
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  test:
    strategy:
      fail-fast: false
      matrix:
        os: [ubuntu-latest, windows-latest]
    runs-on: ${{ matrix.os }}
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - name: Testleri calistir
        shell: pwsh
        run: ./tests/calistir.ps1
  sonuc:
    if: always()
    needs: [test]
    runs-on: ubuntu-latest
    steps:
      - name: Matrisin sonucunu denetle
        env:
          SONUC: ${{ needs.test.result }}
        run: test "$SONUC" = success
```

Üç iş çalışır: iki test ve `sonuc`. `fail-fast: false` olduğu için biri kalsa da diğeri sürer. Varsayılan `true`, ilk hatada kalanları iptal eder ve hatanın iki sistemde de olup olmadığını göremezsin.

- **Matris**, aynı işi listedeki her değerle ayrı makinede çalıştırır. Denetim adları `test (ubuntu-latest)` ve `test (windows-latest)` olur.
- **`sonuc` işi** hepsini tek ada bağlar. Matrise yeni sistem eklersen dal koruması bozulmaz. `if: always()` gereklidir: atlanan iş GitHub'da **başarılı** sayılır ve kırmızı testin üstünden geçilirdi.
- **`shell`** yazmazsan Windows'ta `pwsh`, Linux'ta `bash -e` kullanılır. `shell: bash` iki sistemde de çalışır ve `pipefail` açar. Windows PowerShell 5.1 için yalnız Windows'ta `shell: powershell` yaz.
- **`timeout-minutes`** varsayılanı 360 dakikadır. Takılan test altı saat beklemesin.

## 2. En az yetki

`permissions` içinde bir yetki yazınca yazmadıklarının **hepsi kapanır**. Dosyanın başına `contents: read` koy. Bir iş sürüm yayımlayacaksa yalnız o işin altına ayrı bir `permissions` bölümü açıp `contents: write` yaz. Testler okumayla kalsın.

`persist-credentials: false`, anahtarı `checkout` sonrasında Git ayarlarında bırakmaz. Aynı işte `git push` yapmıyorsan kapat.

### Eylemi sabitle

`@v7` bir etikettir ve sahibi onu başka koda taşıyabilir. 40 haneli commit SHA değeri taşınamaz. Güncel sürümü ve SHA değerini eylemin **kendi deposundan** al:

```powershell
$surum = gh api repos/actions/checkout/releases/latest --jq .tag_name
$sha = gh api "repos/actions/checkout/commits/$surum" --jq .sha
"uses: actions/checkout@$sha # $surum"
```

```bash
surum=$(gh api repos/actions/checkout/releases/latest --jq .tag_name)
sha=$(gh api "repos/actions/checkout/commits/$surum" --jq .sha)
printf 'uses: actions/checkout@%s # %s\n' "$sha" "$surum"
```

Sabitlenen eylem kendiliğinden düzelmez. Güncellemeyi **Dependabot** PR olarak getirsin, sondaki sürüm yorumunu da yenilesin. `.github/dependabot.yml`:

```yaml
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
```

`.github/CODEOWNERS` içine `/.github/ @kullanici-adin` yazarsan iş akışını değiştiren her PR'da inceleyici olarak eklenirsin. Onayı şart koşmak için aşağıdaki kuralda `require_code_owner_review` değerini `true` yap.

SHA yalnız yazdığın eylemi sabitler. GitHub'ın `gh actions-lock` eklentisi, eylemlerin kendi çağırdığı eylemleri de `actions.lock` dosyasında kilitler.

### Betik enjeksiyonu

`${{ }}` kabuktan **önce** açılır ve değer betiğin metnine yapışır. PR başlığını herkes yazabilir. Bunu yerelde canlandır (örnek Linux/WSL Bash içindir; aynı tehlike PowerShell adımında da geçerlidir). Hangi yol `ENJEKTE` satırını ayrı yazar?

```bash
d=$(mktemp -d) && cd "$d"
baslik='docs"; echo ENJEKTE; echo "'
sablon='echo "Başlık: @@"'
printf '%s\n' "${sablon/@@/$baslik}" > yapistirilmis.sh
cat yapistirilmis.sh
bash yapistirilmis.sh
echo '--- env ile'
echo 'echo "Başlık: $BASLIK"' > guvenli.sh
BASLIK="$baslik" bash guvenli.sh
cd / && rm -r -- "$d"
```

<details>
<summary>Beklenen</summary>

İlk dosyada `ENJEKTE` komut olarak çalışır. İkincide betiğin metni sabittir, başlık veri olarak kalır. Farklıysa: `yapistirilmis.sh` içeriğindeki tırnakları say.

</details>

İş akışındaki karşılığı şudur. `github.event` altındaki başlık, gövde, dal adı ve yorumlar hep böyle alınır:

```yaml
steps:
  - name: PR basligini yaz
    env:
      BASLIK: ${{ github.event.pull_request.title }}
    run: |
      echo "Başlık: $BASLIK"
```

Bu blok bir işin içine girer. `run: |` komutu olduğu gibi alır. Tek satırda yazsaydın `Başlık:` içindeki iki nokta ve boşluk YAML hatası olurdu. `pwsh` adımında aynı değere `$env:BASLIK` ile ulaşırsın.

## 3. Ana dalı koru

**Ruleset**, dala kimin nasıl yazabileceğini belirleyen kural kümesidir. Herkese açık depolarda ücretsizdir, özel depoda ücretli plan ister. Arayüzde: Settings, Rules, Rulesets, New ruleset, New branch ruleset. Komutla yapmak için şunu `koruma.json` olarak kaydet:

```json
{
  "name": "main-koruma", "target": "branch", "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "pull_request", "parameters": {
        "required_approving_review_count": 0, "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false, "require_last_push_approval": false,
        "required_review_thread_resolution": true } },
    { "type": "required_status_checks", "parameters": {
        "strict_required_status_checks_policy": true,
        "required_status_checks": [ { "context": "sonuc" } ] } }
  ]
}
```

Sırayla: dal silinemez, `--force` ile geçmiş yazılamaz, değişiklik PR ile gelir, `sonuc` yeşil olmadan birleşmez. Tek kişilik depoda onay sayısı `0` kalmalı, kendi PR'ını onaylayamazsın. Ekipte `1` yap. Önce iş akışını bir PR'da çalıştır, `sonuc` adını gör, sonra kuralı ekle. (CMD'de `#` ile başlayan satırı yazma.)

```bash
# Sistemi değiştirir: GitHub deposuna kural ekler
gh api --method POST "repos/{owner}/{repo}/rulesets" --input koruma.json --jq .id
gh ruleset check main
```

`gh`, `{owner}` ve `{repo}` yerine bulunduğun deponun adını koyar. Geri alma: `gh ruleset list` ile numarayı bul, `gh api --method DELETE "repos/{owner}/{repo}/rulesets/NUMARA"`. Kendini kilitlersen kuralı silmek yerine `enforcement` değerini arayüzden geçici olarak Disabled yap.

## 4. Sır ekleme ve kullanma

Sırrı depoya değil GitHub'ın şifreli alanına koy. Komut değeri gizli sorar, geçmişe yazılmaz:

```bash
# Sistemi değiştirir: GitHub deposuna sır ekler
gh secret set API_ANAHTARI
gh secret list
```

Değer sonradan okunamaz, yalnız değiştirilir. Geri alma: `gh secret delete API_ANAHTARI`. İş akışında yalnız kullanan **adıma** ver:

```yaml
steps:
  - name: Servisi sorgula
    env:
      API_ANAHTARI: ${{ secrets.API_ANAHTARI }}
    run: |
      if [ -z "$API_ANAHTARI" ]; then echo "Sır yok, adım atlandı."; exit 0; fi
      ./scripts/sorgula.sh
```

- **Fork'tan gelen PR sır almaz**, değer boş gelir. Yoksa bir yabancı `echo` ile anahtarını okurdu. Testlerin sırsız da çalışmalı.
- **`pull_request_target` ile bunu aşma.** Bu olay sırları ve yazma yetkisini verir. PR'ın kodunu orada çalıştırırsan anahtarı yabancıya teslim edersin.
- **Maskeleme yedektir.** GitHub günlükte sırrın aynısını `***` yapar. Kesilmiş ya da Base64 olmuş hâlini tanımaz.
- **Sızdıysa sırayla:** Önce sırrı veren serviste **iptal et**, yenisini üret ve `gh secret set` ile değiştir. Sonra servisin kayıtlarında yabancı kullanım ara, günlüğü sil. Commit'i silmek yetmez, kopyası alınmış olabilir.

## Hız kazandıran kullanım

- `gh pr checks --watch` denetimler bitene kadar bekler, biri kalırsa hata koduyla çıkar.
- `gh run rerun --failed NUMARA` yalnız kalan işleri yeniden çalıştırır.
- `git grep -nE "uses: .+@v?[0-9.]+( |$)" .github/workflows` SHA ile sabitlenmemiş eylemleri bulur.

## Sık karşılaşılan sorunlar

- **"Waiting for status to be reported":** Kuraldaki ad iş adıyla aynı değil ya da iş akışı o PR'da hiç başlamadı. Zorunlu iş akışına `paths` süzgeci koyma.
- **"Resource not accessible by integration":** İşin yetkisi yetmiyor. Hangi yetkinin eksik olduğunu bul, yalnız o işe ekle. `write-all` yazma.
- **`if: secrets.X` çalışmıyor:** Sırlar `if` içinde kullanılamaz. Değeri `env` ile alıp betikte denetle.

## Kendini dene

1. Bu deponun [lint.yml](../../.github/workflows/lint.yml) dosyasını oku. `permissions` ve `persist-credentials` nasıl ayarlanmış; hangi eylem hâlâ commit SHA yerine sürüm etiketiyle duruyor?
2. `sonuc` işinden `if: always()` satırını silersen Windows testi kaldığında ne olur?
3. Bir PR'ın dal adını dosya adı olarak kullanan adımı güvenli yaz. `env` yeterli mi, [52. dersteki](52-guvenli-betik.md) hangi denetim de gerekir?

## Betik görevin

- **Görev:** Kendi betik testlerini her PR'da Windows ve Linux'ta çalıştır.
- **Dosya:** `.github/workflows/script-tests.yml`
- **Gereksinimler:** PowerShell sürümün iki sistemde `pwsh` ile, ayrıca Windows'ta 5.1 ile sınanır. Bash sürümün Linux'ta sınanır. Yetki yalnız okumadır, eylemler SHA ile sabittir, süre sınırı vardır. `lint.yml` aynı kalır.
- **Bitti sayılması için:**
  1. PR'da her sistem ayrı satırda, hepsini özetleyen iş tek adla görünüyor.
  2. Yalnız Windows'ta kalan bilerek bozuk bir test özeti kırmızı yapıyor, Linux sonucu yine görünüyor.
  3. Testler hiçbir sır olmadan geçiyor.
  4. Bozuk testi dalından çıkarınca hepsi yeşile dönüyor.

<details>
<summary>İpuçları</summary>

- Sıra: test dosyasını yerelde çalıştır, hatada 0 dışında kodla çıktığını gör, iş akışını dalda ekle, PR'da bak, bilerek boz, düzelt.
- Bak: `strategy.matrix.include`, `if: runner.os == 'Windows'`, `shell: powershell`, `needs`.
- YAML'ı göndermeden yerelde ayrıştır, girinti hatası iş akışını hiç başlatmaz.

</details>

---

- **Önceki:** [Modül ve ortak kütüphane](53-modul-kutuphane.md)
- **Sonraki:** [Bitirme projesi: betiğini yayımla](55-bitirme-projesi.md)
- **Hızlı rehber:** [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
