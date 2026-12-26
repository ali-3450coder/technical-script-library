---
tags: [rehber]
---

# Terimler sözlüğü

Derslerde geçen teknik terimlerin tek kaynağı. Hızlı bulabilmen için terimler alfabetik yerine konuya göre kavramsal olarak gruplanmıştır; İngilizce karşılığı yardım sayfalarında ararken işine yarar.

## Terminal ve kabuk

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Terminal | terminal emulator | Metin girip çıktı gördüğün pencere. Örnek: Windows Terminal. |
| Kabuk | shell | Yazdığın komutu yorumlayıp çalıştıran program: CMD, PowerShell, Bash. |
| İstem | prompt | Kabuğun komut beklediğini gösteren satır başı: `C:\>`, `PS C:\>`, `$`. |
| Komut | command | Kabuğa verdiğin iş. Kabuğun içinde yerleşik olabilir ya da ayrı bir programdır. |
| Cmdlet | cmdlet | PowerShell'in `Fiil-İsim` biçimindeki yerleşik komutu: `Get-ChildItem`. |
| Takma ad | alias | Bir komutun kısa adı. PowerShell'de `ls`, `Get-ChildItem` demektir. |
| Profil | profile | Kabuk açılırken çalışan ayar betiği. Bash'te `~/.bashrc`, PowerShell'de `$PROFILE`. |
| Çalışma klasörü | working directory | Kabuğun o an içinde bulunduğu klasör. Göreli yollar buradan başlar. |
| Tam yol, göreli yol | absolute, relative path | Tam yol kökten, göreli yol çalışma klasöründen başlar. |
| Etkileşimli kabuk | interactive shell | Kullanıcıdan komut bekleyen kabuk. |
| Oturum açma kabuğu | login shell | Oturum açılırken başlayan kabuk. |
| Önek tuşu | prefix key | `tmux`'a sonraki tuşun kendisine ait olduğunu bildiren tuş. |
| POSIX | POSIX | Unix benzeri sistemlerin ortak kabuk ve araç standardı. |
| Bashism | bashism | Bash'te çalışan ancak POSIX `/bin/sh` içinde olmayan yazım. |
| .NET | .NET | PowerShell'in üzerinde çalıştığı çalışma zamanı altyapısı. |
| WSL | Windows Subsystem for Linux | Windows içinde tam bir Linux ortamı ve Bash çalıştırmayı sağlayan alt sistem. |
| LTS | long-term support | Uzun süre güvenlik güncellemesi alan sürüm. |
| UTF-8 | UTF-8 | Türkçe harfler dâhil tüm karakterleri destekleyen standart metin kodlaması. |
| BOM | byte order mark | Dosya başında metin kodlamasını bildiren baytlar. |

## Komutun parçaları

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Parametre | parameter | Betiğin ya da fonksiyonun tanımında değeri bekleyen **ad**: `param($Ad)`. |
| Argüman | argument | Çağırırken verdiğin **değer**: `-Ad ali` içindeki `ali`. |
| Seçenek | option, flag | Komutun davranışını değiştiren argüman: `-l`, `--help`, `/s`. |
| Anahtar parametre | switch parameter | PowerShell'de değer almayan, yazılınca açık sayılan parametre: `-Recurse`. |
| Çıkış kodu | exit code | Program biterken bıraktığı sayı. `0` başarı, başka değerler genelde hata demektir. |
| Standart girdi, çıktı, hata | stdin, stdout, stderr | Programın üç hazır akışı. Bash ve CMD'de numaraları 0, 1 ve 2'dir. |
| Yönlendirme | redirection | Bir akışı dosyaya ya da başka bir akışa bağlama: `>`, `>>`, `2>`, `<`, `2>&1`. |
| Boru hattı | pipeline | Bir komutun çıktısını sonrakine aktarma: `\|`. Bash metin, PowerShell nesne aktarır. |

## Betik yazma

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Betik | script | Kabuğun baştan sona çalıştırdığı komut dosyası. |
| Değişken | variable | Ad verilmiş değer. |
| Ortam değişkeni | environment variable | Kabuktan başlattığı programlara da geçen değişken: `PATH`. |
| PATH | PATH | Kabuğun adını yazdığın programları sırayla aradığı klasör listesi. |
| Dizi | array | Sıra numarasıyla erişilen değer listesi. |
| Karma tablo | hashtable, associative array | Adla erişilen değerler. Bash'teki adı ilişkisel dizidir. |
| JSON | JavaScript Object Notation | Anahtar-değer ve listelerle yapılandırılmış, web servislerinin yaygın veri biçimi. |
| CSV | comma-separated values | Sütunları virgülle ayrılmış düz metin tablo biçimi. |
| Nesne | object | Özellikleri ve yöntemleri olan veri. PowerShell çıktısı nesnedir. |
| Özellik, yöntem | property, method | Nesnenin taşıdığı bilgi (`.Length`) ve yapabildiği iş (`.ToUpper()`). |
| Tırnaklama | quoting | Metni tek parça tutma. Tek tırnak olduğu gibi bırakır, çift tırnak değişkeni açar. |
| Kaçış karakteri | escape character | Sonraki işaretin özel anlamını kaldırır: Bash `\`, PowerShell `` ` ``, CMD `^`. |
| Genişletme | expansion | Kabuğun `$ad` ya da `*.txt` yerine gerçek değeri koyması. |
| Sözcük bölme | word splitting | Bash'in tırnaksız genişletme sonucunu `IFS` içindeki işaretlerden (varsayılan boşluk, sekme, satır sonu) ayırması. |
| Joker | wildcard, glob | Dosya adı kalıbı: `*.txt`. Düzenli ifade değildir. |
| Niteleyici | glob qualifier | Zsh'te jokerin sonuna eklenen süzgeç: `(.Lm+1)`. |
| Düzenli ifade | regular expression, regex | Metin kalıbı dili: `^[0-9]+$`. |
| Alt kabuk | subshell | Ayrı kopyada çalışan kabuk. İçinde değişen değişken dışarıya dönmez. |
| Modül | module | Başka betiklerin yükleyip kullandığı fonksiyon paketi. |
| Splatting | splatting | PowerShell'de argümanları karma tablodan (ada göre) ya da diziden (sıraya göre) topluca verme: `Copy-Item @ayar`. |

## Güvenilir betik

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Prova | dry run | Değişiklik yapmadan ne olacağını gösterme: `-WhatIf`, `--dry-run`. |
| Eşgüçlü | idempotent | İkinci kez çalışınca sonucu değiştirmeyen iş. |
| Atomik | atomic | Ya tamamen olan ya hiç olmayan işlem. Yarım sonuç görünmez. |
| Yarış durumu | race condition | Sonucun, aynı anda çalışan işlerin sırasına bağlı kalması. |
| Kilit | lock | Aynı işin iki kopyasının birlikte çalışmasını önleyen işaret. |
| Zaman aşımı | timeout | Bir işi beklemenin üst sınırı. |
| Hata ayıklama | debugging | Hatanın yerini ve nedenini adım adım bulma. |
| Kesme noktası | breakpoint | Betiğin durup o anki değişken değerlerini gösterdiği yer. |
| Statik analiz | static analysis, lint | Betiği çalıştırmadan hata arama: `shellcheck`, `PSScriptAnalyzer`. |

## Sistem ve ağ

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Süreç | process | Çalışan program. Numarasına PID denir. |
| PID | process ID | İşletim sisteminin çalışan her sürece verdiği benzersiz numara. |
| Servis | service, daemon | Arka planda çalışan, sistemin yönettiği program. |
| systemd | systemd | Modern Linux dağıtımlarında açılışı, servisleri ve zamanlayıcıları yöneten sistem yöneticisi. |
| Arka plan işi | job | Kabuğun beklemeden yürüttüğü komut. |
| Zamanlanmış görev | scheduled task, cron job, timer | Sistemin belirli saatte ya da olayda başlattığı iş. |
| Port | port | Bir makinede ağ trafiğinin hangi programa gideceğini belirten numara. |
| Dinleyen port | listening port | Bir programın bağlantı beklediği port. |
| Kurulu bağlantı | established connection | İki ucu belli, o an süren ağ bağlantısı. |
| SSH | Secure Shell | Uzak makineye şifreli bağlanıp komut çalıştırma ve dosya aktarma protokolü. |
| HTTP / HTTPS | Hypertext Transfer Protocol (Secure) | Web sayfaları ve API'ler için istek-yanıt protokolü; HTTPS trafiği TLS ile şifreler. |
| Güvenlik duvarı | firewall | Ağ trafiğine kurala göre izin veren ya da engelleyen katman. |
| Bağlama noktası | mount point | Linux'ta bir diskin klasör olarak göründüğü yer. |
| Bağ | link | Dosyayı kopyalamadan ona ikinci yol ya da ad açma. |
| Sembolik bağ | symbolic link | Başka bir yolu gösteren dosya. |
| Sabit bağ | hard link | Aynı dosya verisine verilen ikinci dosya adı. |
| Sahip | owner | Dosyanın izinlerini değiştirebilen hesap. |

## Güvenlik

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Kimlik doğrulama | authentication | Kim olduğunu kanıtlama. |
| Yetkilendirme | authorization | Neye iznin olduğunu belirleme. |
| En az yetki | least privilege | İşe yeten en düşük yetkiyle çalışma. |
| root | root | Linux ve Unix sistemlerde sınırsız yetkiye sahip en üst yönetici hesabı. |
| sudo | superuser do | Linux'ta tek bir komutu geçici olarak yönetici (`root`) yetkisiyle çalıştırma aracı. |
| Özet | hash, digest | Veriden hesaplanan sabit uzunlukta değer. Şifreleme değildir, geri çevrilmez. |
| Dijital imza | digital signature | Dosyanın kimden geldiğini ve değişmediğini gösteren kanıt. |
| Açık anahtar, özel anahtar | public, private key | Açık olan imzayı doğrular, özel olan imzayı üretir ve gizli tutulur. |
| Parmak izi | fingerprint | Bir anahtarı benzersiz tanıtan kısa özet. |
| Şifreleme | encryption | Veriyi anahtarı olmayanın okuyamayacağı hâle getirme. |
| Olay kimliği | event ID | Windows günlüğünde olay türünü belirten numara. |
| Denetim ilkesi | audit policy | Hangi güvenlik olayının günlüğe yazılacağını belirleyen ayar. |
| Dışlama | exclusion | Virüsten korumanın bilerek taramadığı klasör ya da dosya. |
| Olay müdahalesi | incident response | Güvenlik bulgusundan sonra izlenen doğrulama, ayırma ve kurtarma sırası. |
| Komut enjeksiyonu | command injection | Girdinin veri yerine komut olarak çalışması. |
| Çalıştırma ilkesi | execution policy | PowerShell'in yanlışlıkla betik çalıştırmayı önleyen ayarı. Güvenlik sınırı değildir. |

## Donanım, medya ve kapsayıcı

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Ekran kartı | GPU | Aynı işlemi çok sayıda veriye birden uygulayan işlemci. |
| Ekran kartı belleği | VRAM | Ekran kartının kendi yüksek hızlı belleği. |
| Sürücü | driver | İşletim sisteminin donanımla konuşmasını sağlayan yazılım. |
| Çekirdek modülü | kernel module | Linux çekirdeğine çalışırken eklenip çıkarılabilen sürücü ya da bileşen. |
| Bölüm | partition | Fiziksel diskin işletim sistemi için ayrılmış mantıksal parçası. |
| Dosya sistemi | file system | Bölümde dosya ve klasörlerin nasıl saklandığını belirleyen yapı: NTFS, ext4. |
| SMART | SMART | Diskin kendi sağlık ve aşınma sayaçlarını bildiren sistem. |
| Kodek | codec | Görüntü ya da sesi sıkıştırma ve açma yöntemi: H.264, AAC. |
| Medya kapsayıcısı | container format | Görüntü ve ses akışlarını bir arada tutan dosya biçimi: mp4, mkv. |
| Bit hızı | bit rate | Saniyede harcanan medya verisi miktarı. |
| Anahtar kare | keyframe | Önceki karelere bağlı olmadan tek başına açılabilen tam görüntü karesi. |
| Model parametresi | model parameter, weight | Yapay zekâ modelinin öğrendiği sayı. Betik parametresinden ayrıdır. |
| Belirteç | token | Modelin işlediği metin parçası. Kimlik doğrulama belirtecinden (API token) ayrıdır. |
| Bağlam penceresi | context window | Modelin aynı anda görebildiği toplam belirteç sınırı. |
| Nicemleme | quantization | Model ağırlıklarını daha az bitle saklayarak bellek kullanımını düşürme. |
| İstem enjeksiyonu | prompt injection | Verinin içindeki metnin modele komut gibi etki etmesi. |
| Kapsayıcı | container | Çekirdeği paylaşan, kendi dosya ve süreç görünümü olan yalıtılmış süreç. |
| İmaj | image | Kapsayıcının başlatıldığı salt okunur kalıp. |
| Katman | layer | İmajın tek bir yapım adımının dosya farkı. |
| Birim | volume | Kapsayıcının ömründen bağımsız kalıcı veri alanı. |
| Ad alanı | namespace | Linux'ta bir sürecin hangi sistem kaynaklarını görebileceğini sınırlar. |
| cgroup | control group | Linux'ta bir sürecin işlemci ve bellek kullanımını sınırlar. |

## Git ve yayımlama

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Depo | repository | Dosyaların ve geçmişlerinin tutulduğu proje. |
| Hazırlık alanı | staging area, index | Sonraki commit'e girecek değişikliklerin toplandığı yer. |
| Commit | commit | Projenin o anki hâlinin açıklamalı kaydı. |
| Dal | branch | Belirli bir commit'i gösteren ve ilerledikçe taşınan çalışma etiketi. |
| HEAD | HEAD | O an hangi dalda ya da commit'te bulunduğunu gösteren işaret. |
| Ayrık HEAD | detached HEAD | HEAD'in bir dal yerine doğrudan bir commit'i göstermesi. |
| Uzak depo | remote | Deponun başka makinedeki kopyası; varsayılan kısa adı `origin`. |
| Uzak izleme dalı | remote-tracking branch | Uzaktaki dalın yerel deponun son gördüğü konumu: `origin/main`. |
| Fork | fork | Başkasının deposunun kendi hesabındaki kopyası. |
| Upstream | upstream | Fork'un alındığı asıl depo. |
| Birleştirme | merge | İki dalın değişikliklerini tek dalda toplama. |
| İleri sarma | fast-forward | Yeni commit yazmadan dal etiketini doğrudan ileri alma. |
| Çakışma | merge conflict | İki tarafın aynı satırı farklı değiştirmesi. |
| Ortak ata | merge base | İki dalın birbirinden ayrıldığı ortak commit. |
| Rebase | rebase | Commit'leri başka bir commit'in üstüne yeniden yazma. |
| Cherry-pick | cherry-pick | Tek bir commit'in değişikliğini bulunduğun dala uygulama. |
| Reflog | reflog | HEAD'in ve dalların bulunduğu yerlerin yerel geçmiş kaydı. |
| Stash | stash | Yarım kalmış değişiklikleri geçici olarak kenara alma. |
| Bisect | bisect | Hatayı getiren commit'i geçmişi ikiye bölerek bulma. |
| Etiket | tag | Bir commit'e verilen sabit ad, çoğunlukla sürüm numarası. |
| Pull request | pull request, PR | Dalını birleştirmeden önce incelemeye açma isteği. |
| Sürekli entegrasyon | continuous integration, CI | Her değişiklikte denetimlerin otomatik çalışması. |
| İş akışı | workflow | GitHub Actions'ın belirli olaylarda çalıştırdığı otomasyon dosyası. |
| Matris | matrix | Aynı işi farklı sistem ya da sürümlerde paralel çalıştırma. |
| Kural kümesi | ruleset | Bir dala kimin hangi koşullarla yazabileceğini belirleyen kurallar. |
| Sır | secret | Şifreli saklanan ve günlüklerde gizlenen anahtar ya da parola. |
| Anlamsal sürümleme | semantic versioning | `ANA.ARA.YAMA` numarası: uyumsuz değişiklik, yeni özellik, hata düzeltmesi. |

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
