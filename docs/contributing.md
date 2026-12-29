# Katkı

1. Bir dal aç: `git switch -c ders/konu-adi`.
2. Ders için [ders şablonunu](../templates/lesson.md), betik için [PowerShell](../templates/script.ps1) ve [Bash](../templates/script.sh) şablonunu, kartı için [kart şablonunu](../templates/script.md) kullan.
3. Betiği `scripts/<konu>/` altına koy. Windows (`.ps1`) ve Linux (`.sh`) sürümü aynı adı taşır, ikisinin tek `.md` kartı olur.
4. Yeni sayfayı [Harita](../MAP.md) üzerinden bağla. Dersi, betiği ve rehberi birbirine bağla.
5. Komutları gerçekten çalıştırıp dene ve dersin başındaki `guncelleme` tarihini yenile.
6. Terimleri [sözlükteki](../reference/terms.md) anlamıyla kullan.
7. `python .github/check_lessons.py` ve `python .github/check_links.py` temizse PR aç.

CI her PR'da betikleri (Bash için ShellCheck dahil), ders yapısını, PowerShell ve Bash bloklarının sözdizimini ve bağlantıları denetler. Ayda bir de bir yıldır gözden geçirilmeyen dersleri bildirir.

---

[Harita](../MAP.md) · [Manifesto](../MANIFESTO.md)
