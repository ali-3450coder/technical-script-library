---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, production]
---

# 55. Bitirme projesi: betiğini yayımla

Bu dersin sonunda kütüphanenin en kapsamlı betiğini kendin tasarlayacak, test edecek ve sürüm numarasıyla yayımlayacaksın.

## Neden önemli?

Bir betiğin sende çalışması ile başkasının ona güvenmesi arasında büyük fark vardır. O fark kodda değil, çevresindedir: açık bir söz, hata durumları, testler, belge ve sürüm. Bu derste hazır çözüm yok. Yol, ölçüt ve puan tablosu var.

## Betik görevin

- **Görev:** Bilgisayarın bakım durumunu tek raporda topla.
- **Dosya:** `scripts/system/maintenance-report.ps1` ve `.sh`, ikisinin ortak kartı `maintenance-report.md`
- **Gereksinimler:** Rapor dört bölümdür: sistem sağlığı, en büyük dosyalar, bekleyen güncellemeler, dinleyen portlar. Metin ve JSON çıktı verir. İncelediği sistemi değiştirmez: güncelleme kurmaz, dosya silmez, süreç kapatmaz. İstenirse raporu dosyaya yazar. Dosya yarım kalmaz, var olan raporun üstüne onaysız yazılmaz. Bir bölüm başarısız olursa diğerleri yine raporlanır.
- **Bitti sayılması için:** Aşağıdaki puan tablosunda en az 80 puan ve zorunlu satırların tamamı. 80 altındaysan en düşük satırı seç, ilgili derse dön ve yalnız onu düzelt.

<details>
<summary>İpuçları</summary>

1. Parçaların çoğunu yazdın: [17](../3-sysadmin/17-sistem-sagligi.md), [18](../3-sysadmin/18-disk-depolama.md) ve [19. derslerin](../3-sysadmin/19-paket-yonetimi.md) görevlerine bak. Portlar için hazır [open-ports](../../scripts/network/open-ports.md) betiğini oku.
2. Her bölüm bir fonksiyon olsun ve aynı biçimde sonuç döndürsün: ad, durum, veri, hata iletisi. Önce veriyi topla, en son yazdır. Metin ve JSON aynı veriden üretilir.
3. PowerShell: `[pscustomobject]`, `ConvertTo-Json -Depth`. Bash: `jq -n --arg`, `timeout`. `jq` yoksa anlaşılır hata ver.

</details>

## Aşama 1: Gereksinimi yaz

Kod yazmadan önce yarım sayfa not tut. Şu soruları yanıtla:

1. Raporu kim, ne sıklıkla okuyacak? Hangi kararı verecek?
2. Hangi sistemlerde çalışacak? PowerShell 5.1 ve 7, hangi Linux dağıtımı?
3. Yönetici yetkisi olmadan neler görünmez? Rapor bunu nasıl söyler?
4. Bu betik neyi **yapmayacak**? En az üç madde yaz. Bu liste projenin büyümesini önler. Yeni fikri koda değil, "sonraki sürüm" listesine yaz.

## Aşama 2: Arayüzü tasarla

Bu tablo betiğin sözleşmesidir. İki sürüm de ona uyar. Boş kalan kararları sen ver:

| Parça | PowerShell | Bash | Karar |
| :--- | :--- | :--- | :--- |
| Taranacak klasör | `-Path` | `--path` | Varsayılan ne olacak? |
| Dosya sayısı | `-Top` | `--top` | Alt ve üst sınır? |
| Bölüm seçimi | `-Section` | `--section` | Hangi adlar? |
| Çıktı biçimi | `-Json` | `--json` | Alan adları iki sürümde aynı |
| Rapor dosyası | `-OutFile` | `--output` | Verilmezse yalnız ekran. Dosya varsa ne olur? |
| Prova | `-DryRun` | `--dry-run` | Neyin toplanacağını yazar |
| Sürüm | `-Version` | `--version` | Etiketle aynı numara, `v` olmadan |

| Çıkış kodu | Anlamı |
| :--- | :--- |
| 0 | Bütün bölümler alındı, uyarı yok |
| 1 | Rapor tam, en az bir uyarı var |
| 2 | Yanlış kullanım, iş başlamadı |
| 3 | En az bir bölüm alınamadı |

Veri standart çıktıya, ilerleme ve hata iletisi standart hataya gider. Örnek bir JSON çıktısını elle yaz ve iki sürümü de ona uydur.

## Aşama 3: İskeletten başla

1. `git switch -c betik/maintenance-report` ile dal aç.
2. [PowerShell şablonunu](../../templates/script.ps1) ve 10. derste yazdığın Bash şablonunu kopyala. Yalnız yardımı, seçenekleri ve çıkış kodu 2'yi çalıştır. PowerShell'de `ValidateRange` gibi kuralların hatası 2 değil 1 kodu verir, kod 2 için sınırı betiğin içinde denetle. Dört bölüm sahte veri döndürsün.
3. JSON çıktısını bu hâliyle `ConvertFrom-Json` ve `jq` ile doğrula. Commit et. Betik henüz işe yaramaz ama baştan sona çalışır. Bundan sonra hep çalışan bir şeyi iyileştirirsin.

## Aşama 4: Küçük adımlarla ilerle

Her bölüm için aynı döngüyü kur: sahte veriyi gerçeğiyle değiştir, çalıştır, testini yaz, commit et. Kolaydan zora sıra: sistem sağlığı, dinleyen portlar, büyük dosyalar, güncellemeler.

- Uzun süren bölüme zaman aşımı koy. Güncelleme sorgusu ağa çıkar ve dakikalarca sürebilir.
- Okunamayan klasörü say ve raporda yaz. Sessizce atlanan veri yanlış karar verdirir.
- Ortak günlük kodunu [53. derste](53-modul-kutuphane.md) yazdığın kütüphaneden al.
- Bir commit'in açıklaması "ve" ile uzuyorsa onu ikiye böl.

## Aşama 5: Bozmaya çalış

Testleri üç grupta yaz. Hazır liste bir başlangıçtır:

| Grup | Denenecek durum | Beklenen |
| :--- | :--- | :--- |
| Girdi | Olmayan klasör, `--top -5`, bilinmeyen seçenek | İleti standart hatada, kod 2 |
| Girdi | Boşluklu, Türkçe harfli ve `;` içeren dosya adı | Rapor ve JSON bozulmuyor |
| Ortam | Ağ kapalı, yetki yok, güncelleme aracı kurulu değil | Diğer bölümler geliyor, kod 3 |
| Kesinti | `Ctrl+C`, aynı rapor dosyasına aynı anda iki kopya | Eski rapor bozulmuyor, yarım rapor ve geçici dosya kalmıyor |

Ağı gerçekten kapatmadan da deneyebilirsin: güncelleme komutunu çağıran fonksiyonu testte hata veren bir sahtesiyle değiştir. Sonra statik analiz: `shellcheck`, `Invoke-ScriptAnalyzer` ve [52. derste](52-guvenli-betik.md) yazdığın `script-audit`. Susturduğun her uyarının yanına nedenini yaz. Hepsini [CI'ya](../4-workflow/30-test-ci.md) ekle.

## Aşama 6: Kartını yaz ve denet

[Kart şablonunu](../../templates/script.md) doldur: amaç, seçenekler, örnek çıktı, çıkış kodları, gereken yetki, risk, denenen sürümler. Sayfayı [Harita](../../MAP.md) üzerinden bağla. Örnek çıktıda gerçek kullanıcı adı, makine adı ve IP olmasın.

Sonra betiği tanımayan birine ver ve yalnız şunu söyle: "Bilgisayarındaki en büyük beş dosyayı bununla bul." Yardım etme, takıldığı yeri not al. Kişinin sorduğu her soru yardım metninde ya da kartta eksik bir cümledir. Çevrende kimse yoksa iki gün ara ver ve kendin dene.

## Aşama 7: Sürüm ver

**Anlamsal sürümleme** numaraya anlam yükler: `ANA.ARA.YAMA`.

| Değişiklik | Artan sayı | Örnek |
| :--- | :--- | :--- |
| Hata düzeltmesi, arayüz aynı | YAMA | `1.0.0` → `1.0.1` |
| Yeni seçenek, eskiler aynen çalışıyor | ARA | `1.0.1` → `1.1.0` |
| Seçenek adı, JSON alanı ya da çıkış kodu değişti | ANA | `1.1.0` → `2.0.0` |

`0.y.z` "henüz oturmadı" demektir, her şey değişebilir. `1.0.0`, 2. aşamadaki sözleşmeyi koruma sözüdür. Yayımlanmış sürümün içeriği değiştirilmez, düzeltme yeni numara alır.

Depo köküne `CHANGELOG.md` koy. Commit listesini kopyalama, kullanıcının farkını yaz:

```markdown
## [1.0.0] - 2026-12-25
### Eklendi
- maintenance-report: dört bölümlü bakım raporu, metin ve JSON çıktı.
```

**Etiket (tag)**, bir commit'e verilen kalıcı addır. Etikette `v` ön eki yaygındır, sürüm numarasının kendisi `1.0.0` olarak kalır. Önce deneme deposunda gör:

```bash
d="$(mktemp -d)" && cd "$d"
git init -q -b main
git config user.name "Ali"
git config user.email "ali@example.com"
echo '1.0.0' > surum.txt && git add surum.txt && git commit -q -m "feat: ilk sürüm"
git tag -a v1.0.0 -m "Sürüm 1.0.0"
git describe
cd / && rm -rf -- "$d"
```

`git describe`, `v1.0.0` yazar. Etiketten sonra commit eklenirse adın sonuna sayı ve kısa kimlik ekler.

PR birleşip CI yeşil olduktan sonra gerçek yayın, güncel `main` dalında yapılır. Bu depoda yazma iznin yoksa kendi fork'unda çalış. Notları önceden `surum-notu.md` dosyasına yaz:

```bash
# Sistemi değiştirir: etiketi ve sürümü GitHub'da yayımlar
git tag -a v1.0.0 -m "Sürüm 1.0.0"
git push origin v1.0.0
gh release create v1.0.0 --verify-tag --draft --title "v1.0.0" --notes-file surum-notu.md
gh release edit v1.0.0 --draft=false
```

`--verify-tag`, uzakta etiket yoksa durur. Yazmazsan `gh` etiketi varsayılan dalın son hâlinden kendisi oluşturur. `--draft` taslak açar, son satır onu herkese yayımlar.

Yanlış sürümü geri almak için:

```bash
# Sistemi değiştirir: sürümü ve etiketi siler
gh release delete v1.0.0 --cleanup-tag
git tag -d v1.0.0
```

Silmek, sürümü indirmiş kişiden onu geri almaz. Taslak aşamasını geçtiyse silmek yerine düzeltip `1.0.1` yayımla.

## Aşama 8: Bakım

- Hata bildirimi gelince önce hatayı gösteren testi yaz, sonra düzelt.
- Bir seçeneği kaldıracaksan önce bir ARA sürümde uyarı ver, sonraki ANA sürümde kaldır.
- Yeni PowerShell, Bash ya da dağıtım sürümü çıkınca testleri orada da çalıştır ve kartı güncelle.

## Puan tablosu

| Ölçüt | Puan |
| :--- | :--- |
| **Zorunlu:** İncelediği sistemi değiştirmiyor, dört bölüm gerçek veri veriyor | 20 |
| **Zorunlu:** Kötü girdide kod 2, eksik bölümde kod 3 | 15 |
| **Zorunlu:** Girdi komut olarak çalışmıyor, çıktıda sır yok | 10 |
| İki sürüm aynı JSON alanlarını veriyor | 15 |
| Testler başarılı ve hatalı durumları kapsıyor, CI'da geçiyor | 15 |
| Yalnız yardım metniyle kullanılabiliyor, bir başkası denedi | 10 |
| Yarıda kesilme ve ikinci kopya güvenli | 5 |
| Kart, CHANGELOG, sürüm numarası ve etiket tamam | 10 |

## Hız kazandıran kullanım

- `git log --oneline v1.0.0..HEAD` son sürümden beri gelenleri listeler, CHANGELOG yazarken bak.
- `gh release list` yayımlanmış sürümleri gösterir.

## Sık karşılaşılan sorunlar

- **Proje bitmiyor:** Kapsamı küçült. İki bölümle `0.1.0`, dört bölümle `1.0.0` çıkar.
- **İki sürüm farklı sonuç veriyor:** Karşılaştırmaya veriyle başla. Aynı klasörü WSL'den de tara, alanları tek tek eşle.
- **`tag already exists`:** O numara kullanılmış. Yayımlanmış etiketi taşıma, yeni numara ver.

## Kendini dene

1. `boot_time` alanının adını `baslangic` yaptın. Yeni numara ne olur? Ya yanına ikinci alan ekleseydin?
2. Betiğini bir hafta zamanlanmış görev olarak çalıştır. Hangi satırları hiç okumadın? Onları çıkar.
3. Bir arkadaşının betiğini bu puan tablosuyla değerlendir ve en yararlı tek öneriyi yaz.

## Tamamladıysan artık ne yapabilirsin?

- Üç terminalde bir işi araştırır, dener ve güvenle otomatikleştirirsin.
- Başkasının betiğini çalıştırmadan önce okuyup riskini söylersin.
- Fikirden sürüme kadar bir aracı test ve belgesiyle yayımlar, açık kaynak projelere katkı verirsin.

Buradan sonra iki yol var. Kendi işinde her hafta tekrarladığın bir şeyi seç ve aynı sekiz aşamayla araca dönüştür. Ya da bu kütüphaneye dön: [Katkı](../../docs/contributing.md) sayfasını oku ve öğrenirken takıldığın dersi düzelt. Takıldığın yeri en iyi sen anlatırsın.

---

- **Önceki:** [Depo yönetimi ve güvenli CI](54-depo-yonetimi.md)
- **Hızlı rehber:** [Betik yazma](../../reference/scripting.md) · [Git ve GitHub](../../reference/git.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
