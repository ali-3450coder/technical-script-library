---
tags: [betik]
---

# ssh-audit

SSH sunucu yapılandırmasını (`PasswordAuthentication`, `PermitRootLogin`, `PubkeyAuthentication`) ve istemci `.ssh` klasöründeki özel anahtar izinlerini salt okunur olarak denetler; riskli ayarları raporlar. Hiçbir ayarı değiştirmez ve hiçbir zaman özel anahtar içeriğini ekrana yazmaz.

**Kaynak:** [PowerShell](ssh-audit.ps1) · [Bash](ssh-audit.sh)

**Windows**

```powershell
.\ssh-audit.ps1
.\ssh-audit.ps1 -Json
.\ssh-audit.ps1 -SshDir C:\Temp\ssh-test -ConfigPath C:\Temp\sshd_config -Json
.\ssh-audit.ps1 -DryRun
```

**Linux**

```bash
./ssh-audit.sh
./ssh-audit.sh --json
./ssh-audit.sh --ssh-dir /tmp/ssh-test --config /tmp/sshd_config --json
./ssh-audit.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-SshDir DIR` | `--ssh-dir DIR` | İncelenecek istemci `.ssh` klasörü (varsayılan: `$HOME\.ssh` / `$HOME/.ssh`) |
| `-ConfigPath FILE` | `--config FILE` | İncelenecek `sshd_config` dosyası (varsayılan: `$env:ProgramData\ssh\sshd_config` / `/etc/ssh/sshd_config`) |
| `-Json` | `--json` | Denetim raporunu sıkıştırılmış JSON nesnesi olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Dosya veya servis okumadan prova iletisi basıp çıkar |
| `Get-Help .\ssh-audit.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Denetlenen kurallar

- **Sunucu (`sshd_config` / `sshd -T`):** OpenSSH'in ilk-eşleşme-geçerlidir kuralına göre (`Match` blokları hariç, `Include` dosyaları dâhil) üç temel ayara bakar:
  - `PasswordAuthentication`: `no` ise `ok`; `yes` veya tanımsızsa (varsayılan `yes`) `warn`.
  - `PermitRootLogin`: `no` ise `ok`; `prohibit-password` veya tanımsızsa `info`; `yes` ise `warn`.
  - `PubkeyAuthentication`: `yes` veya tanımsızsa `ok`; `no` ise `warn`.
  - SSH sunucusu kurulu değilse bu durum hata sayılmaz (`info`). Yapılandırma dosyası veya `Include` dosyası yetki nedeniyle okunamıyorsa sonuç asla `ok` olmaz, `unchecked` (denetlenemedi) olarak bildirilir.
- **İstemci (`.ssh` ve özel anahtarlar):**
  - Windows'ta özel anahtar dosyalarının ACL listesinde mevcut kullanıcı, `NT AUTHORITY\SYSTEM` ve `BUILTIN\Administrators` dışında `Allow` izni (örneğin `Users`, `Everyone`, `Authenticated Users`) varsa `warn` verir.
  - Linux'ta `.ssh` klasörünün ve özel anahtar dosyalarının grup/diğer izin bitleri sıfır değilse (`700` / `600` dışında, örneğin `644`) `warn` verir.
  - Özel anahtarların içeriği asla yazdırılmaz; yalnızca dosya adı veya başlık satırı bellekte denetlenir.

## JSON çıktısı

- **Windows (PowerShell):** `{"Status":"ok","WarnCount":0,"UncheckedCount":0,"Findings":[{"Scope":"Server","Check":"PasswordAuthentication","Status":"ok","Detail":"PasswordAuthentication is disabled (no)."}]}`
- **Linux (Bash):** `{"status":"ok","warn_count":0,"unchecked_count":0,"findings":[{"scope":"server","check":"PasswordAuthentication","status":"ok","detail":"PasswordAuthentication is disabled (no)."}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Uyarı bulunmadı (`info` veya `unchecked` bulguları çıkış kodunu bozmaz) |
| `1` | Bir veya daha fazla güvenlik uyarısı (`warn`) bulundu (PowerShell'de parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman, boş yol değeri veya `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcı yeterlidir. Linux'ta etkin sunucu ayarlarını `sshd -T` ile okumak veya kısıtlı `sshd_config` dosyalarını denetlemek için `sudo` gerekebilir; yetki yetmezse ilgili bulgu `unchecked` olarak bildirilir.
- **Risk:** Tamamen salt okunurdur; hiçbir yapılandırma dosyasını, izin kaydını veya servisi değiştirmez ve özel anahtar içeriğini asla çıktıya yazmaz.

---

- **Ders:** [SSH ile uzak yönetim](../../lessons/3-sysadmin/23-uzak-yonetim.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
