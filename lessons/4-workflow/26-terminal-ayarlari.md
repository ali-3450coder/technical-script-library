---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 26. Terminalini hızlandırma

Bu dersin sonunda sık yazdığın komutlara kısa ad verecek, eski komutları arayıp bulacak ve ayarlarını yedekli biçimde kalıcı yapacaksın.

[İlk on ders](../1-basics/01-terminal-nedir.md) bu ders için yeter, istersen temel seviyeden sonra doğrudan buraya gelebilirsin.

## Neden önemli?

Her gün aynı klasöre gidip aynı listeyi alıyorsan aynı satırları defalarca yazıyorsun. Üç küçük kısayol ve geçmişte arama, bu tekrarın çoğunu bitirir.

## Klavye kısayolları

Hiçbir ayar yapmadan şimdi deneyebilirsin:

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Adı tamamla | `Tab` | `Tab` | `Tab` |
| Önceki komut | `Yukarı ok` | `Yukarı ok` | `Yukarı ok` |
| Geçmişte ara | `F7` (liste) | `Ctrl+R` | `Ctrl+R` |
| Yazdığınla başlayan eski komut | `F8` | `F8` | Yok |
| Satır başı, satır sonu | `Home`, `End` | `Home`, `End` | `Ctrl+A`, `Ctrl+E` |
| Bir kelime geri git | `Ctrl+Sol ok` | `Ctrl+Sol ok` | `Alt+B` |
| Ekranı temizle | `cls` | `Ctrl+L` | `Ctrl+L` |
| Çalışan komutu durdur | `Ctrl+C` | `Ctrl+C` | `Ctrl+C` |

`Ctrl+R` bastıktan sonra komutun aklında kalan parçasını yaz. Tekrar bastıkça daha eski eşleşmeye gider. `Enter` bulduğunu hemen çalıştırır, önce düzenlemek için sağ oka bas.

Geçmiş diske de yazılır. Komut satırına yazdığın parola orada kalır, bu yüzden parolayı komuta yazma.

## Takma ad ve fonksiyon

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Kısa ad ver | `doskey ll=dir /a $*` | `Set-Alias yaz Write-Output` | `alias ll='ls -la'` |
| Olanları listele | `doskey /macros` | `Get-Alias` | `alias` |
| Bir adın ne olduğunu gör | `doskey /macros` | `Get-Command yaz` | `type ll` |
| Kaldır | `doskey ll=` | `Remove-Item Alias:\yaz` | `unalias ll` |

- CMD'de `$*` kısayoldan sonra yazdığın her şeyi komuta ekler.
- PowerShell'de takma ad yalnız komut adını kısaltır, parametre taşımaz. Parametreli kısayol için fonksiyon yaz.
- Bash'te birden fazla adım gerekiyorsa yine fonksiyon yaz.

Yeni adı vermeden önce kullanılıp kullanılmadığına bak: PowerShell'de `Get-Command ad`, Bash'te `type ad`. `rm` ya da `del` gibi adların anlamını değiştirme.

## Uygulama

Kısayollar yalnız açık pencerede kalır, pencereyi kapatınca kaybolur. İşe yaradığını görmeden kalıcı yapma.

**CMD**

Bu satırları pencereye yaz. `doskey` kısayolları betik dosyasının içinde çalışmaz.

```bat
doskey ll=dir /a $*
doskey ust=cd ..
doskey gecici=cd /d %TEMP%
doskey /macros
```

`gecici`, sonra `ll` yaz. Geçici klasörünün içeriğini görmelisin. Temizlik için pencereyi kapat.

**PowerShell**

Üç kısayolu bir deneme dosyasına yaz ve oturumuna yükle. Baştaki nokta, dosyadaki fonksiyonları bu pencereye alır, Bash'teki karşılığı `source` komutudur. `@'` ile `'@` arasındaki satırlar olduğu gibi tek metin sayılır, Bash'te aynı işi `<<'SON'` ile `SON` satırı yapar. `@args`, kısayoldan sonra yazdığın argümanları komuta aktarır.

```powershell
$deneme = Join-Path $env:TEMP 'profil-deneme.ps1'
@'
function ll { Get-ChildItem -Force @args }
function ust { Set-Location .. }
function gecici { Set-Location $env:TEMP }
'@ | Set-Content $deneme
. $deneme
gecici
Get-Command ll, ust, gecici | Select-Object CommandType, Name
ust
Remove-Item $deneme
```

**Bash**

```bash
deneme=$(mktemp)
cat > "$deneme" <<'SON'
alias ll='ls -la'
ust() { cd ..; }
gecici() { cd "${TMPDIR:-/tmp}"; }
SON
source "$deneme"
gecici
alias ll
type ust
ust
pwd
rm "$deneme"
```

PowerShell'de üç satırda da `Function` görmelisin. Bash'te `alias ll='ls -la'` ve fonksiyonun içeriği görünür. Şimdi örnekleri kendi en sık yazdığın üç komutla değiştir.

## Kalıcı yapma

Profil, terminal açılınca kendiliğinden çalışan betiktir. Bozuk bir profil her pencerede hata verir. Bu yüzden önce yedek al.

**CMD**

CMD'nin profil dosyası yoktur. Kısayolları bir dosyaya yaz ve pencereyi o dosyayla aç:

```bat
rem Sistemi değiştirir
if exist "%USERPROFILE%\kisayollar.txt" copy "%USERPROFILE%\kisayollar.txt" "%USERPROFILE%\kisayollar.yedek.txt"
notepad "%USERPROFILE%\kisayollar.txt"
```

Dosyada her satır `ll=dir /a $*` biçimindedir. Masaüstü kısayolunun hedefine şunu yaz: `cmd /k doskey /macrofile="%USERPROFILE%\kisayollar.txt"`.

**PowerShell**

```powershell
# Sistemi değiştirir
New-Item -ItemType Directory -Force (Split-Path $PROFILE) | Out-Null
if (Test-Path $PROFILE) {
    Copy-Item $PROFILE ("$PROFILE.{0:yyyyMMdd-HHmmss}.yedek" -f (Get-Date))
} else {
    New-Item -ItemType File $PROFILE | Out-Null
}
notepad $PROFILE
```

**Bash**

```bash
# Sistemi değiştirir
[ -f ~/.bashrc ] && cp ~/.bashrc ~/.bashrc."$(date +%Y%m%d-%H%M%S)".yedek
nano ~/.bashrc
```

Satırlarını dosyanın sonuna ekle, kaydet, sonra eski pencereyi kapatmadan yeni bir pencere aç. Hata varsa eski pencereden düzeltirsin.

Geri dönmek için yedeği asıl adıyla kopyala. Yedeğin adını önce `Get-ChildItem "$PROFILE*"` ya da `ls ~/.bashrc*` ile bul:

```powershell
# Sistemi değiştirir
Copy-Item "$PROFILE.20260101-090000.yedek" $PROFILE
```

```bash
# Sistemi değiştirir
cp ~/.bashrc.20260101-090000.yedek ~/.bashrc
```

Profil hiç yoktuysa yedek de yoktur, geri dönmek için eklediğin satırları sil. CMD'de `kisayollar.yedek.txt` dosyasını geri kopyala ve masaüstü kısayolunu eski hâline getir. Terminal hiç kullanılamıyorsa profilsiz aç: `powershell -NoProfile` ya da `bash --norc`.

Profile parola veya anahtar yazma. İnternetten hazır profil aldıysan her satırını okumadan yükleme.

## Windows Terminal

CMD, PowerShell ve WSL'i aynı pencerede sekmelerle açar.

| İş | Tuş |
| :--- | :--- |
| Yeni sekme | `Ctrl+Shift+T` |
| Sekmeyi ya da bölmeyi kapat | `Ctrl+Shift+W` |
| Pencereyi ikiye böl | `Alt+Shift+D` |
| Bölmeler arasında geç | `Alt` ve ok tuşları |
| Ekrandaki yazıda ara | `Ctrl+Shift+F` |
| Bütün eylemleri ara | `Ctrl+Shift+P` |
| Ayarlar | `Ctrl+,` |

Varsayılan terminali, yazı tipini ve başlangıç klasörünü ayarlardan seçersin.

## Hız kazandıran kullanım

- `cd -` Bash'te bir önceki klasöre döner.
- `!!` Bash'te son komuttur. `sudo !!` onu yönetici olarak yineler. Önce son komutun ne olduğundan emin ol.
- Yukarı okun yalnız yazdığınla başlayanları getirmesi için PowerShell'de, yalnız bu oturumda:

```powershell
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
```

## Sık karşılaşılan sorunlar

- **PowerShell `running scripts is disabled` diyor:** Betik çalıştırma ilkesi profili engelliyor. [İlk betiğin](../1-basics/08-ilk-betik.md) dersindeki yolu izle.
- **Türkçe harfler profilde bozuk çıkıyor:** PowerShell 5.1, BOM olmayan UTF-8 dosyayı yanlış okur. Profil metnini ASCII harflerle yaz.
- **Bash takma adı betikte çalışmıyor:** Takma adlar yalnız etkileşimli pencerede açıktır. Betikte tam komutu ya da fonksiyon kullan.
- **Kısayol yeni pencerede yok:** Dosyayı kaydettiğini ve doğru terminalin profilini düzenlediğini kontrol et. PowerShell 7 ile 5.1'in profilleri ayrıdır.

## Kendini dene

1. Geçmişinde `cd` geçen eski bir komutu `Ctrl+R` ya da `F7` ile bul.
2. En sık yazdığın üç komutu listele ve her birine yalnız bu oturumda geçerli bir kısayol ver.
3. PowerShell'de `Set-Alias ll 'Get-ChildItem -Force'` yazıp `ll` çalıştır. Neden hata verdiğini açıkla.

## Betik görevin

- **Görev:** Yeni bir bilgisayara da taşıyabileceğin profil örneği yaz.
- **Dosya:** `scripts/system/profile-example.ps1` ve `.sh`
- **Gereksinimler:** En az üç kısayol. Yüklenince ekrana yazı basmaz, klasör değiştirmez. Kişisel yol ve sır içermez. Gerekli program yoksa o kısayolu atlar, hata vermez.
- **Bitti sayılması için:**
  1. Dosya yüklendiğinde hata çıkmıyor ve üç kısayol çalışıyor.
  2. İki kez yüklendiğinde sonuç değişmiyor.
  3. Olmayan bir programa bağlı kısayol sessizce atlanıyor.
  4. Gerçek profil dosyana dokunmadan denedin.

<details>
<summary>İpuçları</summary>

- Program var mı: PowerShell'de `Get-Command` ve `-ErrorAction SilentlyContinue`, Bash'te `command -v`.
- Ev klasörü için sabit yol yazma, `$HOME` kullan.
- Sıra: önce programı denetle, varsa fonksiyonu tanımla, sonra ayrı bir pencerede `.` ya da `source` ile yükleyip dene.

</details>

---

- **Önceki:** [GitHub ve pull request](25-github-pr.md)
- **Sonraki:** [İleri metin işleme](27-metin-isleme.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
