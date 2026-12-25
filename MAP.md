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
4. [Komut yapısı ve yardım alma](lessons/1-basics/04-yardim-alma.md) *(geliştirilme sürecinde)*
5. [Metin okuma ve arama](lessons/1-basics/05-metin-okuma.md) *(geliştirilme sürecinde)*
6. [Yönlendirme ve boru hattı](lessons/1-basics/06-yonlendirme.md) *(geliştirilme sürecinde)*
7. [Değişkenler ve ortam](lessons/1-basics/07-degiskenler.md) *(geliştirilme sürecinde)*
8. [İlk betiğin](lessons/1-basics/08-ilk-betik.md) *(geliştirilme sürecinde)*
9. [Koşullar ve döngüler](lessons/1-basics/09-kosul-dongu.md) *(geliştirilme sürecinde)*
10. [Fonksiyon, parametre ve hata yönetimi](lessons/1-basics/10-fonksiyon-hata.md) *(geliştirilme sürecinde)*

## 2. Güvenlik

Bilgisayarında ne çalıştığını, kimin eriştiğini ve neyin açık olduğunu görürsün.

11. [Kullanıcılar ve izinler](lessons/2-security/11-kullanici-izin.md) *(geliştirilme sürecinde)*
12. [Süreçler ve servisler](lessons/2-security/12-surec-servis.md) *(geliştirilme sürecinde)*
13. [Açık portları bulma ve kapatma](lessons/2-security/13-acik-portlar.md)
14. [Güvenlik duvarı](lessons/2-security/14-guvenlik-duvari.md) *(geliştirilme sürecinde)*
15. [Günlük kayıtlarını okuma](lessons/2-security/15-gunluk-kayitlari.md) *(geliştirilme sürecinde)*
16. [Dosya doğrulama ve betik güvenliği](lessons/2-security/16-dosya-dogrulama.md) *(geliştirilme sürecinde)*

## 3. Sistem yönetimi

Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün.

17. [Sistem bilgisi ve sağlık](lessons/3-sysadmin/17-sistem-sagligi.md) *(geliştirilme sürecinde)*
18. [Disk ve depolama](lessons/3-sysadmin/18-disk-depolama.md) *(geliştirilme sürecinde)*
19. [Program kurma ve güncelleme](lessons/3-sysadmin/19-paket-yonetimi.md) *(geliştirilme sürecinde)*
20. [Ağ teşhisi](lessons/3-sysadmin/20-ag-teshisi.md) *(geliştirilme sürecinde)*
21. [Yedekleme ve geri yükleme](lessons/3-sysadmin/21-yedekleme.md) *(geliştirilme sürecinde)*
22. [Zamanlanmış görevler](lessons/3-sysadmin/22-zamanlanmis-gorev.md) *(geliştirilme sürecinde)*
23. [SSH ile uzak yönetim](lessons/3-sysadmin/23-uzak-yonetim.md) *(geliştirilme sürecinde)*

## 4. Geliştirici iş akışı

Git, metin işleme ve otomasyonla günlük işleri hızlandırırsın.

24. [Git temelleri](lessons/4-workflow/24-git-temelleri.md) *(geliştirilme sürecinde)*
25. [GitHub ve pull request](lessons/4-workflow/25-github-pr.md) *(geliştirilme sürecinde)*
26. [Terminalini hızlandırma](lessons/4-workflow/26-terminal-ayarlari.md) *(geliştirilme sürecinde)*
27. [İleri metin işleme](lessons/4-workflow/27-metin-isleme.md) *(geliştirilme sürecinde)*
28. [JSON ve web servisleri](lessons/4-workflow/28-json-api.md) *(geliştirilme sürecinde)*
29. [WSL ile iki dünyayı birleştirme](lessons/4-workflow/29-wsl.md) *(geliştirilme sürecinde)*
30. [Betikleri test etme ve CI](lessons/4-workflow/30-test-ci.md) *(geliştirilme sürecinde)*

## Hızlı rehber

- [Dosya ve klasör](reference/files.md): Dosyaları bulma, karşılaştırma, taşıma ve arşivleme.
- [Metin ve arama](reference/text.md): Dosya içinde arama, süzme, sayma ve değiştirme.
- [Süreç ve servis](reference/processes.md): Çalışan programları, servisleri ve görevleri yönetme.
- [Ağ ve port](reference/network.md): Bağlantı, DNS, port ve web isteği.
- [Sistem bilgisi](reference/system.md): Makine, disk, kullanıcı, ortam ve yardım.

## Betikler

| Betik | Görev | Platform |
| :--- | :--- | :--- |
| [open-ports](scripts/network/open-ports.md) | Açık portları bulur, onayla kapatır | Windows, Linux |
| [system-health](scripts/system/system-health.md) | Sistem ve boş disk alanını raporlar | Windows, Linux |

**Geliştirilme sürecindeki betikler**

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

## Proje

- [Manifesto](MANIFESTO.md)
- [Kurulum ve Obsidian](docs/installation.md)
- [Kullanım](docs/usage.md)
- [Güvenlik](docs/security.md)
- [Katkı](docs/contributing.md)
- [Ders şablonu](templates/lesson.md) · [Betik şablonu](templates/script.md)
