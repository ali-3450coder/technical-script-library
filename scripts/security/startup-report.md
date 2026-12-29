---
tags: [betik]
---

# startup-report

Bilgisayar açılınca ya da oturum açınca kendiliğinden başlayan programları tek listede toplar. Açılış yavaşladığında ilk bakılacak yerdir.

**Kaynak:** [PowerShell](startup-report.ps1) · [Bash](startup-report.sh)

**Windows**

```powershell
.\startup-report.ps1 -Source session
.\startup-report.ps1
.\startup-report.ps1 -Json
```

**Linux**

```bash
./startup-report.sh --source session
./startup-report.sh
./startup-report.sh --json
```

**Örnek çıktı**

```text
Source  Name        Command
------  ----        -------
session qBittorrent C:\Program Files\qBittorrent\qbittorrent.exe
session RiotClient  C:\Riot Games\Riot Client\RiotClientServices.exe --launch-background-mode

2 startup entries.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Source TÜR` | `--source TÜR` | `service` servisler, `session` oturum açılışı, `task` zamanlanmış görevler, `all` hepsi (varsayılan) |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\startup-report.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"Entries":[{"Source":"session","Name":"...","Command":"..."}],"Skipped":[]}`
- **Linux:** `{"entries":[{"source":"session","name":"...","command":"..."}],"skipped":[]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Rapor tamamlandı. Okunamayan kaynak `Skipped` satırıyla bildirilir |
| `1` | Hiçbir kaynak okunamadı |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Standart kullanıcı. Windows'ta bütün görevleri görmek için yönetici gerekir.
- **Risk:** Salt okunur. Komut satırları kişisel klasör adı içerebilir, raporu paylaşmadan önce bak.

## Bilmen gerekenler

- Listede olmak zararlı olmak demek değildir. Tanımadığın programı kapatmadan önce adını araştır.

---

- **Ders:** [Süreçler ve servisler](../../lessons/2-security/12-surec-servis.md)
- **Hızlı rehber:** [Süreç ve servis](../../reference/processes.md)
- **Tüm konular:** [Harita](../../MAP.md)
