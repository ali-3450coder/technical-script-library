---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, security]
---

# 11. Kullanıcılar ve izinler

Bu dersin sonunda bir dosyaya kimin erişebildiğini okuyacak, izni ve sahipliği değiştirip geri alacak, yönetici hesaplarını listeleyeceksin.

## Neden önemli?

Yanlışlıkla çalıştırdığın zararlı bir betik, senin yetkin kadar iş yapar. Normal kullanıcıysan zarar çoğunlukla kendi dosyalarınla sınırlı kalır. Yöneticiysen bütün sistemi etkileyebilir.

## Kullanıcı, grup ve yönetici

- **Kullanıcı:** Dosyaların ve süreçlerin sahibi olan hesap.
- **Grup:** Aynı izni birden çok kullanıcıya vermenin yolu.
- **Yönetici:** Sistemi değiştirebilen hesap. Windows'ta Administrators grubunun üyesi, Linux'ta `root` ya da `sudo` kullanabilen kullanıcı.

Windows her hesabı ve grubu **SID** denen bir kimlikle tanır. Yönetici grubunun adı Windows'un diline göre değişebilir, SID değeri hep `S-1-5-32-544` olur. Bu yüzden betikte grup adını değil SID'yi kullan.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Ben kimim? | `whoami` | `whoami` | `whoami` |
| Gruplarım | `whoami /groups` | `whoami /groups` | `id` |
| Hesaplar | `net user` | `Get-LocalUser` | `getent passwd` |
| Dosyanın izinleri | `icacls not.txt` | `(Get-Acl not.txt).Access` | `ls -l not.txt` |
| İzni değiştir | `icacls not.txt /grant "ali:(R)"` | `icacls not.txt /grant "ali:(R)"` | `chmod 640 not.txt` |

## En az yetki

En az yetki, işe yetecek kadar izinle çalışmaktır. Günlük işini normal oturumda yap, yalnız gereken komutu yükselt.

- **Windows:** Yönetici hesabında bile açtığın terminal normal yetkiyle başlar. Bu korumanın adı UAC. Yükseltmek için terminali "Yönetici olarak çalıştır" ile aç.
- **Linux:** `sudo komut` yalnız o komutu yükseltir. `sudo -l` sana hangi komutlara izin verildiğini gösterir.

Yönetici grubunda olmak, bu terminalin yükseltilmiş olduğunu göstermez. Terminalin durumunu şöyle öğren:

**PowerShell**

```powershell
$kimlik = [Security.Principal.WindowsIdentity]::GetCurrent()
$rol = [Security.Principal.WindowsBuiltInRole]::Administrator
([Security.Principal.WindowsPrincipal]$kimlik).IsInRole($rol)
```

`False` görürsen oturum yükseltilmemiştir. Bash'te `id -u` komutu yalnız root için `0` yazar.

## İzinleri okuma

**Linux** izinleri üç gruba ayırır:

```text
-rw-r----- 1 ali ali 6 Dec 25 22:09 not.txt
```

İlk karakter türdür: `-` dosya, `d` klasör. Kalan dokuz karakter sırayla sahibin, grubun ve diğer herkesin iznidir. `r` okuma (4), `w` yazma (2), `x` çalıştırma (1) demektir. Sayıları topla: `rw-r-----` değeri `640` olur. Klasörde `x`, içine girebilme iznidir.

**Windows** her kullanıcı ve grup için ayrı satır tutar:

```text
not.txt NT AUTHORITY\SYSTEM:(I)(F)
        BUILTIN\Administrators:(I)(F)
        PC\ali:(I)(F)
        BUILTIN\Users:(I)(RX)
```

`F` tam denetim, `M` değiştirme, `RX` okuma ve çalıştırma, `R` okumadır. `(I)` iznin üst klasörden devralındığını söyler. `DENY` gördüğün satır erişimi engeller.

## Sahiplik

İznin yanında bir de **sahip** vardır. Sahip, dosyanın izinlerini değiştirebilen kişidir. Dosyayı kim oluşturursa sahibi odur. Yönetici terminalinde oluşturduğun dosyanın sahibi bu yüzden sen olmayabilirsin ve sonradan "erişim reddedildi" görürsün.

`ls -l` çıktısındaki ilk ad sahip, ikincisi gruptur: `-rw-r----- 1 ali ali`.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Sahibi gör | `dir /q not.txt` | `(Get-Acl not.txt).Owner` | `stat -c '%U:%G' not.txt` |
| Sahibi değiştir | `icacls not.txt /setowner "ali"` | `icacls not.txt /setowner "ali"` | `sudo chown ali not.txt` |
| Grubu değiştir | Yok | Yok | `chgrp proje not.txt` |
| Sahipliği üstüne al | `takeown /f not.txt` | `takeown /f not.txt` | `sudo chown "$USER" not.txt` |

Linux'ta dosyayı başkasına vermek root yetkisi ister. Grubu ise üyesi olduğun bir grupla kendin değiştirebilirsin. `takeown` ve `/setowner` yalnız sahibi değiştirir, izin satırlarına dokunmaz. Sahipliği başka hesaba vermek ya da sana ait olmayan dosyanın sahipliğini almak yönetici terminali gerektirir.

Tek kullanıcıya ek izin vermek için sahibi değiştirmen gerekmez. Linux'ta `setfacl -m u:veli:r not.txt` bunu yapar, `setfacl -x u:veli not.txt` geri alır. Komut `acl` paketiyle gelir.

Geri alabilmek için **önce eski sahibi yaz**. Kendi deneme dosyanda:

```bash
# Yönetici gerekir, sistemi değiştirir
f=$(mktemp)
eski=$(stat -c '%u:%g' "$f"); echo "$eski"
sudo chown root:root "$f"; ls -l "$f"
sudo chown "$eski" "$f"; ls -l "$f"
rm "$f"
```

```powershell
# Yönetici gerekir, sistemi değiştirir
$f = New-Item "$env:TEMP\ders11-sahip.txt" -Force
$eski = (Get-Acl $f).Owner; $eski
icacls $f /setowner $env:USERNAME
(Get-Acl $f).Owner
icacls $f /setowner $eski
Remove-Item $f
```

Yönetici terminalinde yeni dosya `BUILTIN\Administrators` sahibiyle oluşur; ortadaki satır sahibi kendi hesabına çevirir, son satır eskisine döndürür. Yönetici grubunu SID ile vermek gerekirse `*S-1-5-32-544` kullanılır.

> [!CAUTION]
> `sudo chown -R ali /` ya da `/usr` gibi bir satır, alttaki bütün dosyaların sahibini değiştirir. `sudo` ve SSH bozulur, eski sahiplerin toplu listesi olmadığı için geri dönüş çoğu zaman yedek ya da yeniden kurulumdur. `takeown /r` de `C:\Windows` üzerinde aynı zararı verir. Özyinelemeli komutu yalnız kendi klasöründe ve tam yolla çalıştır.

## Uygulama

### 1. Bir dosyayı salt okunur yap, sonra geri al

İkinci yazma denemesi izin hatası vermeli. Beklenen sonuç budur.

**CMD**

```bat
if not exist "%TEMP%\ders11" mkdir "%TEMP%\ders11"
cd /d "%TEMP%\ders11"
echo merhaba > not.txt
icacls not.txt /inheritance:r /grant:r "%USERNAME%:(R)"
echo ikinci >> not.txt
icacls not.txt /reset
echo ikinci >> not.txt
type not.txt
cd /d "%TEMP%" && rmdir /s /q "%TEMP%\ders11"
```

**PowerShell**

```powershell
$d = Join-Path $env:TEMP 'ders11'
New-Item -ItemType Directory $d | Out-Null
Set-Content "$d\not.txt" 'merhaba'
icacls "$d\not.txt" /inheritance:r /grant:r "$($env:USERNAME):(R)"
try { Add-Content "$d\not.txt" 'ikinci' -ErrorAction Stop } catch { "Beklenen hata: $($_.Exception.Message)" }
icacls "$d\not.txt" /reset
Add-Content "$d\not.txt" 'ikinci'
Get-Content "$d\not.txt"
Remove-Item $d -Recurse
```

**Bash**

```bash
d="$(mktemp -d)"
echo merhaba > "$d/not.txt"
chmod 400 "$d/not.txt"
ls -l "$d/not.txt"
echo ikinci >> "$d/not.txt" || echo "Beklenen hata"
chmod 600 "$d/not.txt"
echo ikinci >> "$d/not.txt"
cat "$d/not.txt"
rm -r "$d"
```

`/inheritance:r` devralınan izinleri kaldırır, `/reset` hepsini üst klasörden yeniden alır. PowerShell'de `| Out-Null` komutun ekrana yazacağı sonucu atar.

### 2. Yönetici hesaplarını listele

Bu bloklar yalnızca okur.

**CMD**

```bat
powershell -NoProfile -Command "(Get-LocalGroup -SID S-1-5-32-544).Name"
net localgroup Administrators
```

İlk satır farklı bir ad yazarsa ikinci satırda o adı kullan.

**PowerShell**

```powershell
Get-LocalGroupMember -SID S-1-5-32-544 | Select-Object Name, ObjectClass, PrincipalSource
Get-LocalUser | Where-Object Enabled | Select-Object Name, LastLogon
```

**Bash**

```bash
getent group sudo wheel | cut -d: -f1,4
awk -F: '$3 == 0 { print $1 }' /etc/passwd
```

Bu dosyalarda alanlar `:` ile ayrılır. `cut -d: -f1,4` birinci ve dördüncü alanı, yani grup adını ve üyeleri alır. `awk -F: '$3 == 0 { print $1 }'` üçüncü alanı 0 olan satırın ilk alanını yazar, ayrıntısı 27. derste. Ubuntu ve Debian `sudo`, Fedora `wheel` grubunu kullanır. İkinci satır kimliği 0 olan, yani root yetkili hesapları bulur. Normalde yalnız `root` görünür. `/etc/sudoers` dosyası ve `/etc/sudoers.d` klasörü başka hesaplara da yetki verebilir.

Listedeki her hesabı tanıyor musun? Tanımadığını hemen silme. Önce ne zaman açıldığını ve hangi programın kullandığını araştır.

## Hız kazandıran kullanım

- `icacls . /save izinler.txt /t` klasörün izinlerini değişiklikten önce yedekler. Aynı klasörde `icacls . /restore izinler.txt` geri yükler, bunun için yönetici terminali gerekir.
- `find ~ -type f -perm -o+w` herkesin yazabildiği dosyalarını bulur.

## Sık karşılaşılan sorunlar

- **`Get-LocalGroupMember` hata veriyor:** Grupta silinmiş bir hesabın kaydı kalmış olabilir. `net localgroup` ile listele.
- **"Erişim reddedildi" yazıyor:** Önce izni oku. Doğrudan yönetici olmaya ya da `sudo` yazmaya geçme.
- **`sudo` ile açtığım dosyayı kaydedemiyorum:** Sahibi `root` olmuştur. `ls -l` ile bak, yalnız o dosyayı `sudo chown "$USER" dosya` ile geri al.
- **`chmod 777` sorunu çözdü:** Dosyayı herkese açtın, eksik olan tek izni bulup yalnız onu ver.
- **WSL'de `/mnt/c` altında `chmod` etkisiz:** Windows dosyalarında Linux izinleri varsayılan olarak saklanmaz. Denemeyi ev klasöründe yap.

## Kendini dene

1. `rwxr-x---` iznini sayıya çevir, sonra bir deneme dosyasında `stat -c %a` ile doğrula.
2. Belgeler klasöründe hangi grupların okuma izni olduğunu bul.
3. Yönetici grubunda olup devre dışı duran bir hesap var mı, bul.
4. Ev klasöründe sahibi sen olmayan dosyaları listele: `find ~ ! -user "$USER"`. Çıkan varsa nasıl oluşmuş olabilir?

## Betik görevin

- **Görev:** Yönetici yetkisi olan hesapları raporla.
- **Dosya:** `scripts/security/admin-report.ps1` ve `.sh`
- **Gereksinimler:** Yalnız okusun, hiçbir hesabı değiştirmesin. Hesap adını, türünü ve etkin olup olmadığını yazsın. Windows'ta grubu SID ile bulsun. Liste alınamazsa hata mesajı yazıp 1 koduyla çıksın.
- **Bitti sayılması için:**
  - Çıktı, elle aldığın listeyle aynı.
  - Grup adı betikte yazılı değil.
  - Yükseltilmemiş terminalde anlaşılır sonuç ya da hata veriyor.

<details>
<summary>İpuçları</summary>

1. Önce grubu bul, sonra üyelerini, en son her üyenin durumunu al.
2. PowerShell: `Get-LocalGroupMember`, `Get-LocalUser`, `[pscustomobject]`. Sonuncusu kendi alanlarınla bir satır oluşturur: `[pscustomobject]@{ Ad = 'ali'; Tur = 'User' }`. Microsoft hesapları ve etki alanı hesapları için yerel kullanıcı kaydını adla değil SID ile eşleştir.
3. Bash: `getent`, `cut`, `tr`, `sort -u`. Kilitli hesap için `passwd -S` komutuna bak, root yetkisi ister.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [admin-report](../../scripts/security/admin-report.md).

---

- **Önceki:** [Fonksiyon, parametre ve hata yönetimi](../1-basics/10-fonksiyon-hata.md)
- **Sonraki:** [Süreçler ve servisler](12-surec-servis.md)
- **Hızlı rehber:** [Süreç ve servis](../../reference/processes.md)
- **Tüm konular:** [Harita](../../MAP.md)
