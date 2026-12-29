---
tags: [betik]
---

# service-status

Bir ya da daha çok web adresinin ayakta olup olmadığını, durum kodunu ve yanıt süresini tek tabloda gösterir.

**Kaynak:** [PowerShell](service-status.ps1) · [Bash](service-status.sh)

**Windows**

```powershell
.\service-status.ps1 example.com https://github.com
.\service-status.ps1 example.com -TimeoutSec 5
.\service-status.ps1 example.com -Json
```

**Linux**

```bash
./service-status.sh example.com https://github.com
./service-status.sh --timeout 5 example.com
./service-status.sh --json example.com
```

**Örnek çıktı**

```text
   Ok Status TimeMs Error Url
   -- ------ ------ ----- ---
 True    200    266       https://example.com
False    404    458       https://github.com/yok404
False           128 dns   https://yok.invalid

1 of 3 addresses are up.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| adresler | adresler | Boşlukla ayrılmış bir ya da daha çok adres. `https://` yazmasan da olur |
| `-TimeoutSec N` | `--timeout N` | Her adres için saniye sınırı, 1-300 (varsayılan: 10) |
| `-Json` | `--json` | Sonucu JSON olarak verir |
| `Get-Help .\service-status.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows:** `[{"Ok":true,"Status":200,"TimeMs":266,"Error":null,"Url":"https://example.com"}]`
- **Linux:** `[{"ok":true,"status":200,"time_ms":266,"error":null,"url":"https://example.com"}]`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Bütün adresler 2xx ya da 3xx yanıt verdi |
| `1` | En az bir adres başarısız |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Standart kullanıcı. Linux sürümü `curl` ister.
- **Risk:** Her adrese bir GET isteği gönderir. Yalnız kendi sitelerini ya da herkese açık sayfaları denetle.

## Bilmen gerekenler

- Hata türleri: `dns` ad çözülemedi, `connect` bağlantı kurulamadı, `timeout` süre doldu, `tls` sertifika ya da şifreleme sorunu.
- En çok 5 yönlendirme izlenir.

---

- **Ders:** [JSON ve web servisleri](../../lessons/4-workflow/28-json-api.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
