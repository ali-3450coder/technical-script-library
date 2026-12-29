---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, security]
---

# 16. Dosya doğrulama ve betik güvenliği

Bu dersin sonunda bir dosyanın değişip değişmediğini özetiyle anlayacak, imzasına bakacak ve indirdiğin betiği çalıştırmadan önce inceleyeceksin.

## Neden önemli?

Bir kurulum dosyası indirdin. İnerken bozulmuş ya da başkası tarafından değiştirilmiş olabilir. Dosyanın adı ve simgesi bunu göstermez.

## SHA-256 özeti

Özet, dosyanın içeriğinden hesaplanan 64 karakterlik bir değerdir. İçerikte tek bir karakter değişse özet tamamen değişir. Özetten dosyaya geri dönülemez.

> [!IMPORTANT]
> Özet tek başına güven vermez. Ancak yayıncının güvenilir kaynaktan duyurduğu değerle karşılaştırırsan anlam kazanır. Zararlı bir dosyanın da geçerli bir özeti vardır.

Beklenen değeri nereden aldığın önemlidir:

- **İyi:** Yayıncının kendi sitesi, imzalı duyuru, resmî sürüm sayfası.
- **Zayıf:** Dosyayla aynı sayfadaki değer. İndirme hatasını yakalar ama siteyi ele geçiren kişi ikisini birden değiştirebilir.
- **Anlamsız:** Dosyayı veren yabancının gönderdiği ya da senin aynı dosyadan az önce hesapladığın değer.

MD5 ve SHA-1 artık güvenlik için kullanılmaz. SHA-256 ya da daha güçlüsünü seç.

## Dijital imza

Özet "dosya aynı mı?" sorusunu, imza "kim imzaladı ve sonra değişti mi?" sorusunu yanıtlar. İmza dosyanın zararsız olduğunu kanıtlamaz. İmzalayanın adını da beklediğin yayıncıyla karşılaştır.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| SHA-256 al | `certutil -hashfile a.zip SHA256` | `Get-FileHash a.zip` | `sha256sum a.zip` |
| Listeyle doğrula | Yok | Yok | `sha256sum -c ozetler.txt` |
| İmzaya bak | Yok | `Get-AuthenticodeSignature a.exe` | `gpg --verify a.zip.asc a.zip` |

**PowerShell**

```powershell
Get-AuthenticodeSignature "$env:windir\System32\notepad.exe" |
    Select-Object Status, @{ n = 'Imzalayan'; e = { $_.SignerCertificate.Subject } } | Format-List
```

`Status` değerleri:

- `Valid`: İmza geçerli, dosya imzadan sonra değişmemiş.
- `NotSigned`: İmza yok. Kötü olduğu anlamına gelmez, kaynağını başka yoldan doğrula.
- `HashMismatch`: Dosya imzadan sonra değişmiş. Çalıştırma.

### GPG imzası nasıl çalışır?

Yayıncının iki anahtarı vardır. **Özel anahtar** yalnız ondadır ve imzayı üretir. **Açık anahtar** herkestedir ve imzayı denetler. `.asc` dosyası, asıl dosyanın yanında duran ayrı imzadır.

İki tarafı da kendin oyna. Anahtar geçici klasörde durur, kendi anahtarlarına dokunmaz. **Tahmin:** Dosyaya bir satır eklenince ikinci denetim ne der?

```bash
export GNUPGHOME="$(mktemp -d)"; cd "$GNUPGHOME"
gpg -q --batch --passphrase '' --quick-gen-key 'Ders 16 <ders16@example.com>' default default 1d 2>/dev/null
echo merhaba > a.txt
gpg -q --armor --detach-sign a.txt
LC_ALL=C gpg --verify a.txt.asc a.txt 2>&1 | grep signature
echo ek >> a.txt
LC_ALL=C gpg --verify a.txt.asc a.txt 2>&1 | grep signature
gpgconf --kill all
cd / && rm -r "$GNUPGHOME"; unset GNUPGHOME
```

<details><summary>Beklenen</summary>

Önce `Good signature`, sonra `BAD signature`. **Farklıysa:** `No public key`, imzayı denetleyecek açık anahtarın sende olmadığını söyler, dosya hakkında bir şey söylemez.
</details>

Gerçek indirmede açık anahtarın parmak izini yayıncının resmî sayfasıyla karşılaştır. Yanlış anahtarla alınan "Good signature" bir şey kanıtlamaz. `gpg` bu denetimi yapmadığın anahtar için "not certified with a trusted signature" uyarısı verir.

## Uygulama

Özeti al, dosyayı değiştir, farkı gör.

**CMD**

```bat
if not exist "%TEMP%\ders16" mkdir "%TEMP%\ders16"
cd /d "%TEMP%\ders16"
echo merhaba > not.txt
certutil -hashfile not.txt SHA256
echo ek satir >> not.txt
certutil -hashfile not.txt SHA256
cd /d "%TEMP%" && rmdir /s /q "%TEMP%\ders16"
```

**PowerShell**

```powershell
$d = Join-Path $env:TEMP 'ders16'
New-Item -ItemType Directory -Force $d | Out-Null
Set-Content "$d\not.txt" 'merhaba'
$once = (Get-FileHash "$d\not.txt").Hash
Add-Content "$d\not.txt" 'ek satır'
$sonra = (Get-FileHash "$d\not.txt").Hash
"Önce : $once"
"Sonra: $sonra"
"Aynı mı? $($once -eq $sonra)"
Remove-Item $d -Recurse
```

Son satır `False` yazar.

**Bash**

```bash
d="$(mktemp -d)"
cd "$d"
echo merhaba > not.txt
sha256sum not.txt > ozetler.txt
sha256sum -c ozetler.txt
echo "ek satır" >> not.txt
sha256sum -c ozetler.txt || echo "Dosya değişti"
cd / && rm -r "$d"
```

İlk denetim `not.txt: OK`, ikincisi `not.txt: FAILED` yazar.

Gerçek bir indirmede yayıncının verdiği değeri kendin hesaplama, kaynağından kopyala. Gözle yalnız ilk birkaç karaktere bakma, bütün değeri karşılaştır:

- **PowerShell:** `(Get-FileHash a.zip).Hash -eq 'YAYINCININ_DEĞERİ'`
- **Bash:** `echo 'YAYINCININ_DEĞERİ  a.zip' | sha256sum -c` (arada iki boşluk var)

## İndirilen betiği önce oku

`curl ... | bash` ya da `irm ... | iex` kalıbı, okumadığın kodu doğrudan çalıştırır. Bunun yerine:

1. Dosyaya indir: `curl -fLo kur.sh https://example.com/kur.sh`. PowerShell'de `curl` başka bir komutun takma adıdır, `curl.exe -fLo kur.ps1 https://example.com/kur.ps1` yaz.
2. Varsa özetini ve imzasını doğrula.
3. Metin olarak aç ve oku: `less kur.sh`, PowerShell'de `Get-Content kur.ps1`.
4. Şunları ara: silme komutları, yetki yükseltme, yeni indirme, gizlenmiş metin (`base64`, `-EncodedCommand`), başlangıca kayıt.
5. Anlamadığın satır varsa çalıştırma. Prova modu varsa önce onu kullan.

`bash -n kur.sh` betiği çalıştırmadan yalnız yazım hatalarını arar. Güvenli olduğunu söylemez.

Windows, tarayıcıyla internetten inen dosyaları işaretler (`curl.exe` bu işareti koymaz). İşareti `Get-Content kur.ps1 -Stream Zone.Identifier` ile görebilirsin, `ZoneId=3` internet demektir. `Unblock-File` işareti kaldırır, bunu ancak inceledikten sonra yap. Çalıştırma ilkesi (`ExecutionPolicy`) kazayla çalıştırmayı zorlaştırır, güvenlik sınırı değildir.

## Defender ne diyor?

Özet ve imza kaynağı denetler, virüsten koruma içeriği tarar. Çalıştığını varsayma, sor:

```powershell
Get-MpComputerStatus | Select-Object AntivirusEnabled, RealTimeProtectionEnabled, AntivirusSignatureAge, IsTamperProtected
Get-MpThreatDetection | Select-Object -First 5 InitialDetectionTime, ThreatID, ActionSuccess
(Get-MpPreference).ExclusionPath
```

- `AntivirusSignatureAge` imza listesinin kaç günlük olduğudur, küçük olmalı. Başka bir virüsten koruma kuruluysa Defender kapalı görünebilir.
- `Get-MpThreatDetection` geçmiş bulguları listeler. `Get-MpThreat` adlarını verir.
- **Dışlama**, taranmayan klasördür. Yetkin yoksa liste yerine "Must be an administrator" yazısı gelir. Bunu "dışlama yok" sanma, yönetici penceresinde yeniden bak. Eklemediğin bir dışlama ciddi bir işarettir.

Temiz sonuç da kanıt değildir, yeni bir zararlıyı hiçbir liste tanımayabilir.

## Betikte sır tutma

Parola, API anahtarı ve belirteç betiğe yazılmaz. Dosya paylaşılır, yedeklenir ya da Git geçmişinde kalır.

- **Kullanıcıya sor:** PowerShell'de `Get-Credential`, Bash'te `read -rs parola`.
- **Kasada tut:** Parola yöneticisi ya da sunucunun sır yönetimi.
- **Ortam değişkeninden oku:** Değişken yoksa betik açık bir hatayla dursun.

Sırrı komut satırına argüman olarak da yazma. Komut geçmişinde ve süreç listesinde görünebilir. Bir sır depoya girdiyse satırı silmek yetmez. Önce o anahtarı iptal edip yenisini oluştur.

## Hız kazandıran kullanım

- `sha256sum -c ozetler.txt --quiet` yalnız sorunlu dosyaları yazar.
- `Get-FileHash *.zip | Format-List Path, Hash` birden çok dosyanın tam özetini gösterir.
- `git grep -niE "password|token|secret"` depodaki olası sırları arar. Sonuç boşsa bile kesin kanıt sayma.

## Sık karşılaşılan sorunlar

- **Özet tutmuyor:** Önce doğru sürümün değerine baktığından emin ol. Yeniden indir. Hâlâ tutmuyorsa çalıştırma, yayıncıya bildir.
- **Harfler büyük, yayıncınınki küçük:** Fark etmez. PowerShell'de `-eq` büyük küçük harf ayırmaz.
- **Aynı metnin özeti Windows ve Linux'ta farklı:** Satır sonları ve dosya kodlaması farklı olabilir.

## Kendini dene

1. Bir dosyanın adını değiştir. Özeti değişiyor mu?
2. İndirilenler klasöründeki `.exe` dosyalarından imzasız olanları listele.
3. Bir betiğindeki sabit bir değeri ortam değişkeninden okuyacak biçimde değiştir.

## Betik görevin

- **Görev:** Bir klasörün özet listesini çıkar, sonra değişen dosyaları bul.
- **Dosya:** `scripts/security/folder-integrity.ps1` ve `.sh`
- **Gereksinimler:** İki kipi olsun: liste oluştur ve denetle. Değişen, eklenen ve silinen dosyayı ayrı göstersin. Var olan listenin üstüne sormadan yazmasın. Fark yoksa 0, fark varsa 1, hata olursa 2 koduyla çıksın.
- **Bitti sayılması için:**
  - Bir dosyayı değiştir, birini sil, birini ekle. Üçünü de doğru yazıyor.
  - Adında boşluk ve Türkçe harf olan dosyada çalışıyor.
  - Liste dosyasını denetlenen klasörün dışında tutuyor.

<details>
<summary>İpuçları</summary>

1. Yolları klasöre göreli yaz, listeyi sırala, eski ve yeni listeyi yola göre karşılaştır.
2. PowerShell: `Get-ChildItem -Recurse -File`, `Get-FileHash`, `Export-Csv`, `Compare-Object`.
3. Bash: `find -print0`, `sort -z`, `xargs -0`, `sha256sum`, `comm`. `-print0` adları boşluk ya da satır sonu yerine, dosya adında bulunamayan NUL karakteriyle ayırır. `sort -z` ve `xargs -0` da aynı ayırıcıyı okur, boşluklu adlar bölünmez. `xargs`, gelen adları sonraki komuta argüman olarak verir.
4. Listeyi değiştirebilen kişi farkı gizleyebilir. Güvendiğin bir kopyayı başka yerde sakla.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [folder-integrity](../../scripts/security/folder-integrity.md).

Aynı SHA-256 özetiyle kopya dosyaları bulan hazır betik: [duplicate-files](../../scripts/files/duplicate-files.md).

---

- **Önceki:** [Günlük kayıtlarını okuma](15-gunluk-kayitlari.md)
- **Sonraki:** [Sistem bilgisi ve sağlık](../3-sysadmin/17-sistem-sagligi.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
