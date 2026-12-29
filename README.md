<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.svg">
  <img src="./assets/hero-light.svg" alt="Technical Script Library: Terminali sıfırdan öğren, her gün kullan" width="100%">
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
| Bir işi hemen yapmam gerek | [Hemen dene](#hemen-dene) |
| Projenin neyi savunduğunu merak ediyorum | [Manifesto](./MANIFESTO.md) |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/terminal-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/terminal-light.svg">
  <img src="./assets/terminal-light.svg" alt="Root terminalinde 8080 portunu kullanan süreç bulunuyor, kapatma prova ediliyor ve JSON sistem özeti alınıyor" width="100%">
</picture>

```bash
git clone https://github.com/ali-3450coder/technical-script-library.git
cd technical-script-library
```

## Hemen dene

Ders okumadan, program kurmadan işine yarayacak altı betik. Önce betiklere izin ver, bu ayar yalnız açık pencerede geçerlidir:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
```

| Derdin | Windows | Linux |
| :--- | :--- | :--- |
| İndirilenler klasörü karman çorman | `.\scripts\files\organize-files.ps1` | `./scripts/files/organize-files.sh` |
| Disk doldu, kopya dosyalar nerede? | `.\scripts\files\duplicate-files.ps1 -Path $HOME` | `./scripts/files/duplicate-files.sh --path ~` |
| Geçici dosyalar ne kadar yer tutuyor? | `.\scripts\system\temp-cleanup.ps1 -DryRun` | `./scripts/system/temp-cleanup.sh --dry-run` |
| Pilim ne kadar yıprandı? | `.\scripts\hardware\battery-report.ps1` | `./scripts/hardware/battery-report.sh` |
| Açılışta neler başlıyor? | `.\scripts\security\startup-report.ps1 -Source session` | `./scripts/security/startup-report.sh --source session` |
| Sitem ayakta mı? | `.\scripts\network\service-status.ps1 example.com` | `./scripts/network/service-status.sh example.com` |

```text
Battery 1: wear 17%, full 69985 / design 84292 mWh, cycles 141, status ok
```

Tablodaki komutların hiçbiri dosyana dokunmaz: ilki önizleme, üçüncüsü prova yapar, kalanı yalnız okur. Gerçekten uygulamak için ne yazacağın her betiğin kartında anlatılır. Hepsi: [Betikler](#betikler)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-light.svg" alt="" width="100%">
</picture>

## Eğitim yolu

Altı seviye, 55 ders. Sıfırdan başlar, kendi profesyonel betiğini yayımladığın bitirme projesiyle biter. Aynı iş üç terminalde yan yana gösterilir. Nasıl çalışacağın ve seviye sınavları: [Öğrenme yolu](./docs/learning-path.md)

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
31. [Dallar, çakışma ve geçmişi düzenleme](./lessons/4-workflow/31-git-dal-cakisma.md)
32. [Git'te kaybolanı geri getirme](./lessons/4-workflow/32-git-kurtarma.md)
33. [PowerShell 7 ile 5.1 yan yana](./lessons/4-workflow/33-powershell-7.md)
34. [Zsh ile hızlı terminal](./lessons/4-workflow/34-zsh.md)
35. [Her yerde çalışan sh betiği](./lessons/4-workflow/35-tasinabilir-sh.md)

</details>

<details>
<summary><b>5. Donanım</b>: Bilgisayarının parçalarını tanır, ölçer, onarır ve gücünü işe koşarsın.</summary>

36. [Donanım envanteri](./lessons/5-hardware/36-donanim-envanteri.md)
37. [Yavaşlığın nedenini bulma](./lessons/5-hardware/37-performans-darbogaz.md)
38. [Disk sağlığı, bölüm ve bağlama](./lessons/5-hardware/38-disk-sagligi-bolum.md)
39. [Güç, pil ve sıcaklık](./lessons/5-hardware/39-guc-pil-sicaklik.md)
40. [Aygıtlar ve sürücüler](./lessons/5-hardware/40-aygit-surucu.md)
41. [Sistem onarımı](./lessons/5-hardware/41-sistem-onarimi.md)
42. [Ekran kartını çalıştırma](./lessons/5-hardware/42-gpu-medya.md)
43. [Yerel yapay zekâ](./lessons/5-hardware/43-yerel-yapay-zeka.md)
44. [Kapsayıcılar ve kaynak sınırı](./lessons/5-hardware/44-kapsayici-kaynak.md)

</details>

<details>
<summary><b>6. Üretici</b>: Başkasının güvenle çalıştıracağı profesyonel betikler yazıp yayımlarsın.</summary>

45. [Tırnak, kaçış ve genişletme](./lessons/6-production/45-tirnak-genisletme.md)
46. [Diziler ve karma tablolar](./lessons/6-production/46-veri-yapilari.md)
47. [Nesne ve metin akışıyla çalışma](./lessons/6-production/47-nesne-akis.md)
48. [Profesyonel komut arayüzü](./lessons/6-production/48-komut-arayuzu.md)
49. [Sağlam betik: temizlik, kilit, yeniden deneme](./lessons/6-production/49-saglam-betik.md)
50. [Hata ayıklama ve günlük tutma](./lessons/6-production/50-hata-ayiklama.md)
51. [Performans ve paralel çalışma](./lessons/6-production/51-paralel-performans.md)
52. [Güvenli betik yazma](./lessons/6-production/52-guvenli-betik.md)
53. [Modül ve ortak kütüphane](./lessons/6-production/53-modul-kutuphane.md)
54. [Depo yönetimi ve güvenli CI](./lessons/6-production/54-depo-yonetimi.md)
55. [Bitirme projesi: betiğini yayımla](./lessons/6-production/55-bitirme-projesi.md)

</details>

Araç üreten dersler bir **betik göreviyle** biter: ne yazacağın, neyin çalışması gerektiği ve ipuçları hazırdır, betiği sen yazarsın.

## Hızlı rehber

Ne yapmak istediğini bul, üç terminaldeki karşılığını gör. Bir sorunun varsa **[ihtiyacını seç, çözümünü bul](./reference/needs.md)** sayfasından başla.

| Rehber | İçinde ne var? |
| :--- | :--- |
| [Dosya ve klasör](./reference/files.md) | Dosyaları bulma, karşılaştırma, taşıma ve arşivleme. |
| [Metin ve arama](./reference/text.md) | Dosya içinde arama, süzme, sayma ve değiştirme. |
| [Süreç ve servis](./reference/processes.md) | Çalışan programları, servisleri ve görevleri yönetme. |
| [Ağ ve port](./reference/network.md) | Bağlantı, DNS, port ve web isteği. |
| [Sistem bilgisi](./reference/system.md) | Makine, disk, kullanıcı, ortam ve yardım. |
| [Donanım](./reference/hardware.md) | Parça bilgisi, yük, disk sağlığı, pil, aygıt ve onarım. |
| [Git ve GitHub](./reference/git.md) | Kaydetme, dal, uzak depo, kurtarma ve sürüm. |
| [Betik yazma](./reference/scripting.md) | Değişken, döngü, girdi, hata ve çıktı yazımı. |
| [Terimler sözlüğü](./reference/terms.md) | Teknik terimlerin Türkçesi, İngilizcesi ve anlamı. |

## Betikler

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/code-strip-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/code-strip-light.svg">
  <img src="./assets/code-strip-light.svg" alt="" width="100%">
</picture>

| Betik | Görev | Platform |
| :--- | :--- | :--- |
| [admin-report](./scripts/security/admin-report.md) | Yönetici yetkili hesapları listeler | Windows, Linux |
| [battery-report](./scripts/hardware/battery-report.md) | Pilin ne kadar yıprandığını tek satırda söyler | Windows, Linux |
| [bulk-rename](./scripts/files/bulk-rename.md) | Klasördeki dosyaları önizleyerek topluca yeniden adlandırır | Windows, Linux |
| [device-problems](./scripts/hardware/device-problems.md) | Sürücüsü eksik ya da sorunlu aygıtları ilk adım önerisiyle listeler | Windows, Linux |
| [disk-health](./scripts/hardware/disk-health.md) | Disk sağlığını, aşınmayı ve doluluğu özetler | Windows, Linux |
| [duplicate-files](./scripts/files/duplicate-files.md) | Aynı içerikli dosyaları ve boşa giden yeri bulur | Windows, Linux |
| [failed-logons](./scripts/security/failed-logons.md) | Başarısız oturum açma denemelerini hesaba göre toplar | Windows, Linux |
| [firewall-report](./scripts/security/firewall-report.md) | Gelen bağlantıya izin veren güvenlik duvarı kurallarını raporlar | Windows, Linux |
| [folder-integrity](./scripts/security/folder-integrity.md) | Klasör için SHA-256 özet listesi çıkarır ve doğrular | Windows, Linux |
| [hardware-report](./scripts/hardware/hardware-report.md) | Paylaşılabilir, kimlik bilgisiz donanım envanteri raporu çıkarır | Windows, Linux |
| [large-files](./scripts/system/large-files.md) | Verilen klasördeki en büyük dosyaları raporlar | Windows, Linux |
| [net-diagnose](./scripts/network/net-diagnose.md) | Ağ bağlantısını beş katmanda sırayla sınar, ilk bozulan katmanı bildirir | Windows, Linux |
| [open-ports](./scripts/network/open-ports.md) | Açık portları bulur, onayla kapatır | Windows, Linux |
| [organize-files](./scripts/files/organize-files.md) | Dağınık İndirilenler klasörünü türlerine göre toplar, geri alabilir | Windows, Linux |
| [service-status](./scripts/network/service-status.md) | Sitelerin ayakta olup olmadığını ve yanıt süresini raporlar | Windows, Linux |
| [ssh-audit](./scripts/network/ssh-audit.md) | SSH sunucu ayarlarını ve özel anahtar izinlerini salt okunur denetler | Windows, Linux |
| [startup-report](./scripts/security/startup-report.md) | Bilgisayar açılınca kendiliğinden başlayan programları listeler | Windows, Linux |
| [system-health](./scripts/system/system-health.md) | Sistem ve boş disk alanını raporlar | Windows, Linux |
| [temp-cleanup](./scripts/system/temp-cleanup.md) | Eski geçici dosyaları önce gösterir, onayla siler | Windows, Linux |
| [verified-backup](./scripts/system/verified-backup.md) | Klasörü tarihli arşive alır, açıp SHA-256 ile doğrular | Windows, Linux |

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

Yazılmayı bekleyen betiklerin görevi ilgili dersin sonunda durur. Hazır betiğe bakmadan önce kendin yaz, sonra karşılaştır. Tam liste [Harita](./MAP.md#betikler) sayfasında.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-light.svg" alt="" width="100%">
</picture>

## Güvenlik

- **Önce prova:** Sistemi değiştiren her betiğin prova modu vardır.
- **Onay:** Süreç kapatan betik önce sorar, kritik sistem süreçlerini reddeder.
- **Yetkili kullanım:** Güvenlik içeriği yalnızca kendi sistemin veya yetkili olduğun sistemler içindir.

Ayrıntılar: [Manifesto](./MANIFESTO.md#ilkeler) · [Güvenlik politikası](./SECURITY.md)

## Klasör yapısı

```text
technical-script-library/
├── lessons/      sıfırdan ileriye dersler
├── reference/    hızlı komut rehberi
├── scripts/      hazır betikler, konuya göre
├── tests/        çapraz platform otomatik testler
├── templates/    yeni ders ve betik şablonları (PowerShell, Bash)
├── docs/         öğrenme yolu, kurulum ve katkı
├── assets/       README görselleri
├── MAP.md        tüm sayfaların haritası
└── MANIFESTO.md  projenin amacı ve ilkeleri
```

## Obsidian ile kullan

Depo klasörünü Obsidian'da kasa olarak aç ve [Harita](./MAP.md) sayfasından başla. Dersler, rehberler ve betik kartları birbirine bağlıdır, grafik görünümünde bilgi ağacı olarak görünür. Adımlar: [Kurulum](./docs/installation.md#obsidian)

## Katkı ve topluluk

Proje açık ve sürekli gelişiyor. Yeni ders, betik veya düzeltme için [katkı rehberine](./docs/contributing.md) ve [davranış kurallarına](./CODE_OF_CONDUCT.md) bakınız; derslerde takıldığın soruları [GitHub Discussions](https://github.com/ali-3450coder/technical-script-library/discussions) bölümünde sorabilirsin. Sürüm geçmişi: [CHANGELOG](./CHANGELOG.md).

## Lisans

[MIT](./LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/footer-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/footer-light.svg">
  <img src="./assets/footer-light.svg" alt="Technical Script Library: Önce dene, incele, sonra çalıştır." width="100%">
</picture>
