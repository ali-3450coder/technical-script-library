---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 19. Program kurma ve güncelleme

Bu dersin sonunda programları site gezmeden arayacak, kuracak, güncelleyecek ve kurulu listeni dosyaya aktaracaksın.

## Neden önemli?

Programı arama motorundan indirmek yavaştır ve sahte siteye düşme riski taşır. Paket yöneticisi programı bilinen bir kaynaktan alır, dosyayı doğrular ve hepsini tek komutla günceller. Yeni bilgisayar kurarken de listen hazır olur.

## Paket yöneticisi nasıl çalışır?

- **Paket:** Programın dosyaları ile adı, sürümü ve ihtiyaçları.
- **Kaynak (depo):** Paket bilgisinin tutulduğu adres. `winget` için ana kaynağın adı `winget`, Ubuntu için adresler `/etc/apt` altındadır.
- **Kimlik:** Programı tek başına belirten ad. Örnek: `jqlang.jq`

`winget` kurulum dosyasını genelde üreticinin adresinden indirir ve özetini kayıttakiyle karşılaştırır. `apt` ise deponun imzasını denetler. İkisi de "bu programa ihtiyacım var mı, kim yayımlıyor?" sorusunu senin yerine yanıtlamaz.

| İş | CMD ve PowerShell | Debian, Ubuntu | Fedora |
| :--- | :--- | :--- | :--- |
| Ara | `winget search jq` | `apt search jq` | `dnf search jq` |
| Bilgisini oku | `winget show --id jqlang.jq -e` | `apt show jq` | `dnf info jq` |
| Kur | `winget install --id jqlang.jq -e` | `sudo apt install jq` | `sudo dnf install jq` |
| Güncellemeleri listele | `winget upgrade` | `apt list --upgradable` | `dnf check-update` |
| Birini güncelle | `winget upgrade --id jqlang.jq -e` | `sudo apt install --only-upgrade jq` | `sudo dnf upgrade jq` |
| Kaldır | `winget uninstall --id jqlang.jq -e` | `sudo apt remove jq` | `sudo dnf remove jq` |
| Kurulu olanlar | `winget list` | `apt list --installed` | `dnf list --installed` |

`winget` CMD ve PowerShell'de aynıdır. Ubuntu'da `apt` listeyi kendi yenilemez, önce `sudo apt update` gerekir. Bu komut program güncellemez, yalnızca "neler var?" listesini tazeler. `sudo apt upgrade` ise paketleri gerçekten günceller.

## Doğru paketi seçmek

`winget search jq` çıktısından bir bölüm:

```text
Name           Id                                    Version Match
------------------------------------------------------------------------
jq             jqlang.jq                             1.8.2
celq           IvanIsCoding.celq                     0.9.0   Tag: jq
DotNetJq       GtGOpen.DotNetJq                      1.0.0
```

Benzer adlar yan yana gelir. Kurmadan önce `winget show` ile yayıncıyı ve ana sayfayı oku. Sonra kimliği `--id` ve `-e` ile yaz. `-e` tam eşleşme demektir, yanlış programı kurmanı önler.

## Uygulama

### 1. Ara ve incele

Bu bloklar hiçbir şey kurmaz.

**CMD**

```bat
winget search jq --source winget
winget show --id jqlang.jq -e
winget upgrade
```

**PowerShell**

```powershell
winget show --id jqlang.jq -e
Get-Package -ProviderName Programs, msi | Sort-Object Name | Select-Object -First 5 Name, Version
```

`Get-Package` paket yöneticisi dışından kurulanları da gösterir. PowerShell 7'de bu iki sağlayıcı yoktur, Windows PowerShell 5.1 kullan.

**Bash**

```bash
apt-cache policy jq
apt list --upgradable 2>/dev/null | head -5
apt-get --simulate install jq | tail -5
```

`Candidate` satırı kurulacak sürümü, altındaki satırlar kaynağını gösterir. `--simulate` kurulumun provasıdır. `sudo` istemez ve bir şey değiştirmez.

### 2. Kurulu listeni dışa aktar

**CMD**

```bat
cd /d %TEMP%
winget export -o programlar.json
find /c "PackageIdentifier" programlar.json
del programlar.json
```

**PowerShell**

```powershell
$dosya = "$env:TEMP\programlar.csv"
Get-Package -ProviderName Programs, msi | Select-Object Name, Version |
  Export-Csv $dosya -NoTypeInformation -Encoding UTF8
(Import-Csv $dosya).Count
Remove-Item $dosya
```

**Bash**

```bash
d="$(mktemp -d)"
(
  cd "$d"
  apt-mark showmanual > paketler.txt
  wc -l paketler.txt
  head -3 paketler.txt
)
rm -r "$d"
```

`winget export` bazı programlar için "not available from any source" uyarısı verir. Bunlar `winget` deposunda yoktur, listeye girmez. CSV'de hepsi görünür ama oradan otomatik kurulum yapılamaz. Saklamak istediğinde son satırdaki silme komutunu çalıştırma.

### 3. Kur ve kaldır

İstersen küçük bir araçla dene. `jq`, JSON okuyan bir araçtır ve 28. derste işine yarar.

**CMD: kur**

```bat
rem Sistemi değiştirir
winget install --id jqlang.jq -e
winget list --id jqlang.jq -e
```

**CMD: geri al**

```bat
rem Sistemi değiştirir
winget uninstall --id jqlang.jq -e
```

**PowerShell: kur**

```powershell
# Sistemi değiştirir
winget install --id jqlang.jq -e
winget list --id jqlang.jq -e
```

**PowerShell: geri al**

```powershell
# Sistemi değiştirir
winget uninstall --id jqlang.jq -e
```

**Bash: kur**

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt update
sudo apt install jq
jq --version
```

**Bash: geri al**

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt remove jq
```

Listeyi yeni makinede kurmak için `winget import -i programlar.json` veya `xargs -o -a paketler.txt sudo apt install` kullanılır. Önce dosyayı aç ve istemediğin satırları çıkar.

## Hız kazandıran kullanım

- Hepsini güncelle, Windows: `winget upgrade --all`. Önce `winget upgrade` listesini oku, açık programlarını kapat.
- Bir programın sürümünü tut: `winget pin add --id jqlang.jq -e`. Geri almak için `winget pin remove --id jqlang.jq -e`
- Güncellemenin provası, Ubuntu: `apt-get --simulate upgrade | grep '^Inst'`

## Sık karşılaşılan sorunlar

- **`winget` bulunamadı:** Microsoft Store'dan "Uygulama Yükleyicisi" uygulamasını güncelle ve terminali yeniden aç.
- **Kuruldu ama komut tanınmıyor:** Terminal eski `PATH` değerini kullanıyor. Yeni pencere aç.
- **`Could not get lock`:** Başka bir güncelleme sürüyor. Bitmesini bekle, kilit dosyasını silme.
- **`Unable to locate package`:** Önce `sudo apt update`, sonra adı `apt search` ile denetle.
- **Özet (hash) uyuşmuyor:** Dosya değişmiş veya kayıt eskimiş olabilir. Denetimi kapatma, sonra yeniden dene.

## Kendini dene

1. Kullandığın üç programın `winget` kimliğini bul ve yayıncılarını yaz.
2. `apt remove`, `apt purge` ve `apt autoremove` farkını yardım sayfasından öğren.
3. `apt-mark showmanual` ile `apt list --installed` sayıları neden farklı?

## Betik görevin

- **Görev:** Bekleyen güncellemeleri denetleyip raporla, hiçbirini kurma.
- **Dosya:** `scripts/system/update-check.ps1` ve `.sh`
- **Gereksinimler:** Paket yöneticisini kendisi bulur, yoksa hata verir. Güncelleme listesini ve sayısını yazar. JSON seçeneği vardır. Linux'ta paket listesinin en son ne zaman yenilendiğini söyler, `sudo` istemez.
- **Bitti sayılması için:**
  1. Çalıştırmadan önce ve sonra kurulu sürümler aynıdır.
  2. Güncelleme yoksa bunu açıkça yazar.
  3. Çıkış kodları belgelidir. Örnek: 0 güncel, 1 hata, 10 güncelleme var.
  4. Paket yöneticisi bulunamadığında anlaşılır hata verir.

<details>
<summary>İpuçları</summary>

- PowerShell: `Get-Command`, `winget upgrade`. Çıktı metindir ve Windows diline göre değişir, başlık adına güvenme.
- Bash: `command -v`, `apt list --upgradable`, `stat /var/lib/apt/lists`. `apt` komut satırı biçiminin değişebileceğini söyler, `apt-get --simulate` daha kararlıdır.
- `dnf check-update` güncelleme varsa 100 koduyla çıkar. `set -e` kullanıyorsan bunu hata sanma.
- JSON: PowerShell'de `[pscustomobject]` satırlarını `ConvertTo-Json` ile yaz. Bash'te alanları `printf` ile yazabilirsin, örneği `scripts/system/system-health.sh` içinde var.
- Sıra: Yöneticiyi bul, listeyi al, say, biçimlendir, çıkış kodunu ver.

</details>

---

- **Önceki:** [Disk ve depolama](18-disk-depolama.md)
- **Sonraki:** [Ağ teşhisi](20-ag-teshisi.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
