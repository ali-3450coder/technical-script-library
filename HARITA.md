---
tags: [harita]
---

# Harita

Kütüphanenin merkezi. Her ders, rehber ve betik buraya bağlıdır. Obsidian'da grafik görünümünün ortasında bu sayfa durur.

## 1. Temel

Terminali ilk kez açan biri kendi betiğini yazabilir hâle gelir.

1. [Terminal nedir, nasıl açılır?](dersler/1-temel/01-terminal-nedir.md)
2. [Klasörlerde yön bulma](dersler/1-temel/02-yon-bulma.md)
3. [Dosya oluşturma, kopyalama, silme](dersler/1-temel/03-dosya-islemleri.md)
4. [Komut yapısı ve yardım alma](dersler/1-temel/04-yardim-alma.md) *(geliştirilme sürecinde)*
5. [Metin okuma ve arama](dersler/1-temel/05-metin-okuma.md) *(geliştirilme sürecinde)*
6. [Yönlendirme ve boru hattı](dersler/1-temel/06-yonlendirme.md) *(geliştirilme sürecinde)*
7. [Değişkenler ve ortam](dersler/1-temel/07-degiskenler.md) *(geliştirilme sürecinde)*
8. [İlk betiğin](dersler/1-temel/08-ilk-betik.md) *(geliştirilme sürecinde)*
9. [Koşullar ve döngüler](dersler/1-temel/09-kosul-dongu.md) *(geliştirilme sürecinde)*
10. [Fonksiyon, parametre ve hata yönetimi](dersler/1-temel/10-fonksiyon-hata.md) *(geliştirilme sürecinde)*

## 2. Güvenlik

Bilgisayarında ne çalıştığını, kimin eriştiğini ve neyin açık olduğunu görürsün.

11. [Kullanıcılar ve izinler](dersler/2-guvenlik/11-kullanici-izin.md) *(geliştirilme sürecinde)*
12. [Süreçler ve servisler](dersler/2-guvenlik/12-surec-servis.md) *(geliştirilme sürecinde)*
13. [Açık portları bulma ve kapatma](dersler/2-guvenlik/13-acik-portlar.md)
14. [Güvenlik duvarı](dersler/2-guvenlik/14-guvenlik-duvari.md) *(geliştirilme sürecinde)*
15. [Günlük kayıtlarını okuma](dersler/2-guvenlik/15-gunluk-kayitlari.md) *(geliştirilme sürecinde)*
16. [Dosya doğrulama ve betik güvenliği](dersler/2-guvenlik/16-dosya-dogrulama.md) *(geliştirilme sürecinde)*

## 3. Sistem yönetimi

Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün.

17. [Sistem bilgisi ve sağlık](dersler/3-sistem/17-sistem-sagligi.md) *(geliştirilme sürecinde)*
18. [Disk ve depolama](dersler/3-sistem/18-disk-depolama.md) *(geliştirilme sürecinde)*
19. [Program kurma ve güncelleme](dersler/3-sistem/19-paket-yonetimi.md) *(geliştirilme sürecinde)*
20. [Ağ teşhisi](dersler/3-sistem/20-ag-teshisi.md) *(geliştirilme sürecinde)*
21. [Yedekleme ve geri yükleme](dersler/3-sistem/21-yedekleme.md) *(geliştirilme sürecinde)*
22. [Zamanlanmış görevler](dersler/3-sistem/22-zamanlanmis-gorev.md) *(geliştirilme sürecinde)*
23. [SSH ile uzak yönetim](dersler/3-sistem/23-uzak-yonetim.md) *(geliştirilme sürecinde)*

## 4. Geliştirici iş akışı

Git, metin işleme ve otomasyonla günlük işleri hızlandırırsın.

24. [Git temelleri](dersler/4-gelistirici/24-git-temelleri.md) *(geliştirilme sürecinde)*
25. [GitHub ve pull request](dersler/4-gelistirici/25-github-pr.md) *(geliştirilme sürecinde)*
26. [Terminalini hızlandırma](dersler/4-gelistirici/26-terminal-ayarlari.md) *(geliştirilme sürecinde)*
27. [İleri metin işleme](dersler/4-gelistirici/27-metin-isleme.md) *(geliştirilme sürecinde)*
28. [JSON ve web servisleri](dersler/4-gelistirici/28-json-api.md) *(geliştirilme sürecinde)*
29. [WSL ile iki dünyayı birleştirme](dersler/4-gelistirici/29-wsl.md) *(geliştirilme sürecinde)*
30. [Betikleri test etme ve CI](dersler/4-gelistirici/30-test-ci.md) *(geliştirilme sürecinde)*

## Hızlı rehber

- [Dosya ve klasör](rehber/dosya-ve-klasor.md): Dosyaları bulma, karşılaştırma, taşıma ve arşivleme.
- [Metin ve arama](rehber/metin-ve-arama.md): Dosya içinde arama, süzme, sayma ve değiştirme.
- [Süreç ve servis](rehber/surec-ve-servis.md): Çalışan programları, servisleri ve görevleri yönetme.
- [Ağ ve port](rehber/ag-ve-port.md): Bağlantı, DNS, port ve web isteği.
- [Sistem bilgisi](rehber/sistem-bilgisi.md): Makine, disk, kullanıcı, ortam ve yardım.

## Betikler

| İş | Windows | Linux |
| :--- | :--- | :--- |
| Açık portları bul, onayla kapat | [Get-OpenPort](scripts/windows/network/Get-OpenPort.md) | [open_ports](scripts/linux/network/open_ports.md) |
| Sistem sağlığı raporu | [Get-SystemHealthSnapshot](scripts/windows/maintenance/Get-SystemHealthSnapshot.md) | [system_health_snapshot](scripts/linux/maintenance/system_health_snapshot.md) |

**Geliştirilme sürecindeki betikler**

- Yönetici hesapları raporu ([Kullanıcılar ve izinler](dersler/2-guvenlik/11-kullanici-izin.md))
- Açılışta çalışan programlar raporu ([Süreçler ve servisler](dersler/2-guvenlik/12-surec-servis.md))
- Etkin kurallar raporu ([Güvenlik duvarı](dersler/2-guvenlik/14-guvenlik-duvari.md))
- Başarısız oturum açma raporu ([Günlük kayıtlarını okuma](dersler/2-guvenlik/15-gunluk-kayitlari.md))
- Klasör bütünlük denetimi ([Dosya doğrulama ve betik güvenliği](dersler/2-guvenlik/16-dosya-dogrulama.md))
- Büyük dosya raporu ve geçici dosya temizliği ([Disk ve depolama](dersler/3-sistem/18-disk-depolama.md))
- Güncelleme denetimi ([Program kurma ve güncelleme](dersler/3-sistem/19-paket-yonetimi.md))
- Adım adım bağlantı teşhisi ([Ağ teşhisi](dersler/3-sistem/20-ag-teshisi.md))
- Doğrulamalı klasör yedeği ([Yedekleme ve geri yükleme](dersler/3-sistem/21-yedekleme.md))
- Görev kurma ve kaldırma yardımcısı ([Zamanlanmış görevler](dersler/3-sistem/22-zamanlanmis-gorev.md))
- SSH ayar denetimi ([SSH ile uzak yönetim](dersler/3-sistem/23-uzak-yonetim.md))
- Taşınabilir profil örnekleri ([Terminalini hızlandırma](dersler/4-gelistirici/26-terminal-ayarlari.md))
- Toplu yeniden adlandırma ([İleri metin işleme](dersler/4-gelistirici/27-metin-isleme.md))
- Servis durum denetimi ([JSON ve web servisleri](dersler/4-gelistirici/28-json-api.md))

## Proje

- [Manifesto](MANIFESTO.md)
- [Kurulum ve Obsidian](docs/installation.md)
- [Kullanım](docs/usage.md)
- [Güvenlik](docs/security.md)
- [Katkı](docs/katki.md)
- [Ders şablonu](templates/ders-sablonu.md) · [Betik şablonu](templates/script-template/README.md)
