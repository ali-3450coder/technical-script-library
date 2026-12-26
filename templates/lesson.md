---
durum: hazır
guncelleme: YYYY-AA-GG
tags: [ders, konu]
---

# 00. Ders adı

Bu dersin sonunda ne yapabileceğini tek cümleyle yaz.

## Neden önemli?

Günlük hayattan tek bir durum. İki üç cümle yeter.

## Konu: sıfırdan uzmanlığa

Şu sırayla ilerle:

1. **Mantık:** Bu nedir, içeride nasıl çalışır, kural neden var? Gerekirse küçük bir `text` çizimi.
2. **Temel kullanım:** En sık yapılan iş, üç kabukta.
3. **Uzman kısmı:** Sınırlar, tuzaklar, bilen birinin baktığı yer.
4. **Gerçek görev:** Uygulama ve betik görevi.

Yeni terimi ilk geçtiği yerde sözlükteki tanımla açıkla.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Yapılacak iş | `komut` | `komut` | `komut` |

## Uygulama

Zararsız bir deneme klasöründe, adım adım. Klasörü ilk adım açar, son adım siler. Komut üç kabukta aynıysa tek blok yeter. Her adım aynı kalıptadır: **tahmin et, çalıştır, karşılaştır.** Etkileşimli blok 15 satırı geçmez, geçiyorsa böl. Örnek betik dosyası uzun kalabilir, önüne bir okuma sorusu koy.

**1. Adımın amacı.** Tek cümle. **Tahmin:** Çalıştırmadan yanıtlanacak tek soru.

```bash
echo "en çok birkaç satır komut"
```

<details><summary>Beklenen</summary>

Gerçek çalıştırmadan alınmış çıktı ve kısa nedeni. **Farklıysa:** En olası neden ve ne yapılacağı.

</details>

**Son adım: bilerek boz.** Çalışan şeyin tek parçasını değiştir, sonucu tahmin ettir. Okuyan, o parçanın neden orada olduğunu böyle görür.

Birbirine bağlı blokları aynı terminalde art arda da dene. Yönetici yetkisi isteyen veya sistemi değiştiren bloğun ilk satırı bunu söyler: `# Yönetici gerekir` ya da `# Sistemi değiştirir`. CMD'de `rem` kullanılır. Böyle bir bloğun geri alma adımı da yazılır.

## Hız kazandıran kullanım

Konuyu bilen birinin bile işine yarayacak iki üç kısa komut.

## Sık karşılaşılan sorunlar

- **Belirti:** Çözüm.

## Kendini dene

1. Yanıtı derste doğrudan verilmeyen küçük görevler.

## Betik görevin

Betiği okuyan yazar, ders hazır çözüm vermez.

- **Görev:** Betiğin tek cümlelik işi.
- **Dosya:** `scripts/<konu>/<ad>.ps1` ve `.sh`
- **Gereksinimler:** Girdi, çıktı, hata durumu. Sistemi değiştiriyorsa prova modu ve onay.
- **Bitti sayılması için:** Çalıştırıp görebileceğin üç dört ölçüt.

<details>
<summary>İpuçları</summary>

Kullanılacak komut adları ve düşünme sırası. Tam çözüm değil.

</details>

---

<!-- Dosyayı lessons/<bolum>/ altına kopyalayınca yolları ../../MAP.md yap. -->
- **Önceki:** Önceki ders bağlantısı (`../<bolum>/<onceki>.md`)
- **Sonraki:** Sonraki ders bağlantısı (`../<bolum>/<sonraki>.md`)
- **Hızlı rehber:** İlgili rehber bağlantısı (`../../reference/<rehber>.md`)
- **Tüm konular:** [Harita](../MAP.md)
