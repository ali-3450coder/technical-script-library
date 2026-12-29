---
tags: [betik]
---

# failed-logons

Son saatlerdeki yanlış parola denemelerini zaman, hesap ve kaynak adresiyle listeler, hesaba göre toplar. "Biri girmeye mi çalıştı?" sorusunun yanıtıdır.

**Kaynak:** [PowerShell](failed-logons.ps1) · [Bash](failed-logons.sh)

**Windows** (yönetici olarak açılmış terminalde)

```powershell
.\failed-logons.ps1
.\failed-logons.ps1 -Hours 72
.\failed-logons.ps1 -Json
```

**Linux**

```bash
sudo ./failed-logons.sh
sudo ./failed-logons.sh --hours 72
sudo ./failed-logons.sh --json
```

**Örnek çıktı**

```text
3 failed logons in the last 24 hours.

Count Account
----- -------
    2 ali
    1 root

Time                Account Source   LogonType Program
----                ------- ------   --------- -------
2026-01-02 03:00:00 ali     10.0.0.6 3         unknown
2026-01-02 02:00:00 root    local    3         svchost.exe
2026-01-02 01:00:00 ali     10.0.0.5 3         unknown
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Hours N` | `--hours N` | Kaç saat geriye bakılacağı, 1-8760 (varsayılan: 24) |
| `-Top N` | `--top N` | Ekrana yazılacak en yeni deneme sayısı (varsayılan: 20). Toplamlar hep bütün denemeleri sayar |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\failed-logons.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `{"Hours":24,"Total":1,"Accounts":[{"Count":1,"Account":"ali"}],"Attempts":[{"Time":"...","Account":"ali","Source":"10.0.0.5","LogonType":"3","Program":"unknown"}]}`
- **Linux:** `{"hours":24,"total":1,"accounts":[{"count":1,"account":"ali"}],"attempts":[{"time":"...","account":"ali","source":"10.0.0.5"}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Rapor tamamlandı, kayıt yoksa bunu da söyler |
| `1` | Yetki yetersiz ya da günlük okunamadı |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Yönetici ya da `sudo`. Yetki yoksa "deneme yok" demez, yetki ister.
- **Risk:** Salt okunur. Çıktı hesap adı ve IP adresi içerir, paylaşmadan önce gizle.

## Bilmen gerekenler

- Windows'ta oturum denetimi kapalıysa hiçbir deneme kaydedilmez. Denetimi `auditpol /get /category:*` ile gör.
- `Account` sütununda `unknown` yazıyorsa Windows hesap adını kaydetmemiştir. `Program` sütununa bak: `chrome.exe` gibi yerel bir program, dışarıdan saldırı değil, büyük olasılıkla kendi bilgisayarında yanlış girilen bir paroladır.
- Linux'ta SSH, `sudo`, `su` ve konsol girişleri okunur.

---

- **Ders:** [Günlük kayıtlarını okuma](../../lessons/2-security/15-gunluk-kayitlari.md)
- **Hızlı rehber:** [Sistem bilgisi](../../reference/system.md)
- **Tüm konular:** [Harita](../../MAP.md)
