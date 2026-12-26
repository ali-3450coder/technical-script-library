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
  <img src="./assets/terminal-dark.svg" alt="Root terminalinde 8080 portunu kullanan süreç bulunuyor, kapatma prova ediliyor ve JSON sistem özeti alınıyor" width="100%">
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

Beş seviye, 40 ders. Sıfırdan başlar, kendi profesyonel betiğini yayımladığın bitirme projesiyle biter. Aynı iş üç terminalde yan yana gösterilir. Nasıl çalışacağın ve seviye sınavları: [Öğrenme yolu](./docs/learning-path.md)

<details open>
<summary><b>1. Temel</b>: Terminali ilk kez açan biri kendi betiğini yazabilir hâle gelir.</summary>

1. [Terminal nedir, nasıl açılır?](./lessons/1-basics/01-terminal-nedir.md)
2. [Klasörlerde yön bulma](./lessons/1-basics/02-yon-bulma.md)
3. [Dosya oluşturma, kopyalama, silme](./lessons/1-basics/03-dosya-islemleri.md)
4. [Komut yapısı ve yardım alma](./lessons/1-basics/04-yardim-alma.md)
5. [Metin okuma ve arama](./lessons/1-basics/05-metin-okuma.md)
6. [Yönlendirme ve boru hattı](./lessons/1-basics/06-yonlendirme.md)
7. [Değişkenler ve ortam](./lessons/1-basics/07-degiskenler.md)
8. [İlk betiğin](./lessons/1-basics/08-ilk-betik.md)
9. [Koşullar ve döngüler](./lessons/1-basics/09-kosul-dongu.md)
10. [Fonksiyon, parametre ve hata yönetimi](./lessons/1-basics/10-fonksiyon-hata.md)

</details>

<details>
<summary><b>2. Güvenlik</b>: Bilgisayarında ne çalıştığını, kimin eriştiğini ve neyin açık olduğunu görürsün.</summary>

11. [Kullanıcılar ve izinler](./lessons/2-security/11-kullanici-izin.md)
12. [Süreçler ve servisler](./lessons/2-security/12-surec-servis.md)
13. [Açık portları bulma ve kapatma](./lessons/2-security/13-acik-portlar.md)
14. [Güvenlik duvarı](./lessons/2-security/14-guvenlik-duvari.md)
15. [Günlük kayıtlarını okuma](./lessons/2-security/15-gunluk-kayitlari.md)
16. [Dosya doğrulama ve betik güvenliği](./lessons/2-security/16-dosya-dogrulama.md)

</details>

<details>
<summary><b>3. Sistem yönetimi</b>: Bakım, yedek, ağ ve uzak makine işlerini terminalden yürütürsün.</summary>

17. [Sistem bilgisi ve sağlık](./lessons/3-sysadmin/17-sistem-sagligi.md)
18. [Disk ve depolama](./lessons/3-sysadmin/18-disk-depolama.md)
19. [Program kurma ve güncelleme](./lessons/3-sysadmin/19-paket-yonetimi.md)
20. [Ağ teşhisi](./lessons/3-sysadmin/20-ag-teshisi.md)
21. [Yedekleme ve geri yükleme](./lessons/3-sysadmin/21-yedekleme.md)
22. [Zamanlanmış görevler](./lessons/3-sysadmin/22-zamanlanmis-gorev.md)
23. [SSH ile uzak yönetim](./lessons/3-sysadmin/23-uzak-yonetim.md)

</details>

<details>
<summary><b>4. Geliştirici iş akışı</b>: Git, metin işleme ve otomasyonla günlük işleri hızlandırırsın.</summary>

24. [Git temelleri](./lessons/4-workflow/24-git-temelleri.md)
25. [GitHub ve pull request](./lessons/4-workflow/25-github-pr.md)
26. [Terminalini hızlandırma](./lessons/4-workflow/26-terminal-ayarlari.md)
27. [İleri metin işleme](./lessons/4-workflow/27-metin-isleme.md)
28. [JSON ve web servisleri](./lessons/4-workflow/28-json-api.md)
29. [WSL ile iki dünyayı birleştirme](./lessons/4-workflow/29-wsl.md)
30. [Betikleri test etme ve CI](./lessons/4-workflow/30-test-ci.md)

</details>

<details>
<summary><b>5. Üretici</b>: Başkasının güvenle çalıştıracağı profesyonel betikler yazıp yayımlarsın.</summary>

31. [Tırnak, kaçış ve genişletme](./lessons/5-production/31-tirnak-genisletme.md)
32. [Diziler ve karma tablolar](./lessons/5-production/32-veri-yapilari.md)
33. [Nesne ve metin akışıyla çalışma](./lessons/5-production/33-nesne-akis.md)
34. [Profesyonel komut arayüzü](./lessons/5-production/34-komut-arayuzu.md)
35. [Sağlam betik: temizlik, kilit, yeniden deneme](./lessons/5-production/35-saglam-betik.md)
36. [Hata ayıklama ve günlük tutma](./lessons/5-production/36-hata-ayiklama.md)
37. [Performans ve paralel çalışma](./lessons/5-production/37-paralel-performans.md)
38. [Güvenli betik yazma](./lessons/5-production/38-guvenli-betik.md)
39. [Modül ve ortak kütüphane](./lessons/5-production/39-modul-kutuphane.md)
40. [Bitirme projesi: betiğini yayımla](./lessons/5-production/40-bitirme-projesi.md)

</details>

Araç üreten dersler bir **betik göreviyle** biter: ne yazacağın, neyin çalışması gerektiği ve ipuçları hazırdır, betiği sen yazarsın.

## Hızlı rehber

Ne yapmak istediğini bul, üç terminaldeki karşılığını gör.

| Rehber | İçinde ne var? |
| :--- | :--- |
| [Dosya ve klasör](./reference/files.md) | Dosyaları bulma, karşılaştırma, taşıma ve arşivleme. |
| [Metin ve arama](./reference/text.md) | Dosya içinde arama, süzme, sayma ve değiştirme. |
| [Süreç ve servis](./reference/processes.md) | Çalışan programları, servisleri ve görevleri yönetme. |
| [Ağ ve port](./reference/network.md) | Bağlantı, DNS, port ve web isteği. |
| [Sistem bilgisi](./reference/system.md) | Makine, disk, kullanıcı, ortam ve yardım. |
| [Betik yazma](./reference/scripting.md) | Değişken, döngü, girdi, hata ve çıktı yazımı. |
| [Terimler sözlüğü](./reference/terms.md) | Teknik terimlerin Türkçesi, İngilizcesi ve anlamı. |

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

Yedekleme, ağ teşhisi, disk raporu ve güvenlik denetimi betikleri geliştirilme sürecinde, her birinin görevi ilgili dersin sonunda. Tam liste [Harita](./MAP.md#betikler) sayfasında.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-dark.svg" alt="" width="100%">
</picture>

## Güvenlik

- **Önce prova:** Sistemi değiştiren her betiğin prova modu vardır.
- **Onay:** Süreç kapatan betik önce sorar, kritik sistem süreçlerini reddeder.
- **Yetkili kullanım:** Güvenlik içeriği yalnızca kendi sistemin veya yetkili olduğun sistemler içindir.

Ayrıntılar: [Manifesto](./MANIFESTO.md#ilkeler)

## Klasör yapısı

```text
technical-script-library/
├── lessons/      sıfırdan ileriye dersler
├── reference/    hızlı komut rehberi
├── scripts/      hazır betikler, konuya göre
├── templates/    yeni ders ve betik şablonları
├── docs/         öğrenme yolu, kurulum ve katkı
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
