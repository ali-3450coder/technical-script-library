# Katkı

1. Bir dal aç: `git switch -c ders/konu-adi`.
2. Ders için [ders şablonunu](../templates/lesson.md), betik için [betik şablonunu](../templates/script.md) kullan.
3. Betiği `scripts/<konu>/` altına koy. Windows (`.ps1`) ve Linux (`.sh`) sürümü aynı adı taşır, ikisinin tek `.md` kartı olur.
4. Yeni sayfayı [Harita](../MAP.md) üzerinden bağla. Dersi, betiği ve rehberi birbirine bağla.
5. Komutları gerçekten çalıştırıp dene, sonra PR aç.

CI her PR'da betik sözdizimini, Linux betiklerini ve sayfalar arasındaki bağlantıları denetler.

---

[Harita](../MAP.md) · [Manifesto](../MANIFESTO.md)
