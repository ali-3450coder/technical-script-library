---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, sysadmin]
---

# 22. Zamanlanmış görevler

Bu dersin sonunda bir betiği her gün kendiliğinden çalıştıracak, kaydına bakacak ve görevi iz bırakmadan kaldıracaksın.

## Neden önemli?

Her sabah elle çalıştırdığın rapor bir gün unutulur. Zamanlayıcı unutmaz. Ama ekranda kimse yokken çıkan hatayı da kimse görmez, bu yüzden zamanlanmış her görev kayıt bırakmalıdır.

## Üç zamanlayıcı

| | Windows Görev Zamanlayıcı | cron | systemd timer |
| :--- | :--- | :--- | :--- |
| Nerede | Windows | Linux, macOS | systemd kullanan Linux |
| Tanım | `Register-ScheduledTask`, `schtasks` | Tek satır | İki küçük dosya |
| Kaçan görev | `-StartWhenAvailable` ile sonra çalışır | Atlanır | `Persistent=true` ile sonra çalışır |
| Kayıt | Son sonuç kodu, çıktıyı sen yazarsın | Çıktıyı sen yönlendirirsin | `journalctl` |

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Görevleri listele | `schtasks /query` | `Get-ScheduledTask` | `crontab -l` |
| Bir görevin durumu | `schtasks /query /tn SaglikRaporu /v /fo list` | `Get-ScheduledTaskInfo SaglikRaporu` | `systemctl --user list-timers` |
| Şimdi çalıştır | `schtasks /run /tn SaglikRaporu` | `Start-ScheduledTask SaglikRaporu` | `systemctl --user start saglik.service` |
| Kaldır | `schtasks /delete /tn SaglikRaporu` | `Unregister-ScheduledTask SaglikRaporu` | `crontab -e` ile satırı sil |

## Görev neden elle çalışıp zamanında çalışmaz?

1. **Klasör farklıdır.** Görev senin bulunduğun klasörde başlamaz. Betik, program ve kayıt için **tam yol** yaz.
2. **Ortam farklıdır.** cron, `.bashrc` dosyanı okumaz ve kısa bir `PATH` kullanır.
3. **Hesap farklıdır.** Görev hangi hesapla çalışıyorsa onun izinlerini kullanır.
4. **Oturum yoktur.** Windows'ta aşağıdaki görev yalnızca **oturumun açıkken** çalışır, ekran kilitli olabilir. Oturum kapalıyken de çalışması için Görev Zamanlayıcı'da ayrıca seçilmesi ve genelde parola gerekir.

Görevi `SYSTEM` veya `root` ile çalıştırma. Sıradan kullanıcının değiştirebildiği bir betik yüksek yetkiyle çalışırsa, o dosyaya yazabilen herkes bilgisayarı ele geçirebilir. Parolayı da komut satırına yazma.

## Uygulama

17. dersteki sağlık betiğini her gün 09:00'da çalıştıracağız. Blokları depo klasöründe başlat.

### 1. Önce görevin komutunu elle sına

Zamanlayıcıyı kurmadan aynı komutu tam yolla çalıştır. Burada çalışmayan şey görevde de çalışmaz.

**PowerShell**

```powershell
$betik = Join-Path (Get-Location).Path 'scripts\system\system-health.ps1'
$kayit = "$env:TEMP\saglik-deneme.log"
$komut = "& '$betik' -Json | Out-File -Append -Encoding utf8 '$kayit'"
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command $komut
"Çıkış kodu: $LASTEXITCODE"
Get-Content $kayit
Remove-Item $kayit
```

**Bash**

```bash
betik="$PWD/scripts/system/system-health.sh"
env -i HOME="$HOME" PATH=/usr/bin:/bin /bin/sh -c "cd / && /usr/bin/bash '$betik' --json"
```

`env -i` ortamı boşaltır, `cd /` klasörü değiştirir. Böylece cron'un dar ortamını taklit edersin. İki blok da tek satır JSON göstermelidir.

### 2. Windows'ta kur, dene, kaldır

**PowerShell**

```powershell
# Sistemi değiştirir
$betik = (Resolve-Path .\scripts\system\system-health.ps1).Path
$klasor = "$env:LOCALAPPDATA\saglik-kaydi"
New-Item -ItemType Directory $klasor -Force | Out-Null
$komut = "& '$betik' -Json | Out-File -Append -Encoding utf8 '$klasor\saglik.log'"
$eylem = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command `"$komut`""
$zaman = New-ScheduledTaskTrigger -Daily -At 09:00
$ayar = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName SaglikRaporu -Action $eylem -Trigger $zaman -Settings $ayar
Start-ScheduledTask -TaskName SaglikRaporu
Start-Sleep -Seconds 10
Get-ScheduledTaskInfo -TaskName SaglikRaporu | Select-Object LastRunTime, LastTaskResult, NextRunTime
Get-Content "$klasor\saglik.log"
```

`LastTaskResult` 0 ise betik başarıyla bitti. `267009` hâlâ çalışıyor, `267011` henüz hiç çalışmadı demektir. Kayda en az bir satır eklenmiş olmalı.

```powershell
# Sistemi değiştirir (geri alma)
Unregister-ScheduledTask -TaskName SaglikRaporu -Confirm:$false
Remove-Item "$env:LOCALAPPDATA\saglik-kaydi" -Recurse
Get-ScheduledTask | Where-Object TaskName -eq SaglikRaporu
```

Son komut boş dönmelidir.

**CMD:** Aynı iş, sağlık betiği yerine `systeminfo` ile:

```bat
rem Sistemi değiştirir
set "KLASOR=%LOCALAPPDATA%\saglik-cmd"
mkdir "%KLASOR%"
echo systeminfo ^>^> "%KLASOR%\saglik.log"> "%KLASOR%\saglik.cmd"
schtasks /create /tn SaglikRaporuCmd /sc daily /st 09:00 /tr "\"%KLASOR%\saglik.cmd\""
schtasks /run /tn SaglikRaporuCmd
```

Yarım dakika sonra `type "%LOCALAPPDATA%\saglik-cmd\saglik.log"` ile kayda bak, sonra kaldır:

```bat
rem Sistemi değiştirir (geri alma)
schtasks /delete /tn SaglikRaporuCmd /f
rmdir /s /q "%LOCALAPPDATA%\saglik-cmd"
```

### 3. Linux'ta cron ile kur, kaldır

Önce var olan satırlarını yedekle: `crontab -l > ~/cron-yedek.txt`. "no crontab" yazarsa henüz satırın yoktur. Sonra `crontab -e` ile şu satırı ekle, yolu kendi depo yolunla değiştir:

```text
0 9 * * * /usr/bin/bash /home/ali/technical-script-library/scripts/system/system-health.sh --json >> /home/ali/saglik.log 2>&1
```

Beş alan sırayla dakika, saat, ayın günü, ay ve haftanın günüdür. `*` "her" demektir. `2>&1` hataları da kayda yazar. Denemek için saati iki dakika sonrasına ayarla, `~/saglik.log` dosyasına bak.

Geri almak için `crontab -e` ile satırı sil ve `rm ~/saglik.log` çalıştır. **`crontab -r` kullanma**, bütün satırlarını sormadan siler.

### 4. systemd timer seçeneği

Bilgisayar 09:00'da kapalı olabiliyorsa bu yol daha uygundur, kaçan çalışmayı açılınca yapar.

```bash
# Sistemi değiştirir
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/saglik.service <<EOF
[Service]
Type=oneshot
ExecStart=/usr/bin/bash "$PWD/scripts/system/system-health.sh" --json
EOF
cat > ~/.config/systemd/user/saglik.timer <<'EOF'
[Timer]
OnCalendar=*-*-* 09:00:00
Persistent=true
[Install]
WantedBy=timers.target
EOF
```

`<<EOF`, `EOF` satırına kadar yazılanı dosyaya koyar. Tırnaksız yazımda `$PWD` o anki klasörün yoluyla değişir, bu yüzden bloğu depo klasöründe çalıştır. `'EOF'` yazımında hiçbir şey değiştirilmez.

Birim dosyalarını oluşturduktan sonra zamanlayıcıyı etkinleştir, servisi hemen dene ve kaydına bak:

```bash
# Sistemi değiştirir
systemctl --user daemon-reload
systemctl --user enable --now saglik.timer
systemctl --user start saglik.service
journalctl --user -u saglik.service -n 5 --no-pager
```

```bash
# Sistemi değiştirir (geri alma)
systemctl --user disable --now saglik.timer
systemctl --user clean --what=state saglik.timer
rm ~/.config/systemd/user/saglik.service ~/.config/systemd/user/saglik.timer
systemctl --user daemon-reload
```

Kullanıcı zamanlayıcısı normalde oturumun açıkken çalışır. Oturum kapalıyken de çalışması için `sudo loginctl enable-linger "$USER"` gerekir, geri alması `disable-linger` ile yapılır.

## Hız kazandıran kullanım

- Takvim ifadesini kurmadan sına: `systemd-analyze calendar 'Mon *-*-* 09:00:00'`
- Son sonucu 0 olmayan Windows görevleri: `Get-ScheduledTask -TaskPath '\' | Get-ScheduledTaskInfo | Where-Object LastTaskResult -ne 0 | Select-Object TaskName, LastTaskResult`

## Sık karşılaşılan sorunlar

- **`LastTaskResult` 1:** Betik hata verdi. Eylemdeki komutu elle çalıştır.
- **Dizüstünde çalışmıyor:** Windows görevi varsayılan olarak pilde başlatmaz. Yukarıdaki pil ayarlarına bak.
- **cron satırında `%` sorun çıkarıyor:** cron `%` işaretini satır sonu sayar, `\%` yaz.
- **WSL'de görev kaçıyor:** WSL kapalıyken cron da kapalıdır. Windows'un zamanlayıcısını kullan.

## Kendini dene

1. Hafta içi her gün 18:30 için cron satırını yaz.
2. Bilgisayarında `\` klasöründeki görevleri listele. Tanımadığın bir görevin hangi programı çalıştırdığını bul.

## Betik görevin

- **Görev:** Verilen betik için günlük görev kur, durumunu göster ve kaldır.
- **Dosya:** `scripts/system/schedule-task.ps1` ve `.sh`
- **Gereksinimler:** Kurma, durum ve kaldırma ayrı seçeneklerdir. Yolu tam yola çevirir, saat biçimini denetler. Prova modu vardır. Yalnızca kendi eklediği göreve dokunur, aynı adda görev varsa üstüne yazmaz.
- **Bitti sayılması için:**
  1. Prova, görev listesini değiştirmez.
  2. Kurulan görev elle tetiklenince kayda satır ekler.
  3. Kaldırma sonrası görev listede yoktur, diğer görevler aynen durur.
  4. Olmayan betik yolu verilince hiçbir şey kurulmaz.

<details>
<summary>İpuçları</summary>

- PowerShell: `ValidateSet`, `Resolve-Path`, `Get-ScheduledTask`, `Register-ScheduledTask`, `ShouldProcess`.
- Bash: `realpath`, `crontab -l`, `crontab -`, `grep`. Eklediğin satırı tanımak için sonuna sabit bir işaret koymayı düşün.
- `crontab -` bütün tabloyu değiştirir. Önce mevcut tabloyu oku ve yedekle.

</details>

---

- **Önceki:** [Yedekleme ve geri yükleme](21-yedekleme.md)
- **Sonraki:** [SSH ile uzak yönetim](23-uzak-yonetim.md)
- **Hızlı rehber:** [Süreç ve servis](../../reference/processes.md)
- **Tüm konular:** [Harita](../../MAP.md)
