# Öğrenme yolu

Hiç terminal açmamış birini, kendi betiklerini yazıp yayımlayan bir üreticiye dönüştüren plan. Dersleri sırayla izle. Her ders önceki derslerde öğrendiklerini kullanır.

## Seviyeler

| Seviye | Dersler | Bitirdiğinde |
| :--- | :--- | :--- |
| 1. Temel | 01-10 | Üç terminalde rahatça gezer, ilk betiklerini yazarsın. |
| 2. Güvenlik | 11-16 | Makinende ne çalıştığını, kimin yetkili olduğunu, neyin açık olduğunu bulursun. |
| 3. Sistem yönetimi | 17-23 | Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün. |
| 4. Geliştirici iş akışı | 24-35 | Projeni Git ve GitHub'da yönetir, kaybolan işi geri getirir, betiğini otomatik test edersin. |
| 5. Donanım | 36-44 | Bilgisayarının parçalarını tanır, darboğazı bulur, sistemi onarır, ekran kartını çalıştırırsın. |
| 6. Üretici | 45-55 | Başkasının güvenle çalıştıracağı profesyonel betik yazıp yayımlarsın. |

**Önerilen kısa yol:** 10. dersten sonra 24. dersi oku, sonra 11'e dön. Böylece yazdığın bütün betikleri baştan Git ile saklarsın.

## Bir ders nasıl çalışılır?

1. Oku ve blokları kendin **yaz**, yapıştırma. Parmakların da öğrenir.
2. Çıktıyı dersteki örnekle karşılaştır. Farklıysa nedenini bul.
3. "Kendini dene" sorularını derse bakmadan çöz.
4. Betik görevini yap. İpuçlarını yalnız takılınca aç.
5. Ertesi gün aynı görevi baştan, bakmadan yap. Yapabiliyorsan sonraki derse geç.

Bir derste bilmediğin bir sözcük görürsen [terimler sözlüğüne](../reference/terms.md) bak.

## Seviye sınavları

Her seviyenin sonunda bu işi derslere bakmadan yap. `--help`, `Get-Help` ve `man` serbesttir. Bütün ölçütler tamamsa seviyeyi geçtin.

### 1. Temel

Bir klasörü alıp dosyaları uzantılarına göre sayan ve sonucu dosyaya yazan bir betik yaz.

- [ ] Klasör adı dışarıdan verilir, boşluklu ad da çalışır.
- [ ] Klasör yoksa anlaşılır hata yazar ve 0'dan farklı kodla çıkar.
- [ ] PowerShell ve Bash sürümleri aynı sayıları verir.

### 2. Güvenlik

Kendi makinenin tek sayfalık güvenlik özetini çıkar.

- [ ] Yönetici yetkisi olan hesapları ve dinleyen portları sahipleriyle listeler.
- [ ] Beklemediğin her satır için "bu ne, neden var?" sorusunu yanıtlarsın.
- [ ] Hiçbir ayarı değiştirmeden yapılır.

### 3. Sistem yönetimi

Bir klasörü yedekle, bilerek bir dosyayı sil ve yedekten geri getir.

- [ ] Yedeğin doğruluğunu özetleri karşılaştırarak kanıtlarsın.
- [ ] İş zamanlanmış görev olarak çalışır, kaydı günlükte görünür.
- [ ] Görevi iz bırakmadan kaldırırsın.

### 4. Geliştirici iş akışı

Web servisinden JSON alan bir betiği dal, commit ve pull request ile kendi GitHub deposuna ekle. Sonra deneme kopyasında işini bilerek kaybet ve geri getir.

- [ ] Servis yanıt vermezse betik takılmaz, hata koduyla çıkar.
- [ ] En az bir geçen, bir de hata durumunu sınayan test vardır ve CI yeşildir.
- [ ] Aynı satırı değiştiren iki dalın çakışmasını çözersin, iki değişiklik de korunur.
- [ ] `git reset --hard` ile kaybolan commit'i `git reflog` ile geri getirirsin.
- [ ] Hangi değişikliğin geri getirilemeyeceğini ve nedenini açıklarsın.

### 5. Donanım

Bilgisayarının donanım ve sağlık raporunu çıkar, sonra bilerek yük oluşturup darboğazı kanıtla.

- [ ] İşlemci, bellek, disk ve varsa ekran kartı doğru listelenir. Seri numarası paylaşılmaz.
- [ ] Yük öncesi ve sırasında ölçüm alır, darboğazı sayıyla gösterirsin.
- [ ] Okunamayan değere "iyi" değil "denetlenemedi" yazarsın.
- [ ] Açılmayan bir sistem için onarım sırasını yazar, her adımın riskini söylersin.
- [ ] Gerçek diskte hiçbir bölüm ya da ayar değişmez, başlattığın yük kapanmıştır.

### 6. Üretici

[Bitirme projesini](../lessons/6-production/55-bitirme-projesi.md) tamamla ve betiğini tanımadığın birinin gözüyle dene.

- [ ] Yalnız `--help` ya da `Get-Help` çıktısı okunarak kullanılabilir.
- [ ] Yanlış girdi, yarıda kesilme ve ikinci kez çalıştırma güvenlidir.
- [ ] Statik analiz ve testler CI'da Windows ve Linux üzerinde geçer.
- [ ] Ana dal korumalıdır, iş akışı en az yetkiyle çalışır, depoda sır yoktur.
- [ ] Sürüm numarası, değişiklik notu ve yayımlanmış sürüm vardır.

## Profesyonel betik ölçütü

Her betik görevini bitirmeden bu listeden geçir. İşaretin yanındaki ders konuyu anlatır.

- [ ] Girdiyi doğrular, kötü girdide iş yapmadan durur (10, 48)
- [ ] Yardım metni ve belgelenmiş çıkış kodları vardır (48)
- [ ] Veri standart çıktıya, ileti standart hataya gider (06, 47)
- [ ] Boşluklu ve özel işaretli adlarla çalışır (45)
- [ ] Sistemi değiştiriyorsa prova modu ve onay vardır (10, 48)
- [ ] Yarıda kesilince arkasında çöp bırakmaz (49)
- [ ] Gizli bilgi içermez, girdiyi komut olarak çalıştırmaz (52)
- [ ] Testi vardır, statik analizden geçer (30)

## Dersler nasıl güncel kalıyor?

- Her dersin başındaki `guncelleme` tarihi, komutların son denendiği gündür.
- CI her değişiklikte ders yapısını, bağlantıları ve kod bloklarının sözdizimini denetler.
- Aylık denetim, bir yıldır gözden geçirilmeyen dersleri bildirir.
- Ders ile kendi makinen çelişirse yardım metnine güven ve [katkı](contributing.md) sayfasındaki yolla düzeltme gönder.

---

[Harita](../MAP.md) · [Manifesto](../MANIFESTO.md) · [Kurulum](installation.md)
