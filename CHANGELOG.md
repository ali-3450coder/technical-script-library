# Değişiklik Günlüğü (Changelog)

Bu proje [Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) biçimini ve [SemVer](https://semver.org/) sürümleme ilkelerini izler.

## [Unreleased]

## [1.1.0] - 2026-12-30

### Eklendi
- Hemen kullanılabilecek 11 yeni çift platformlu betik:
  - Dosya: `organize-files` (türüne göre klasörleme, geri alma), `duplicate-files` (kopya bulma), `bulk-rename` (toplu ad değiştirme).
  - Sistem: `temp-cleanup` (onaylı geçici dosya temizliği).
  - Ağ: `service-status` (site durumu ve yanıt süresi).
  - Güvenlik: `startup-report` (açılış programları), `firewall-report` (gelen izin kuralları), `failed-logons` (başarısız girişler).
  - Donanım: `disk-health` (disk sağlığı ve doluluk), `battery-report` (pil yıpranması), `device-problems` (sorunlu aygıtlar).
- README'ye "Hemen dene" bölümü.
- Bash betik şablonu: `templates/script.sh`.
- CI: Bash betikleri için ShellCheck adımı, yeni betikler için `tests/test_ready_scripts.py`.

## [1.0.1] - 2026-12-30

### Düzeltildi
- `folder-integrity.ps1` ve `ssh-audit.ps1`: Bulgular ekranda hiç görünmüyordu, çünkü PowerShell 5.1 `exit` komutunda bekleyen tabloyu atıyor. Artık liste biçiminde yazılıyor.
- `net-diagnose.sh`: IPv6 yolu olmayan makinede yanlış alarm vermiyor, adın bütün aday adreslerini deniyor. Geri döngü adresini yerel IP sanmıyor.
- `hardware-report.ps1`: Metin çıktısındaki `@{...}` ve `System.Object[]` yerine okunur satırlar yazıyor.
- `ssh-audit`: Okunamayan `Include` dosyasından sonra gelen ayarı "güvenli" saymıyor, `unchecked` yazıyor. Bash sürümü yinelenen ayarda sessizce durmuyor.
- `folder-integrity.sh`: Okunamayan alt klasörde eksik liste yazmak yerine kod 2 ile duruyor. `\` içeren ya da UTF-8 olmayan adları doğruluyor.
- `verified-backup`: Salt okunur klasör, dışarıyı gösteren sembolik bağ ve junction içeren kaynaklar yedekleniyor. Windows arşivleri Linux'ta klasör yapısıyla açılıyor.
- `hardware-report.sh`: Root ile sessizce durmuyor, NVIDIA hata iletisini ve NVMe diski ekran kartı sanmıyor.
- `net-diagnose.ps1`: Yönlendirmeyi izlemiyor, Bash sürümüyle aynı sonucu veriyor.
- `open-ports.ps1` ve `admin-report.ps1`: `-Json` Türkçe adları bozmuyor. `large-files.ps1` uzun yolu kesmiyor.
- Bağımsız denetim: 12, 25, 32, 33, 34, 38, 39, 40 ve 43. dersler ile `reference/needs.md` ve `reference/hardware.md` içinde 13 düzeltme.
- `tests/test_scripts.py`: Türkçe Windows'ta kod sayfası yüzünden çöken testler düzeltildi, yukarıdaki hatalara kalıcı test eklendi.

## [1.0.0] - 2026-12-26

### Eklendi
- Yeni çift-platformlu donanım betiği: `scripts/hardware/hardware-report.{ps1,sh,md}` (salt okunur, yönetici gerektirmeyen paylaşılabilir donanım envanteri: sanallaştırma, işlemci, bellek/yuva, disk, 4 GB üstü VRAM destekli ekran kartı, anakart ve UEFI; sıfır seri numarası/makine adı/kullanıcı adı güvencesi, kısıtlı alanlarda `unchecked`, JSON ve prova kipleri).
- Yeni çift-platformlu ağ/güvenlik betiği: `scripts/network/ssh-audit.{ps1,sh,md}` (salt okunur `sshd_config`/`sshd -T` denetimi, `Include`/`Match` uyumu, `.ssh` özel anahtar ACL/izin kontrolü, anahtar içeriği yazdırmama ve yetkisiz erişimde `unchecked` güvencesi, JSON ve prova kipleri).
- Yeni çift-platformlu sistem betiği: `scripts/system/verified-backup.{ps1,sh,md}` (tarihli `.zip`/`.tar.gz` klasör yedekleme, geçici açma + SHA-256 doğrulama, atomik taşıma, üstüne yazmama/eski yedeği silmeme güvencesi, `-VerifyOnly`/`--verify-only`, JSON ve prova kipleri).
- Yeni çift-platformlu ağ betiği: `scripts/network/net-diagnose.{ps1,sh,md}` (beş katmanlı salt okunur bağlantı teşhisi: arayüz, ağ geçidi, DNS, TCP, HTTP; milisaniye süre ölçümü, zaman sınırı, ağ geçidi `warn` devamı, JSON ve prova kipleri).
- Yeni çift-platformlu sistem betiği: `scripts/system/large-files.{ps1,sh,md}` (özyinelemeli büyük dosya raporu, `-Top`/`--top` sınırı, boşluk/Türkçe dosya adı desteği, JSON ve prova kipleri).
- Yeni çift-platformlu güvenlik betiği: `scripts/security/folder-integrity.{ps1,sh,md}` (çapraz uyumlu SHA-256 klasör özet listesi oluşturma ve doğrulama, boşluk/Türkçe karakter desteği, `0`/`1`/`2` çıkış kodları).
- Yeni çift-platformlu güvenlik betiği: `scripts/security/admin-report.{ps1,sh,md}` (SID tabanlı Windows yönetici grubu + Linux UID 0 / `sudo`/`wheel`/`admin` denetimi).
- Topluluk ve açık kaynak yönetim altyapısı: [SECURITY.md](SECURITY.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), [CHANGELOG.md](CHANGELOG.md), yapılandırılmış GitHub Issue formları ve PR şablonu.

## [0.9.0] - 2026-12-26

### Eklendi
- Sıfırdan üretici seviyesine 6 seviye, **55 derslik** uygulamalı CMD, PowerShell ve Bash müfredatı.
- 10 hızlı komut rehberi (`reference/`), belirti odaklı ihtiyaç kataloğu (`reference/needs.md`) ve kapsamlı terimler sözlüğü (`reference/terms.md`).
- Çapraz platform, sıfır dış bağımlılıklı otomatik test paketi (`tests/test_scripts.py`).
- GitHub Actions üzerinde çift işletim sistemli (`ubuntu-latest` + `windows-latest` PowerShell 5.1) sürekli doğrulama hattı (`.github/workflows/lint.yml`).
- `open-ports.ps1` için `-File` uyumlu `-Yes` anahtarı ve etkileşimsiz oturum koruması; `system-health.sh` için `-h`/`--help` desteği.

### Değiştirildi
- `open-ports.{ps1,sh}` ve `system-health.{ps1,sh}`: PowerShell nesne boru hattı uyumu (`Format-Table` kaldırıldı), saf Bash JSON kaçış fonksiyonu, LVM satır kırılmasına dayanıklı `LC_ALL=C df -P -h /`, `DriveInfo` ile WMI-bağımsız disk ölçümü (%37–52 daha hızlı PS çalışması).
- `.github/check_lessons.py`: Windows uyumlu `bash` keşfi, tek alt süreçte toplu doğrulama (~38× hızlanma: `40.1 sn → 1.04 sn`), durum makinesi kod bloğu ayrıştırıcısı, ders dışı 19 belge kapsaması.
- `.github/check_links.py`: Harf-duyarlı yol doğrulaması, kod bloğu soyulmuş `anchors()`, başlık/referans/`srcset` desteği ve `scripts/` zorunlu üstbilgi denetimi.
- Bilgi grafiği: 55/55 ders ve 10/10 rehber arasında %100 çift yönlü bağlantı, `0` yetim sayfa.
- Görsel varlıklar (`assets/*.svg`): 12/12 SVG'de `@media (prefers-reduced-motion: reduce)`, WCAG 2.1 AA kontrast düzeltmeleri, `README*.md` çift `<source>` açık tema fallback ve kayıpsız hero keyframe tekilleştirme (−153.7 KB / −%38.1).

### Düzeltildi
- 47 derste teknik, güvenlik, Türkçe yerel ayar (`findstr /i`, `gpg`, `driverquery`) ve şablon uyumu düzeltmeleri.
- `lessons/6-production/52-guvenli-betik.md` içinde Bash yol sınırı fonksiyonunun mutlak yolları reddetmesi.
- `open-ports.ps1` non-TTY `-Close` çökmesi ve reddetme iletilerinin stderr'e yönlendirilmesi.

---

[Harita](MAP.md) · [README](README.md) · [Katkı](docs/contributing.md)
