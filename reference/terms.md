---
tags: [rehber]
---

# Terimler sözlüğü

Derslerde geçen teknik terimlerin tek kaynağı. İngilizce karşılığı yardım sayfalarında ararken işine yarar.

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
| Dizi | array | Sıra numarasıyla erişilen değer listesi. |
| Karma tablo | hashtable, associative array | Adla erişilen değerler. Bash'teki adı ilişkisel dizidir. |
| Nesne | object | Özellikleri ve yöntemleri olan veri. PowerShell çıktısı nesnedir. |
| Özellik, yöntem | property, method | Nesnenin taşıdığı bilgi (`.Length`) ve yapabildiği iş (`.ToUpper()`). |
| Tırnaklama | quoting | Metni tek parça tutma. Tek tırnak olduğu gibi bırakır, çift tırnak değişkeni açar. |
| Kaçış karakteri | escape character | Sonraki işaretin özel anlamını kaldırır: Bash `\`, PowerShell `` ` ``, CMD `^`. |
| Genişletme | expansion | Kabuğun `$ad` ya da `*.txt` yerine gerçek değeri koyması. |
| Sözcük bölme | word splitting | Bash'in tırnaksız genişletme sonucunu `IFS` içindeki işaretlerden (varsayılan boşluk, sekme, satır sonu) ayırması. |
| Joker | wildcard, glob | Dosya adı kalıbı: `*.txt`. Düzenli ifade değildir. |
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
| Statik analiz | static analysis, lint | Betiği çalıştırmadan hata arama: `shellcheck`, `PSScriptAnalyzer`. |

## Sistem ve ağ

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Süreç | process | Çalışan program. Numarasına PID denir. |
| Servis | service, daemon | Arka planda çalışan, sistemin yönettiği program. |
| Arka plan işi | job | Kabuğun beklemeden yürüttüğü komut. |
| Zamanlanmış görev | scheduled task, cron job, timer | Sistemin belirli saatte ya da olayda başlattığı iş. |
| Port | port | Bir makinede ağ trafiğinin hangi programa gideceğini belirten numara. |
| Dinleyen port | listening port | Bir programın bağlantı beklediği port. |
| Güvenlik duvarı | firewall | Ağ trafiğine kurala göre izin veren ya da engelleyen katman. |
| Bağlama noktası | mount point | Linux'ta bir diskin klasör olarak göründüğü yer. |
| Sembolik bağ | symbolic link | Başka bir yolu gösteren dosya. |

## Güvenlik

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Kimlik doğrulama | authentication | Kim olduğunu kanıtlama. |
| Yetkilendirme | authorization | Neye iznin olduğunu belirleme. |
| En az yetki | least privilege | İşe yeten en düşük yetkiyle çalışma. |
| Özet | hash, digest | Veriden hesaplanan sabit uzunlukta değer. Şifreleme değildir, geri çevrilmez. |
| Dijital imza | digital signature | Dosyanın kimden geldiğini ve değişmediğini gösteren kanıt. |
| Şifreleme | encryption | Veriyi anahtarı olmayanın okuyamayacağı hâle getirme. |
| Komut enjeksiyonu | command injection | Girdinin veri yerine komut olarak çalışması. |
| Çalıştırma ilkesi | execution policy | PowerShell'in yanlışlıkla betik çalıştırmayı önleyen ayarı. Güvenlik sınırı değildir. |

## Git ve yayımlama

| Terim | İngilizcesi | Anlamı |
| :--- | :--- | :--- |
| Depo | repository | Dosyaların ve geçmişlerinin tutulduğu proje. |
| Commit | commit | Değişikliklerin açıklamalı kaydı. |
| Dal | branch | Ana hattan ayrı ilerleyen çalışma çizgisi. |
| Birleştirme | merge | İki dalın değişikliklerini tek dalda toplama. |
| Pull request | pull request, PR | Dalını birleştirmeden önce incelemeye açma isteği. |
| Sürekli entegrasyon | continuous integration, CI | Her değişiklikte denetimlerin otomatik çalışması. |
| Anlamsal sürümleme | semantic versioning | `ANA.ARA.YAMA` numarası: uyumsuz değişiklik, yeni özellik, hata düzeltmesi. |

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Ağ ve port](network.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
