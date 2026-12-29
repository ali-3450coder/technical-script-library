---
tags: [rehber]
---

# İhtiyacını seç, çözümünü bul

Sorununu bul, ilk komutu çalıştır, sonuca göre derse geç. Buradaki komutlar **yalnız bilgi verir**, ayar değiştirmez. `(yönetici)` yazan satırlar ve `sudo` ile başlayanlar yetki ister.

> [!TIP]
> Komutu çalıştırmadan önce çıktıda ne göreceğini tahmin et. Yanıldığın yer, öğreneceğin yerdir.

## Bilgisayar yavaş ya da ısınıyor

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| Her şey ağırlaştı | `Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"` | `vmstat 1 5` | İşlemci yükü sürekli 90 üstündeyse suçlu süreci ara. Düşükse belleğe ve diske bak. | [37](../lessons/5-hardware/37-performans-darbogaz.md) |
| Fan susmuyor | `Get-Process \| Sort-Object CPU -Descending \| Select-Object -First 5` | `ps aux --sort=-%cpu \| head` | En çok işlemci süresi harcayan süreç. Anlık yük için derse bak. | [37](../lessons/5-hardware/37-performans-darbogaz.md), [39](../lessons/5-hardware/39-guc-pil-sicaklik.md) |
| Bellek doluyor | `Get-Process \| Sort-Object WS -Descending \| Select-Object -First 5` | `free -h` | Linux'ta `available` sütunu önemlidir, `free` değil. | [17](../lessons/3-sysadmin/17-sistem-sagligi.md) |
| Program yanıt vermiyor | `Get-Process \| Where-Object { -not $_.Responding }` | `ps aux` | Süreç kimliğini not et, önce normal kapatmayı dene. Windows listesinde uyutulmuş uygulamalar da (örneğin `SystemSettings`) çıkar, bu arıza değildir. Linux'ta `STAT` sütununda uzun süre `D` kalan süreç disk ya da aygıt bekliyordur. | [12](../lessons/2-security/12-surec-servis.md) |
| Açılış uzun sürüyor | `Get-CimInstance Win32_StartupCommand` | `systemd-analyze blame` | Tanımadığın ya da gerekmeyen başlangıç programı. | [12](../lessons/2-security/12-surec-servis.md), [41](../lessons/5-hardware/41-sistem-onarimi.md) |

## Disk ve dosya

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| Disk doldu | `Get-Volume` | `df -h` | Boş alanı yüzde 10'un altına inen birim. | [18](../lessons/3-sysadmin/18-disk-depolama.md) |
| Hangi klasör şişti? | `Get-ChildItem -File -Recurse -ErrorAction SilentlyContinue \| Sort-Object Length -Descending \| Select-Object -First 10` | `du -xh --max-depth=1 . \| sort -rh \| head` | Windows en büyük 10 dosyayı, Linux ise alt klasör toplamlarını listeler. Silmeden önce ne olduğunu öğren. | [18](../lessons/3-sysadmin/18-disk-depolama.md) |
| Disk bozuluyor mu? | `Get-PhysicalDisk` | `sudo smartctl -H /dev/sda` | `HealthStatus` iyi görünse de yedeğini al. Linux komutu yönetici yetkisi ve `smartmontools` ister; NVMe diskte `/dev/nvme0` yaz (önce `sudo smartctl --scan`). | [38](../lessons/5-hardware/38-disk-sagligi-bolum.md), [21](../lessons/3-sysadmin/21-yedekleme.md) |
| Taktığım disk görünmüyor | `Get-Disk` | `lsblk -f` | Disk listede var ama harf ya da bağlama noktası yoksa sorun donanımda değildir. | [38](../lessons/5-hardware/38-disk-sagligi-bolum.md) |
| Dosyamı bulamıyorum | `Get-ChildItem -Recurse -Filter *rapor* -ErrorAction SilentlyContinue` | `find . -iname '*rapor*'` | Aramaya en dar klasörden başla. | [5](../lessons/1-basics/05-metin-okuma.md), [Dosya ve klasör](files.md) |

## Ağ

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| İnternet yok | `Get-NetIPConfiguration` | `ip -br addr` | IP adresi yoksa ağ bağlantısına bak; adres varsa 20. dersteki sırayla dış IP ve DNS'i sına. | [20](../lessons/3-sysadmin/20-ag-teshisi.md) |
| Bir site açılmıyor | `Resolve-DnsName example.com` | `getent hosts example.com` | Ad çözülüyorsa sorun DNS'te değildir. | [20](../lessons/3-sysadmin/20-ag-teshisi.md) |
| İnternet yavaş | `ping -n 20 1.1.1.1` | `ping -c 20 1.1.1.1` | Kayıp oranı ve sürelerin dalgalanması. | [20](../lessons/3-sysadmin/20-ag-teshisi.md) |
| Port kullanımda | `Get-NetTCPConnection -State Listen -LocalPort 8080` | `ss -tlnp` | `OwningProcess` süreç kimliğidir. Sonuç yoksa port boştur, PowerShell bunu hata olarak yazar. | [13](../lessons/2-security/13-acik-portlar.md) |
| Uzak bağlantı kopunca iş ölüyor | - | `tmux ls` | Açık oturumlar. Uzun işi baştan `tmux` içinde başlat. | [23](../lessons/3-sysadmin/23-uzak-yonetim.md) |

## Güvenlik

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| Biri girmeye mi çalıştı? (yönetici) | `Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} -MaxEvents 10` | `sudo journalctl -u ssh -g 'Failed password'` | Aynı hesaba art arda deneme. Yetkisiz oturumda kayıt bulunamadı diyebilir, bu temiz demek değildir. | [15](../lessons/2-security/15-gunluk-kayitlari.md) |
| Bilmediğim bağlantı var mı? | `Get-NetTCPConnection -State Established` | `ss -tnp` | Önce sürecin adını ve dosya yolunu bul, hemen kapatma. | [13](../lessons/2-security/13-acik-portlar.md) |
| İndirdiğim dosya güvenli mi? | `Get-FileHash .\dosya.zip` | `sha256sum dosya.zip` | Özet, yayıncının sitesindekiyle aynı olmalı. | [16](../lessons/2-security/16-dosya-dogrulama.md) |
| Virüs koruması açık mı? | `Get-MpComputerStatus` | - | `RealTimeProtectionEnabled` değeri `True` olmalı. | [16](../lessons/2-security/16-dosya-dogrulama.md) |
| Erişim reddedildi | `icacls .\dosya.txt` | `ls -l dosya.txt` | Dosyanın sahibi ve senin izin satırın. | [11](../lessons/2-security/11-kullanici-izin.md) |

## Donanım ve onarım

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| Hangi parçalar var? | `Get-CimInstance Win32_Processor` | `lscpu` | WSL içinde gördüğün donanım sanaldır. | [36](../lessons/5-hardware/36-donanim-envanteri.md) |
| Pil çabuk bitiyor | `powercfg /batteryreport /output "$env:TEMP\pil.html"` | `upower -d` | Tam şarj kapasitesinin tasarım kapasitesine oranı. Windows komutu geçici klasöre HTML raporu yazar, işin bitince sil. | [39](../lessons/5-hardware/39-guc-pil-sicaklik.md) |
| Bilgisayar kendi kendine uyanıyor | `powercfg /lastwake` | `journalctl -k -b -g 'PM: \|wakeup'` | Uyandıran aygıt ya da zamanlayıcı. | [39](../lessons/5-hardware/39-guc-pil-sicaklik.md) |
| Aygıt çalışmıyor | `pnputil /enum-devices /problem` | `lsusb` | Sorun kodu. Liste boşsa kabloyu ve bağlantıyı denetle. | [40](../lessons/5-hardware/40-aygit-surucu.md) |
| Ekran kartı çalışıyor mu? | `nvidia-smi` | `nvidia-smi` | Yalnız NVIDIA kartlarda vardır. Kullanım, bellek ve sıcaklık sütunları. | [42](../lessons/5-hardware/42-gpu-medya.md) |
| Video çevirmek uzun sürüyor | `ffmpeg -hide_banner -encoders` | `ffmpeg -hide_banner -encoders` | Listede `nvenc`, `qsv` ya da `amf` varsa kartın yardım edebilir. | [42](../lessons/5-hardware/42-gpu-medya.md) |
| Aniden kapandı | `Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} -MaxEvents 5` | `journalctl -b -1 -p err` | Kapanma saati ve hemen öncesindeki kayıtlar. Kayıt yoksa PowerShell bunu hata olarak yazar. | [15](../lessons/2-security/15-gunluk-kayitlari.md), [41](../lessons/5-hardware/41-sistem-onarimi.md) |
| Sistem dosyaları ya da paketler bozuk olabilir | `sfc /verifyonly` (yönetici) | `dpkg --audit` | Windows komutu yönetici ister; Linux komutu Debian/Ubuntu içindir. Bu adım yalnız denetler, onarmaz. | [41](../lessons/5-hardware/41-sistem-onarimi.md) |
| Güncellemeden sonra bozuldu | `Get-HotFix \| Where-Object InstalledOn \| Sort-Object InstalledOn -Descending` | `journalctl -p err -b` | Sorunun başladığı günkü güncelleme ya da mevcut açılış hataları; Debian/Ubuntu güncelleme geçmişi `/var/log/apt/history.log` dosyasındadır. | [19](../lessons/3-sysadmin/19-paket-yonetimi.md), [41](../lessons/5-hardware/41-sistem-onarimi.md) |

## Komut, betik ve Git

| Belirti | Windows (PowerShell) | Linux (Bash) | Neye bakacaksın? | Ders |
| :--- | :--- | :--- | :--- | :--- |
| Komut bulunamadı | `Get-Command git` | `type -a git` | Kurulu mu, PATH'te mi, hangi kopya çalışıyor? | [4](../lessons/1-basics/04-yardim-alma.md), [7](../lessons/1-basics/07-degiskenler.md), [19](../lessons/3-sysadmin/19-paket-yonetimi.md) |
| Betik `\r` hatası veriyor | - | `cat -A betik.sh` | Satır sonunda `^M` varsa dosya Windows biçimindedir. | [29](../lessons/4-workflow/29-wsl.md) |
| Zamanlanmış görev çalışmadı | `Get-ScheduledTaskInfo -TaskName 'Gorevim'` | `systemctl list-timers` | Son çalışma zamanı ve sonuç kodu. | [22](../lessons/3-sysadmin/22-zamanlanmis-gorev.md) |
| Commit'im kayboldu | `git reflog` | `git reflog` | Kaybolan işin kısa kimliği. | [32](../lessons/4-workflow/32-git-kurtarma.md) |
| `git push` reddedildi | `git status -sb` | `git status -sb` | Önce `git fetch` ile uzaktaki yenilikleri al, sonra karşılaştır. | [25](../lessons/4-workflow/25-github-pr.md), [31](../lessons/4-workflow/31-git-dal-cakisma.md) |
| Aynı işi her gün yapıyorum | `Get-History` | `history` | En çok yinelenen komut ilk betiğin adayıdır. | [4](../lessons/1-basics/04-yardim-alma.md), [8](../lessons/1-basics/08-ilk-betik.md), [26](../lessons/4-workflow/26-terminal-ayarlari.md) |

## Hazır betikler

- [Yönetici hesapları](../scripts/security/admin-report.md): Yönetici yetkisine sahip hesapları ve etkin durumlarını listeler.
- [Klasör bütünlüğü](../scripts/security/folder-integrity.md): Bir klasörün SHA-256 özet listesini çıkarır; değişen, eklenen ve silinen dosyaları yakalar.
- [Donanım envanteri](../scripts/hardware/hardware-report.md): Makinenin parçalarını seri numarası ve makine adı olmadan paylaşılabilir biçimde raporlar.
- [Büyük dosyalar](../scripts/system/large-files.md): Verilen klasördeki en büyük dosyaları boyuta göre sıralayıp raporlar.
- [Sistem sağlığı](../scripts/system/system-health.md): İşletim sistemini ve sistem diskindeki boş alanı tek seferde özetler.
- [Doğrulamalı yedekleme](../scripts/system/verified-backup.md): Bir klasörü tarihli arşive alır, geçici klasöre açıp SHA-256 özetiyle doğrular.
- [Ağ teşhisi](../scripts/network/net-diagnose.md): Bağlantıyı beş katmanda sırayla sınar, ilk bozulan katmanı ve süresini bildirir.
- [Açık portlar](../scripts/network/open-ports.md): Dinleyen portları süreçleriyle listeler.
- [SSH denetimi](../scripts/network/ssh-audit.md): SSH sunucu ayarlarını ve `.ssh` özel anahtar izinlerini salt okunur denetler.
- [Açılış programları](../scripts/security/startup-report.md): Bilgisayar açılınca kendiliğinden başlayan programları listeler.
- [Güvenlik duvarı raporu](../scripts/security/firewall-report.md): Gelen bağlantıya izin veren güvenlik duvarı kurallarını raporlar.
- [Başarısız girişler](../scripts/security/failed-logons.md): Başarısız oturum açma denemelerini hesaba göre toplar.
- [Disk sağlığı](../scripts/hardware/disk-health.md): Disk sağlığını, aşınmayı ve doluluğu özetler.
- [Pil yıpranması](../scripts/hardware/battery-report.md): Pilin ne kadar yıprandığını tek satırda söyler.
- [Sorunlu aygıtlar](../scripts/hardware/device-problems.md): Sürücüsü eksik ya da sorunlu aygıtları ilk adım önerisiyle listeler.
- [Geçici dosya temizliği](../scripts/system/temp-cleanup.md): Eski geçici dosyaları önce gösterir, onayla siler.
- [Kopya dosyalar](../scripts/files/duplicate-files.md): Aynı içerikli dosyaları ve boşa giden yeri bulur.
- [Klasör düzenleme](../scripts/files/organize-files.md): Dağınık İndirilenler klasörünü türlerine göre toplar, geri alabilir.
- [Toplu yeniden adlandırma](../scripts/files/bulk-rename.md): Klasördeki dosyaları önizleyerek topluca yeniden adlandırır.
- [Site durumu](../scripts/network/service-status.md): Sitelerin ayakta olup olmadığını ve yanıt süresini raporlar.

Betik yazdıkça bu sayfaya kendi satırını ekle.

---

**Diğer rehberler:** [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
