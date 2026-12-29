---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, security]
---

# 14. Güvenlik duvarı

Bu dersin sonunda güvenlik duvarının neye izin verdiğini okuyacak, bir test portu için kural ekleyecek ve kuralı geri alacaksın.

## Neden önemli?

13. derste portu hangi programın açtığını buldun. Güvenlik duvarı da o porta kimin ulaşabileceğini belirler. Program çalışmaya devam ederken dışarıdan erişimi kapatabilirsin.

> [!CAUTION]
> Bilgisayara SSH ya da Uzak Masaüstü ile bağlıysan yanlış bir kural bağlantını keser ve geri dönemeyebilirsin. Bu dersin kural adımlarını yalnız başında oturduğun bilgisayarda uygula.

## Gelen, giden ve profil

- **Gelen kural:** Başka cihazdan sana başlatılan bağlantıyı denetler.
- **Giden kural:** Senin başlattığın bağlantıyı denetler. İzin verilen bağlantının yanıtı için ayrı gelen kural gerekmez.
- **Varsayılan davranış:** Hiçbir kurala uymayan bağlantıya ne olacağını söyler. Windows'ta gelen engellenir, gidene izin verilir.
- **Profil:** Windows'un ağ türü. `Private` güvendiğin ev ağı, `Public` kafe gibi yabancı ağ, `Domain` kurum ağıdır. Kural yalnız kendi profilinde etkilidir.

Windows'ta aynı bağlantıya hem izin hem engel kuralı uyuyorsa engel kazanır. `ufw` ise kuralları sırayla okur, ilk uyan kural geçerlidir.

Linux'ta kuralları çekirdek uygular. `nft` bu kuralları doğrudan yönetir. `ufw`, Ubuntu'da aynı iş için daha kolay bir araçtır.

## Kuralları okuma

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Açık mı? | `netsh advfirewall show allprofiles state` | `Get-NetFirewallProfile -PolicyStore ActiveStore` | `sudo ufw status verbose` |
| Etkin profil | `netsh advfirewall show currentprofile` | `Get-NetConnectionProfile` | Yok |
| Kuralları listele | `netsh advfirewall firewall show rule name=all` | `Get-NetFirewallRule -Enabled True` | `sudo ufw status numbered` |
| Alttaki kurallar | Yok | Yok | `sudo nft list ruleset` |

Önce durumuna bak. Bu bloklar yalnızca okur.

**CMD**

```bat
netsh advfirewall show allprofiles state
```

**PowerShell**

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore |
    Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction
Get-NetFirewallRule -Enabled True -Direction Inbound -Action Allow |
    Select-Object -First 5 DisplayName, Profile
```

İlk komutun beklenen çıktısı:

```text
Name    Enabled DefaultInboundAction DefaultOutboundAction
----    ------- -------------------- ---------------------
Domain     True                Block                 Allow
Private    True                Block                 Allow
Public     True                Block                 Allow
```

**Bash**

```bash
# Yönetici gerekir
sudo ufw status verbose
```

Bu komut da yalnızca okur. `Status: inactive` yazıyorsa ufw kuralları uygulanmıyordur. Kural portu ayrı bir nesnede durur, `Get-NetFirewallRule` çıktısında görünmez. Tek kuralın portu için sonucu `Get-NetFirewallPortFilter` komutuna aktar.

## Uygulama

8080 test portuna izin ver, etkisini gör ve izni kaldır. Python ve aynı ağda ikinci bir cihaz gerekir. Kendi bilgisayarından kendine bağlanmak güvenlik duvarını sınamaz.

### 1. Test sunucusunu aç

Boş bir deneme klasöründe başlat, çünkü sunucu bulunduğu klasörün içeriğini ağa gösterir.

1. `mkdir ders14`, sonra `cd ders14` ile boş klasöre geç.
2. `python -m http.server 8080` çalıştır. Linux'ta `python3` yaz. Windows izin penceresi açarsa **İptal** de. "İzin ver" Python için kalıcı izin kuralı oluşturur, deneme anlamını yitirir. İptal ise engel kuralı oluşturur. Engel izni yendiği için onu kaldır:

   ```powershell
   # Yönetici gerekir, sistemi değiştirir
   Get-NetFirewallRule -DisplayName '*python*' | Where-Object Action -eq 'Block' | Format-List Name, DisplayName, Profile
   # Yalnız az önce oluşan kuralların Name değerini yaz:
   Remove-NetFirewallRule -Name 'KURALIN_NAME_DEĞERİ' -WhatIf
   ```

   Doğru kuralı gördüysen son satırı `-WhatIf` olmadan yeniden çalıştır.
3. İkinci cihazdan `http://192.0.2.10:8080` adresini aç. `192.0.2.10` yerine kendi IP adresini, yani bilgisayarının ağdaki numarasını yaz. Windows'ta `ipconfig` çıktısının IPv4 satırında, Linux'ta `ip -4 addr` çıktısında `inet` yanında yazar. Duvar engelliyorsa sayfa açılmaz.

### 2. Kuralı ekle, hemen altındaki adımla geri al

Kural yalnız TCP 8080 için, yalnız özel ağda ve yalnız yerel ağdaki cihazlara izin verir. Terminali kural kaldırılana kadar kapatma.

**CMD: ekle**

```bat
rem Yönetici gerekir, sistemi değiştirir
netsh advfirewall firewall add rule name="Ders14-Test-8080" dir=in action=allow protocol=TCP localport=8080 profile=private remoteip=localsubnet
```

**CMD: geri al**

```bat
rem Yönetici gerekir, sistemi değiştirir
netsh advfirewall firewall delete rule name="Ders14-Test-8080"
```

**PowerShell: ekle**

```powershell
# Yönetici gerekir, sistemi değiştirir
New-NetFirewallRule -DisplayName 'Ders14-Test-8080' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8080 -Profile Private -RemoteAddress LocalSubnet
```

**PowerShell: geri al**

```powershell
# Yönetici gerekir, sistemi değiştirir
Remove-NetFirewallRule -DisplayName 'Ders14-Test-8080'
```

**Bash: ekle**

```bash
# Yönetici gerekir, sistemi değiştirir
sudo ufw allow from 192.0.2.0/24 to any port 8080 proto tcp comment 'Ders14-Test-8080'
```

**Bash: geri al**

```bash
# Yönetici gerekir, sistemi değiştirir
sudo ufw delete allow from 192.0.2.0/24 to any port 8080 proto tcp
```

`192.0.2.0/24` yerine kendi ağını yaz. `/24`, ilk üç sayısı aynı olan bütün adresler demektir. Kendi ağın `ip route` çıktısında `/` içeren satırın başındadır. ufw kapalıysa kural kaydedilir ama etkisi olmaz. Bu deneme için ufw'yi açma.

### 3. Etkisini doğrula

1. Kural varken ikinci cihazdan sayfayı yenile. Dosya listesi açılmalı.
2. Kuralı geri al, sayfayı yeniden dene. Yeniden engellenmeli.
3. Kuralın kalmadığını `Get-NetFirewallRule -DisplayName 'Ders14-Test-8080'` ya da `sudo ufw status` ile gör. PowerShell'in "bulunamadı" hatası burada doğru sonuçtur.
4. Sunucuyu Ctrl+C ile kapat, boş klasörü sil.

## Engellenenleri görme

Duvar bir bağlantıyı engellediğinde Windows varsayılan olarak bunu yazmaz. Ayar profil başınadır. Yalnız okuyan komut:

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore | Select-Object Name, LogBlocked, LogFileName
```

`LogBlocked` `False` ya da `NotConfigured` ise boş kayıt "engel olmadı" demek değildir. Teşhis için açabilirsin. Önce yukarıdaki değeri not et:

```powershell
# Yönetici gerekir, sistemi değiştirir
Set-NetFirewallProfile -Name Private -LogBlocked True
```

Denemeyi yapıp engellenen bir bağlantı oluşturduktan sonra kayıt dosyasının son satırlarını oku:

```powershell
# Yönetici gerekir (yalnızca okur)
Get-Content "$env:windir\System32\LogFiles\Firewall\pfirewall.log" -Tail 20
```

`DROP` satırında saat, protokol, iki adres ve iki port yazar. **Geri al** (eski değer `False` ya da `NotConfigured` ise not ettiğin değeri yaz):

```powershell
# Yönetici gerekir, sistemi değiştirir
Set-NetFirewallProfile -Name Private -LogBlocked False
```

ufw kaydı belgeye göre `low` düzeyindedir ve kurala uymayan engelleri yazar: `sudo journalctl -k -g 'UFW BLOCK' -n 20`. Hız sınırı vardır, her paket görünmez.

## Kendini dışarıda bırakmama

Uzaktaki bir sunucuda çalışman gerekirse:

- Önce sağlayıcının konsolu gibi ikinci bir giriş yolu hazırla.
- ufw'yi açmadan önce SSH iznini ekle: `sudo ufw allow OpenSSH`. SSH başka portta çalışıyorsa o porta izin ver. Sonra `sudo ufw show added` ile kontrol et.
- Açık oturumunu kapatma, yeni kuralı ikinci bir oturumdan bağlanarak dene.
- Kuralları toplu silme, duvarı kapatıp öyle bırakma. Tek kural değiştir, dene, sonra ötekine geç.

## Hız kazandıran kullanım

- `sudo ufw --dry-run allow 8080/tcp` kuralı eklemeden ne yazılacağını gösterir. PowerShell'de aynı iş için `-WhatIf` ekle.

## Sık karşılaşılan sorunlar

- **Kural var, bağlantı yok:** Ağın `Public` olabilir, kural `Private` için. Deneme uğruna yabancı bir ağı `Private` yapma.
- **İzin kuralı işe yaramıyor:** Windows penceresinde İptal demek Python için engel kuralı oluşturur. `Get-NetFirewallRule -DisplayName '*python*'` çıktısında `Action` alanına bak. Engel izni yener.
- **Sayfa kural eklemeden de açılıyor:** Python'a daha önce izin verilmiş ya da duvar kapalı. Aynı komutla var olan izin kuralını bul.
- **`Get-NetFirewallPortFilter` erişim engellendi diyor:** Bütün filtreleri birden okumak yönetici ister.
- **Docker portu ufw'ye rağmen açık:** Docker kendi kurallarını yazar. Portu `127.0.0.1:8080:80` biçiminde yayımla.
- **`ufw: command not found`:** Dağıtımın başka araç kullanıyor olabilir. Fedora'da `firewall-cmd` komutuna bak.

## Kendini dene

1. `Public` profilinde gelen bağlantıya izin veren kuralları say.
2. 13. derste bulduğun `0.0.0.0` portlarından birini seç. Duvar ona izin veriyor mu?

## Betik görevin

- **Görev:** Gelen bağlantıya izin veren etkin kuralları raporla.
- **Dosya:** `scripts/security/firewall-report.ps1` ve `.sh`
- **Gereksinimler:** Yalnız okusun, kural ekleyip silmesin. Ad, profil, protokol, port ve kaynak adresi yazsın. Yetki yetmezse bunu söyleyip 1 koduyla çıksın. Duvar kapalıysa en başta uyarsın.
- **Bitti sayılması için:**
  - Rapordan seçtiğin bir kural, elle baktığın değerlerle aynı.
  - Her kaynağa açık kurallar ayırt ediliyor.
  - Betik çalıştıktan sonra kural sayısı değişmiyor.

<details>
<summary>İpuçları</summary>

1. Önce duvarın durumunu, sonra kuralları, en son port ve adres ayrıntısını al.
2. PowerShell: `Get-NetFirewallRule`, `Get-NetFirewallPortFilter`, `Get-NetFirewallAddressFilter`. Her kural için ayrı sorgu yavaştır. Filtreleri bir kez okuyup `InstanceID` ile eşleştir.
3. Bash: `id -u`, `command -v`, `ufw status`, yoksa `nft list ruleset`.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [firewall-report](../../scripts/security/firewall-report.md).

---

- **Önceki:** [Açık portları bulma ve kapatma](13-acik-portlar.md)
- **Sonraki:** [Günlük kayıtlarını okuma](15-gunluk-kayitlari.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
