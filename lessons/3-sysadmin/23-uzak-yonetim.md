---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 23. SSH ile uzak yönetim

Bu dersin sonunda başka bir makineye anahtarla bağlanacak, dosya kopyalayacak, parola girişini kendini dışarıda bırakmadan kapatacak ve bağlantı kopsa da süren oturum açacaksın.

## Neden önemli?

Sunucunun ekranı ve klavyesi çoğu zaman yanında değildir. SSH, uzaktaki terminali şifreli bağlantıyla önüne getirir. İnternete açık bir SSH kapısında parola tahmini sürekli denenir. Anahtar bu yolu kapatır.

> [!WARNING]
> Yalnızca kendi makinene veya yönetme yetkin olan makineye bağlan.

## Anahtar çifti

- **Özel anahtar** (`id_ed25519`): Senin bilgisayarında kalır. Kimseye gönderilmez, depoya konmaz.
- **Açık anahtar** (`id_ed25519.pub`): Sunucuya konur. Paylaşılması sorun değildir.

Sunucu, özel anahtarın sende olduğunu onu görmeden doğrular. Anahtara koyduğun **parola cümlesi** dosya çalınırsa korur. Bunu her bağlantıda yazmamak için `ssh-agent` kullanılır: anahtarı `ssh-add` ile bir kez eklersin, parola cümlesini o hatırlar. Windows'ta bu servis kapalı olabilir, açmak yönetici yetkisi ister. Bu derste gerekmez.

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Bağlan | `ssh ali@192.0.2.10` | `ssh ali@192.0.2.10` | `ssh ali@192.0.2.10` |
| Tek komut çalıştır | `ssh ali@192.0.2.10 uptime` | `ssh ali@192.0.2.10 uptime` | `ssh ali@192.0.2.10 uptime` |
| Dosya gönder | `scp not.txt ali@192.0.2.10:` | `scp not.txt ali@192.0.2.10:` | `scp not.txt ali@192.0.2.10:` |
| Klasör eşitle | Yok | Yok | `rsync -av klasor/ ali@192.0.2.10:klasor/` |
| Windows'tan Windows'a | Yok | `Enter-PSSession SUNUCU` | Yok |

`scp` hedefinin sonundaki `:` şarttır. Unutursan dosya uzağa gitmez, yanında `ali@192.0.2.10` adlı yeni bir dosya oluşur. `Enter-PSSession`, PowerShell 5.1'de SSH değil WinRM kullanır ve karşı tarafta açılmış olmalıdır.

## Uygulama

### 1. Anahtarı geçici klasörde tanı

Bu adım `.ssh` klasörüne dokunmaz. Deneme anahtarı parolasızdır ve sonunda silinir.

**CMD**

```bat
mkdir "%TEMP%\ssh-deneme"
cd /d "%TEMP%\ssh-deneme"
ssh-keygen -q -t ed25519 -N "" -C deneme -f anahtar
dir /b
ssh-keygen -lf anahtar.pub
cd ..
rmdir /s /q ssh-deneme
```

**PowerShell**

```powershell
Set-Location (New-Item -ItemType Directory "$env:TEMP\ssh-deneme")
ssh-keygen -q -t ed25519 -N '""' -C deneme -f anahtar
Get-ChildItem -Name
ssh-keygen -lf anahtar.pub
Set-Location ..
Remove-Item ssh-deneme -Recurse
```

Windows PowerShell 5.1'de boş parola cümlesi için `-N '""'` gerekir; PowerShell 7.3 ve sonrasında doğrudan `-N ''` yazabilirsin.

**Bash**

```bash
d="$(mktemp -d)"
(
  cd "$d"
  ssh-keygen -q -t ed25519 -N '' -C deneme -f anahtar
  ls -l
  ssh-keygen -lf anahtar.pub
)
rm -r "$d"
```

İki dosya görürsün: `anahtar` ve `anahtar.pub`. Son komut anahtarın kısa **parmak izini** yazar. Anahtarları karşılaştırırken buna bakılır.

### 2. Bağlanılacak makineyi hazırla

Aynı bilgisayardaki WSL yeterlidir. Bunları WSL içinde çalıştır:

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt update
sudo apt install openssh-server
sudo systemctl status ssh.socket ssh.service --no-pager
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Son satır sunucunun parmak izidir, not al. Dersin sonunda geri almak için: `sudo apt remove openssh-server`.

### 3. Kalıcı anahtar oluştur ve gönder

PowerShell'de çalıştır. `ali` yerine WSL kullanıcı adını yaz.

```powershell
# Sistemi değiştirir
New-Item -ItemType Directory "$HOME\.ssh" -Force | Out-Null
ssh-keygen -t ed25519 -f "$HOME\.ssh\id_ed25519_deneme"
Get-Content "$HOME\.ssh\id_ed25519_deneme.pub" | ssh ali@localhost "umask 077; mkdir -p ~/.ssh; tr -d '\r' >> ~/.ssh/authorized_keys"
```

Parola cümlesi sorulduğunda boş geçme. İlk bağlantıda SSH sunucunun parmak izini gösterir. 2. adımdakiyle aynıysa `yes` yaz, farklıysa dur.

Linux'tan gönderirken aynı işi `ssh-copy-id -i ~/.ssh/id_ed25519_deneme.pub ali@192.0.2.10` yapar.

### 4. Yapılandırma dosyası

`~/.ssh/config` uzun komutu kısa ada çevirir. Windows'ta yeri `%USERPROFILE%\.ssh\config`, dosyanın uzantısı yoktur:

```text
Host deneme
    HostName localhost
    User ali
    IdentityFile ~/.ssh/id_ed25519_deneme
    IdentitiesOnly yes
```

Artık `ssh deneme` ve `scp not.txt deneme:` yeter. `ssh -G deneme`, bağlanmadan hangi ayarların geçerli olacağını yazar.

## Parola girişini kapatma sırası

Sıra önemlidir. Yanlış sırada uzaktaki sunucuya bir daha giremeyebilirsin.

1. **Birinci oturumu aç ve hiç kapatma.** Bir şey ters giderse geri alma yolun budur. Sunucunun sağlayıcı konsoluna girebildiğini de önceden doğrula.
2. **İkinci terminalde yalnızca anahtarla gir.** Parolaya düşmeyi yasakla:

   `ssh -o PreferredAuthentications=publickey -o PasswordAuthentication=no deneme`

   Bu oturum açılmadıysa **burada dur**. Parolayı kapatma, önce anahtarı düzelt. İçeride `sudo` kullanabildiğini de gör.
3. **Ayarı yaz ve sına.** Birinci oturumda, sunucuda:

   ```bash
   # Yönetici gerekir, sistemi değiştirir
   printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' | sudo tee /etc/ssh/sshd_config.d/00-parola-kapali.conf
   sudo sshd -t && sudo systemctl reload ssh
   sudo sshd -T | grep -Ei '^(passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication)'
   ```

   `sshd -t` hatalı ayarda yeniden yüklemeyi durdurur. `passwordauthentication` ve `kbdinteractiveauthentication` satırları `no`, `pubkeyauthentication` satırı `yes` olmalı. Satırların sırası önemli değil. Aynı ayar birkaç yerde varsa SSH ilk okuduğunu kullanır, dosya adı bu yüzden `00` ile başlar. Fedora'da servisin adı `sshd` olur.
4. **Üçüncü bir terminalde yeniden anahtarla gir.** Açık oturumlar yeni ayarı sınamaz, yeni bağlantı gerekir.
5. **Parolanın reddedildiğini gör:** `ssh -o PubkeyAuthentication=no deneme` komutu `Permission denied` vermeli.
6. **Ancak şimdi birinci oturumu kapat.**

Geri alma, açık kalan oturumda:

```bash
# Yönetici gerekir, sistemi değiştirir
sudo rm /etc/ssh/sshd_config.d/00-parola-kapali.conf
sudo sshd -t && sudo systemctl reload ssh
```

**Denemeyi temizle:** WSL'de `~/.ssh/authorized_keys` içindeki deneme satırını sil, gerekmiyorsa `openssh-server` paketini kaldır. Windows'ta `config` içindeki `Host deneme` bölümünü ve `id_ed25519_deneme` ile `.pub` dosyasını sil. Sunucu kaydını kaldır: `ssh-keygen -R localhost`

## Bağlantı kopunca iş ölmesin: tmux

SSH ile uzakta başlattığın komut o oturuma bağlıdır. Kablosuz ağ bir an koparsa oturum kapanır, yarım kalan yedekleme ya da güncelleme de onunla birlikte sonlanabilir. **tmux**, uzaktaki makinede kendi başına yaşayan bir terminal açar. Sen ona bağlanır ve ayrılırsın, iş orada sürer:

```text
tmux yokken:   sen --SSH--> kabuk --> iş              SSH kopar, iş ölür
tmux varken:   sen --SSH--> tmux istemcisi            SSH kopar, yalnız istemci ölür
                            tmux sunucusu --> kabuk --> iş   (sürer)
```

Uzaktaki Linux'ta kurulu değilse `sudo apt install tmux` ile kurulur (Yönetici gerekir, sistemi değiştirir; geri alma `sudo apt remove tmux`). Windows'ta karşılığı yoktur, WSL içinde çalışır.

| İş | Komut ya da tuş |
| :--- | :--- |
| Adlı oturum aç | `tmux new -s yedek` |
| Ayrıl, iş sürsün | `Ctrl+B`, bırak, sonra `d` |
| Oturumları listele | `tmux ls` |
| Geri dön | `tmux attach -t yedek` |
| Varsa dön, yoksa aç | `tmux new -A -s yedek` |
| Oturumu kapat | İçeride `exit` ya da dışarıda `tmux kill-session -t yedek` |

`Ctrl+B` **önek tuşudur**: tmux'a "sonraki tuş sana" der. İkisine birlikte basma, önce öneki bırak. Önekten sonra `c` yeni pencere, `n` sonraki pencere, `%` yan yana bölme, `[` yukarı kaydırma, `?` bütün tuşlar demektir. Kaydırmadan `q` ile çıkılır.

### Dene: ayrıyken iş sürüyor mu?

Oturumu `-d` ile hiç bağlanmadan başlatırsın. `-L ders23` ayrı bir tmux sunucusu kullanır, açık oturumların etkilenmez. **Tahmin:** İki sayı aynı mı çıkar?

```bash
tmux -L ders23 new-session -d -s is 'for i in $(seq 30); do echo "adım $i"; sleep 1; done'
tmux -L ders23 ls
sleep 2
tmux -L ders23 capture-pane -p -t is | grep -c adım
sleep 3
tmux -L ders23 capture-pane -p -t is | grep -c adım
tmux -L ders23 kill-session -t is
```

<details><summary>Beklenen</summary>

`capture-pane` oturumun ekranını yazar. İkinci sayı ilkinden büyüktür (örneğin 2–3 ardından 5–6): kimse bağlı değilken iş ilerledi. **Farklıysa:** `no server running` görüyorsan iş bitmiş ve oturum kapanmıştır. Oturum, içindeki son program bitince kendiliğinden kapanır.
</details>

Elle denemek için `tmux new -s deneme` aç, `top` çalıştır, `Ctrl+B` ve `d` ile ayrıl, `tmux attach -t deneme` ile dön.

tmux bağlantı kopmasına dayanır, makinenin yeniden başlamasına dayanmaz. Her zaman çalışması gereken işi [servis](../2-security/12-surec-servis.md) ya da [zamanlanmış görev](22-zamanlanmis-gorev.md) yap.

## Hız kazandıran kullanım

- Uzaktaki web arayüzünü yerelde aç: `ssh -L 8080:127.0.0.1:80 deneme`, sonra tarayıcıda `http://127.0.0.1:8080`. Uzakta yeni port açman gerekmez.
- Bağlan ve doğrudan kalıcı oturuma gir: `ssh -t deneme tmux new -A -s ana`. `-t`, tmux'un istediği terminali açar.
- Neden bağlanmadığını gör: `ssh -v deneme`

## Sık karşılaşılan sorunlar

- **`sessions should be nested with care`:** Zaten tmux içindesin. Önce `Ctrl+B` ve `d` ile ayrıl.
- **`Connection refused`:** Makine yanıt veriyor ama SSH çalışmıyor veya port farklı.
- **`Connection timed out`:** Adres yanlış, makine kapalı veya güvenlik duvarı engelliyor. [Ağ teşhisi](20-ag-teshisi.md) adımlarını uygula.
- **`Permission denied (publickey)`:** Kullanıcı adını denetle. Sunucuda `~/.ssh` izni 700, `authorized_keys` izni 600 olmalı.
- **`UNPROTECTED PRIVATE KEY FILE`:** Özel anahtarı başkaları okuyabiliyor. Linux'ta `chmod 600` ver, WSL'de anahtarı `/mnt/c` yerine `~/.ssh` içinde tut.
- **`REMOTE HOST IDENTIFICATION HAS CHANGED`:** Sunucu yeniden kurulmuş veya araya biri girmiş olabilir. Parmak izini başka yoldan doğrulamadan eski kaydı silme.

## Kendini dene

1. `ssh deneme` ile WSL'in boş disk alanını tek satırda öğren.
2. Aynı anahtarı iki bilgisayara kopyalamak yerine neden iki ayrı anahtar oluşturmalısın?
3. tmux içinde uzun bir iş başlat, SSH penceresini çarpıdan kapat, yeniden bağlan ve işi bul.

## Betik görevin

- **Görev:** SSH ayarlarını denetle ve riskli olanları raporla, hiçbirini değiştirme.
- **Dosya:** `scripts/network/ssh-audit.ps1` ve `.sh`
- **Gereksinimler:** Sunucuda parola girişi, root girişi ve anahtar girişi değerlerini okur. İstemcide `.ssh` klasöründeki özel anahtarların izinlerine bakar. Her bulguyu "tamam" veya "uyarı" diye yazar. SSH sunucusu yoksa bunu hata saymaz.
- **Bitti sayılması için:**
  1. Özel anahtarın içeriğini hiçbir zaman ekrana yazmaz.
  2. Yetkisi yetmediğinde sonucu "tamam" değil "denetlenemedi" diye gösterir.
  3. İzni bilerek bozulmuş bir deneme anahtarını yakalar.
  4. Çalıştırmadan sonra hiçbir ayar değişmemiştir.

<details>
<summary>İpuçları</summary>

- Bash: `sudo sshd -T` yalnızca dosyayı değil geçerli ayarları verir. `stat -c %a`, `command -v`, `id -u`.
- PowerShell: `Get-Service sshd`, `Test-Path`, `Get-Acl`, `Get-Content`.
- Deneme anahtarını geçici klasörde oluştur, kendi anahtarının iznini bozma.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [ssh-audit](../../scripts/network/ssh-audit.md).

---

- **Önceki:** [Zamanlanmış görevler](22-zamanlanmis-gorev.md)
- **Sonraki:** [Git temelleri](../4-workflow/24-git-temelleri.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
