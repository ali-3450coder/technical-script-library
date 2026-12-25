---
tags: [harita]
---

# Harita

Kütüphanenin merkezi. Her ders, rehber ve betik buraya bağlıdır. Obsidian'da grafik görünümünün ortasında bu sayfa durur.

## 1. Temel

Terminali ilk kez açan biri kendi betiğini yazabilir hâle gelir.

1. [Terminal nedir, nasıl açılır?](lessons/1-basics/01-terminal-nedir.md)
2. [Klasörlerde yön bulma](lessons/1-basics/02-yon-bulma.md)
3. [Dosya oluşturma, kopyalama, silme](lessons/1-basics/03-dosya-islemleri.md)
4. [Komut yapısı ve yardım alma](lessons/1-basics/04-yardim-alma.md)
5. [Metin okuma ve arama](lessons/1-basics/05-metin-okuma.md)
6. [Yönlendirme ve boru hattı](lessons/1-basics/06-yonlendirme.md)
7. [Değişkenler ve ortam](lessons/1-basics/07-degiskenler.md)
8. [İlk betiğin](lessons/1-basics/08-ilk-betik.md)
9. [Koşullar ve döngüler](lessons/1-basics/09-kosul-dongu.md)
10. [Fonksiyon, parametre ve hata yönetimi](lessons/1-basics/10-fonksiyon-hata.md)

## 2. Güvenlik

Bilgisayarında ne çalıştığını, kimin eriştiğini ve neyin açık olduğunu görürsün.

11. [Kullanıcılar ve izinler](lessons/2-security/11-kullanici-izin.md)
12. [Süreçler ve servisler](lessons/2-security/12-surec-servis.md)
13. [Açık portları bulma ve kapatma](lessons/2-security/13-acik-portlar.md)
14. [Güvenlik duvarı](lessons/2-security/14-guvenlik-duvari.md)
15. [Günlük kayıtlarını okuma](lessons/2-security/15-gunluk-kayitlari.md)
16. [Dosya doğrulama ve betik güvenliği](lessons/2-security/16-dosya-dogrulama.md)

## 3. Sistem yönetimi

Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün.

17. [Sistem bilgisi ve sağlık](lessons/3-sysadmin/17-sistem-sagligi.md)
18. [Disk ve depolama](lessons/3-sysadmin/18-disk-depolama.md)
19. [Program kurma ve güncelleme](lessons/3-sysadmin/19-paket-yonetimi.md)
20. [Ağ teşhisi](lessons/3-sysadmin/20-ag-teshisi.md)
21. [Yedekleme ve geri yükleme](lessons/3-sysadmin/21-yedekleme.md)
22. [Zamanlanmış görevler](lessons/3-sysadmin/22-zamanlanmis-gorev.md)
23. [SSH ile uzak yönetim](lessons/3-sysadmin/23-uzak-yonetim.md)

## 4. Geliştirici iş akışı

Git, metin işleme ve otomasyonla günlük işleri hızlandırırsın.

24. [Git temelleri](lessons/4-workflow/24-git-temelleri.md)
25. [GitHub ve pull request](lessons/4-workflow/25-github-pr.md)
26. [Terminalini hızlandırma](lessons/4-workflow/26-terminal-ayarlari.md)
27. [İleri metin işleme](lessons/4-workflow/27-metin-isleme.md)
28. [JSON ve web servisleri](lessons/4-workflow/28-json-api.md)
29. [WSL ile iki dünyayı birleştirme](lessons/4-workflow/29-wsl.md)
30. [Betikleri test etme ve CI](lessons/4-workflow/30-test-ci.md)

## 5. Üretici

Başkasının güvenle çalıştıracağı profesyonel betikler yazıp yayımlarsın.

31. [Tırnak, kaçış ve genişletme](lessons/5-production/31-tirnak-genisletme.md)
32. [Diziler ve karma tablolar](lessons/5-production/32-veri-yapilari.md)
33. [Nesne ve metin akışıyla çalışma](lessons/5-production/33-nesne-akis.md)
34. [Profesyonel komut arayüzü](lessons/5-production/34-komut-arayuzu.md)
35. [Sağlam betik: temizlik, kilit, yeniden deneme](lessons/5-production/35-saglam-betik.md)
36. [Hata ayıklama ve günlük tutma](lessons/5-production/36-hata-ayiklama.md)
37. [Performans ve paralel çalışma](lessons/5-production/37-paralel-performans.md)
38. [Güvenli betik yazma](lessons/5-production/38-guvenli-betik.md)
39. [Modül ve ortak kütüphane](lessons/5-production/39-modul-kutuphane.md)
40. [Bitirme projesi: betiğini yayımla](lessons/5-production/40-bitirme-projesi.md)

## Hızlı rehber

- [Dosya ve klasör](reference/files.md): Dosyaları bulma, karşılaştırma, taşıma ve arşivleme.
- [Metin ve arama](reference/text.md): Dosya içinde arama, süzme, sayma ve değiştirme.
- [Süreç ve servis](reference/processes.md): Çalışan programları, servisleri ve görevleri yönetme.
- [Ağ ve port](reference/network.md): Bağlantı, DNS, port ve web isteği.
- [Sistem bilgisi](reference/system.md): Makine, disk, kullanıcı, ortam ve yardım.
- [Betik yazma](reference/scripting.md): Değişken, döngü, girdi, hata ve çıktı yazımı.
- [Terimler sözlüğü](reference/terms.md): Teknik terimlerin Türkçesi, İngilizcesi ve anlamı.

## Betikler

| Betik | Görev | Platform |
| :--- | :--- | :--- |
| [open-ports](scripts/network/open-ports.md) | Açık portları bulur, onayla kapatır | Windows, Linux |
| [system-health](scripts/system/system-health.md) | Sistem ve boş disk alanını raporlar | Windows, Linux |

**Sıradaki betikler**

Bunlar ilgili dersin sonunda görev olarak duruyor. Yazıldıkça tabloya eklenir.

- Yönetici hesapları raporu ([Kullanıcılar ve izinler](lessons/2-security/11-kullanici-izin.md))
- Açılışta çalışan programlar raporu ([Süreçler ve servisler](lessons/2-security/12-surec-servis.md))
- Etkin kurallar raporu ([Güvenlik duvarı](lessons/2-security/14-guvenlik-duvari.md))
- Başarısız oturum açma raporu ([Günlük kayıtlarını okuma](lessons/2-security/15-gunluk-kayitlari.md))
- Klasör bütünlük denetimi ([Dosya doğrulama ve betik güvenliği](lessons/2-security/16-dosya-dogrulama.md))
- Büyük dosya raporu ve geçici dosya temizliği ([Disk ve depolama](lessons/3-sysadmin/18-disk-depolama.md))
- Güncelleme denetimi ([Program kurma ve güncelleme](lessons/3-sysadmin/19-paket-yonetimi.md))
- Adım adım bağlantı teşhisi ([Ağ teşhisi](lessons/3-sysadmin/20-ag-teshisi.md))
- Doğrulamalı klasör yedeği ([Yedekleme ve geri yükleme](lessons/3-sysadmin/21-yedekleme.md))
- Görev kurma ve kaldırma yardımcısı ([Zamanlanmış görevler](lessons/3-sysadmin/22-zamanlanmis-gorev.md))
- SSH ayar denetimi ([SSH ile uzak yönetim](lessons/3-sysadmin/23-uzak-yonetim.md))
- Taşınabilir profil örnekleri ([Terminalini hızlandırma](lessons/4-workflow/26-terminal-ayarlari.md))
- Toplu yeniden adlandırma ([İleri metin işleme](lessons/4-workflow/27-metin-isleme.md))
- Servis durum denetimi ([JSON ve web servisleri](lessons/4-workflow/28-json-api.md))
- Sorunlu dosya adı raporu ([Tırnak, kaçış ve genişletme](lessons/5-production/31-tirnak-genisletme.md))
- Envanter karşılaştırma ([Diziler ve karma tablolar](lessons/5-production/32-veri-yapilari.md))
- Günlük özeti ([Nesne ve metin akışıyla çalışma](lessons/5-production/33-nesne-akis.md))
- Toplu adres denetimi ([Performans ve paralel çalışma](lessons/5-production/37-paralel-performans.md))
- Riskli kalıp denetimi ([Güvenli betik yazma](lessons/5-production/38-guvenli-betik.md))
- Ortak günlük ve onay kütüphanesi ([Modül ve ortak kütüphane](lessons/5-production/39-modul-kutuphane.md))
- Bakım raporu ([Bitirme projesi](lessons/5-production/40-bitirme-projesi.md))

## Proje

- [Öğrenme yolu ve seviye sınavları](docs/learning-path.md)
- [Manifesto](MANIFESTO.md)
- [Kurulum ve Obsidian](docs/installation.md)
- [Katkı](docs/contributing.md)
- [Ders şablonu](templates/lesson.md) · [Betik şablonu](templates/script.md)
