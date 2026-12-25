<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.svg">
  <img src="./assets/hero-dark.svg" alt="Technical Script Library: Terminali sıfırdan öğren, her gün kullan" width="100%">
</picture>

<p align="center">
  <a href="#nereden-başlamalı">Başla</a> &nbsp;&nbsp;&nbsp;
  <a href="#eğitim-yolu">Eğitim yolu</a> &nbsp;&nbsp;&nbsp;
  <a href="#hızlı-rehber">Hızlı rehber</a> &nbsp;&nbsp;&nbsp;
  <a href="#betikler">Betikler</a> &nbsp;&nbsp;&nbsp;
  <a href="./MAP.md">Harita</a> &nbsp;&nbsp;&nbsp;
  <a href="./README.en.md">English</a>
</p>

**Terminal ile neler yapılabilir?** Bu kütüphane soruyu hem öğretir hem cevaplar. CMD, PowerShell ve Bash'i sıfırdan uygulamalı anlatır, aradığın komutu saniyeler içinde bulduran bir başucu rehberi sunar ve günlük işler için hazır betikler içerir.

## Nereden başlamalı?

| Durumun | Git |
| :--- | :--- |
| Terminali ilk kez açıyorum | [İlk ders: Terminal nedir?](./lessons/1-basics/01-terminal-nedir.md) |
| Komutu biliyordum, unuttum | [Hızlı rehber](#hızlı-rehber) |
| Bir işi hemen yapmam gerek | [Hazır betikler](#betikler) |
| Projenin neyi savunduğunu merak ediyorum | [Manifesto](./MANIFESTO.md) |

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/terminal-light.svg">
  <img src="./assets/terminal-dark.svg" alt="Linux sağlık betiği önce prova modunda, sonra JSON çıktısıyla çalışıyor" width="100%">
</picture>

```bash
git clone https://github.com/ali-3450coder/technical-script-library.git
cd technical-script-library
```

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-dark.svg" alt="" width="100%">
</picture>

## Eğitim yolu

Dört seviye, 30 konu. Her derste aynı iş üç terminalde yan yana gösterilir ve ders bir uygulamayla biter.

<details open>
<summary><b>1. Temel</b>: Terminali ilk kez açan biri kendi betiğini yazabilir hâle gelir.</summary>

| Ders | Durum |
| :--- | :--- |
| [01. Terminal nedir, nasıl açılır?](./lessons/1-basics/01-terminal-nedir.md) | Hazır |
| [02. Klasörlerde yön bulma](./lessons/1-basics/02-yon-bulma.md) | Hazır |
| [03. Dosya oluşturma, kopyalama, silme](./lessons/1-basics/03-dosya-islemleri.md) | Hazır |
| [04. Komut yapısı ve yardım alma](./lessons/1-basics/04-yardim-alma.md) | Geliştirilme sürecinde |
| [05. Metin okuma ve arama](./lessons/1-basics/05-metin-okuma.md) | Geliştirilme sürecinde |
| [06. Yönlendirme ve boru hattı](./lessons/1-basics/06-yonlendirme.md) | Geliştirilme sürecinde |
| [07. Değişkenler ve ortam](./lessons/1-basics/07-degiskenler.md) | Geliştirilme sürecinde |
| [08. İlk betiğin](./lessons/1-basics/08-ilk-betik.md) | Geliştirilme sürecinde |
| [09. Koşullar ve döngüler](./lessons/1-basics/09-kosul-dongu.md) | Geliştirilme sürecinde |
| [10. Fonksiyon, parametre ve hata yönetimi](./lessons/1-basics/10-fonksiyon-hata.md) | Geliştirilme sürecinde |

</details>

<details>
<summary><b>2. Güvenlik</b>: Bilgisayarında ne çalıştığını, kimin eriştiğini ve neyin açık olduğunu görürsün.</summary>

| Ders | Durum |
| :--- | :--- |
| [11. Kullanıcılar ve izinler](./lessons/2-security/11-kullanici-izin.md) | Geliştirilme sürecinde |
| [12. Süreçler ve servisler](./lessons/2-security/12-surec-servis.md) | Geliştirilme sürecinde |
| [13. Açık portları bulma ve kapatma](./lessons/2-security/13-acik-portlar.md) | Hazır |
| [14. Güvenlik duvarı](./lessons/2-security/14-guvenlik-duvari.md) | Geliştirilme sürecinde |
| [15. Günlük kayıtlarını okuma](./lessons/2-security/15-gunluk-kayitlari.md) | Geliştirilme sürecinde |
| [16. Dosya doğrulama ve betik güvenliği](./lessons/2-security/16-dosya-dogrulama.md) | Geliştirilme sürecinde |

</details>

<details>
<summary><b>3. Sistem yönetimi</b>: Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün.</summary>

| Ders | Durum |
| :--- | :--- |
| [17. Sistem bilgisi ve sağlık](./lessons/3-sysadmin/17-sistem-sagligi.md) | Geliştirilme sürecinde |
| [18. Disk ve depolama](./lessons/3-sysadmin/18-disk-depolama.md) | Geliştirilme sürecinde |
| [19. Program kurma ve güncelleme](./lessons/3-sysadmin/19-paket-yonetimi.md) | Geliştirilme sürecinde |
| [20. Ağ teşhisi](./lessons/3-sysadmin/20-ag-teshisi.md) | Geliştirilme sürecinde |
| [21. Yedekleme ve geri yükleme](./lessons/3-sysadmin/21-yedekleme.md) | Geliştirilme sürecinde |
| [22. Zamanlanmış görevler](./lessons/3-sysadmin/22-zamanlanmis-gorev.md) | Geliştirilme sürecinde |
| [23. SSH ile uzak yönetim](./lessons/3-sysadmin/23-uzak-yonetim.md) | Geliştirilme sürecinde |

</details>

<details>
<summary><b>4. Geliştirici iş akışı</b>: Git, metin işleme ve otomasyonla günlük işleri hızlandırırsın.</summary>

| Ders | Durum |
| :--- | :--- |
| [24. Git temelleri](./lessons/4-workflow/24-git-temelleri.md) | Geliştirilme sürecinde |
| [25. GitHub ve pull request](./lessons/4-workflow/25-github-pr.md) | Geliştirilme sürecinde |
| [26. Terminalini hızlandırma](./lessons/4-workflow/26-terminal-ayarlari.md) | Geliştirilme sürecinde |
| [27. İleri metin işleme](./lessons/4-workflow/27-metin-isleme.md) | Geliştirilme sürecinde |
| [28. JSON ve web servisleri](./lessons/4-workflow/28-json-api.md) | Geliştirilme sürecinde |
| [29. WSL ile iki dünyayı birleştirme](./lessons/4-workflow/29-wsl.md) | Geliştirilme sürecinde |
| [30. Betikleri test etme ve CI](./lessons/4-workflow/30-test-ci.md) | Geliştirilme sürecinde |

</details>

Geliştirilme sürecindeki her sayfada dersin hedefi, konuları ve uygulaması şimdiden yazılıdır.

## Hızlı rehber

Ne yapmak istediğini bul, üç terminaldeki karşılığını gör.

| Rehber | İçinde ne var? |
| :--- | :--- |
| [Dosya ve klasör](./reference/files.md) | Dosyaları bulma, karşılaştırma, taşıma ve arşivleme. |
| [Metin ve arama](./reference/text.md) | Dosya içinde arama, süzme, sayma ve değiştirme. |
| [Süreç ve servis](./reference/processes.md) | Çalışan programları, servisleri ve görevleri yönetme. |
| [Ağ ve port](./reference/network.md) | Bağlantı, DNS, port ve web isteği. |
| [Sistem bilgisi](./reference/system.md) | Makine, disk, kullanıcı, ortam ve yardım. |

## Betikler

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/code-strip-light.svg">
  <img src="./assets/code-strip-dark.svg" alt="Depodaki Bash ve PowerShell betiklerinden akan kaynak satırları" width="100%">
</picture>

| Betik | Görev | Platform |
| :--- | :--- | :--- |
| [open-ports](./scripts/network/open-ports.md) | Açık portları bulur, onayla kapatır | Windows, Linux |
| [system-health](./scripts/system/system-health.md) | Sistem ve boş disk alanını raporlar | Windows, Linux |

**Windows:** 8080 portunu kimin açtığını bul, kapatmayı önce prova et.

```powershell
powershell -ep Bypass -File .\scripts\network\open-ports.ps1 -Port 8080
powershell -ep Bypass -File .\scripts\network\open-ports.ps1 -Port 8080 -Close -DryRun
```

**Linux:** Aynı iş.

```bash
./scripts/network/open-ports.sh --port 8080
./scripts/network/open-ports.sh --port 8080 --close --dry-run
```

`Bypass` yalnızca o komut için geçerlidir, sistem ayarını değiştirmez.

Yedekleme, ağ teşhisi, disk raporu ve güvenlik denetimi betikleri geliştirilme sürecinde. Tam liste [Harita](./MAP.md#betikler) sayfasında.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-dark.svg" alt="" width="100%">
</picture>

## Güvenlik

- **Önce prova:** Sistemi değiştiren her betiğin prova modu vardır.
- **Onay:** Süreç kapatan betik önce sorar, kritik sistem süreçlerini reddeder.
- **Yetkili kullanım:** Güvenlik içeriği yalnızca kendi sistemin veya yetkili olduğun sistemler içindir.

Ayrıntılar: [Güvenlik](./docs/security.md)

## Klasör yapısı

```text
technical-script-library/
├── lessons/      sıfırdan ileriye dersler
├── reference/    hızlı komut rehberi
├── scripts/      hazır betikler, konuya göre
├── templates/    yeni ders ve betik şablonları
├── docs/         kurulum, kullanım, katkı
├── assets/       README görselleri
├── MAP.md        tüm sayfaların haritası
└── MANIFESTO.md  projenin amacı ve ilkeleri
```

## Obsidian ile kullan

Depo klasörünü Obsidian'da kasa olarak aç ve [Harita](./MAP.md) sayfasından başla. Dersler, rehberler ve betik kartları birbirine bağlıdır, grafik görünümünde bilgi ağacı olarak görünür. Adımlar: [Kurulum](./docs/installation.md#obsidian)

## Katkı

Proje açık ve sürekli gelişiyor. Yeni ders, betik veya düzeltme için [katkı rehberine](./docs/contributing.md) bak.

## Lisans

[MIT](./LICENSE)

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/footer-light.svg">
  <img src="./assets/footer-dark.svg" alt="Technical Script Library: Önce dene, incele, sonra çalıştır." width="100%">
</picture>
