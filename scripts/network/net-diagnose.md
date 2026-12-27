---
tags: [betik]
---

# net-diagnose

Ağ bağlantısını yakından uzağa beş katmanda (arayüz, ağ geçidi, DNS, TCP ve HTTP) sırayla sınar; her adımın sonucunu ve milisaniye süresini yazarak ilk bozulan katmanı bildirir. Salt okunurdur; hiçbir ağ ayarını değiştirmez.

**Kaynak:** [PowerShell](net-diagnose.ps1) · [Bash](net-diagnose.sh)

**Windows**

```powershell
.\net-diagnose.ps1
.\net-diagnose.ps1 -TargetHost yok.invalid -TimeoutSec 3
.\net-diagnose.ps1 -TargetHost 127.0.0.1 -Port 8080 -Scheme http -Json
.\net-diagnose.ps1 -DryRun
```

**Linux**

```bash
./net-diagnose.sh
./net-diagnose.sh --host yok.invalid --timeout 3
./net-diagnose.sh --host 127.0.0.1 --port 8080 --scheme http --json
./net-diagnose.sh --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-TargetHost HOST` | `--host HOST` | Sınanacak alan adı veya IP adresi (varsayılan: `example.com`) |
| `-Port N` | `--port N` | Sınanacak TCP/HTTP portu (`1–65535`, varsayılan: `443`) |
| `-Scheme http\|https` | `--scheme http\|https` | 5. katman HTTP protokolü (`http` veya `https`, varsayılan: `https`) |
| `-TimeoutSec N` | `--timeout N` | Her katman için zaman sınırı, saniye (`1–60`, varsayılan: `5`) |
| `-Json` | `--json` | Tüm teşhis raporunu sıkıştırılmış JSON nesnesi olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `-DryRun, -WhatIf` | `--dry-run` | Ağ sınaması yapmadan prova iletisi basıp çıkar |
| `Get-Help .\net-diagnose.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Beş teşhis katmanı

1. **Interface / interface (1. katman):** Etkin ağ arayüzünde geçerli IPv4/IPv6 adresi ve varsayılan ağ geçidini arar (`169.254.x.x` APIPA adreslerini geçersiz sayar).
2. **Gateway / gateway (2. katman):** Varsayılan ağ geçidine zaman sınırlı ICMP `ping` gönderir. Yanıt gelmezse bunu hata yerine **`warn`** (uyarı) olarak işaretler ve sonraki katmanlara devam eder; ağ geçidi bulunamazsa **`skip`** olarak geçer.
3. **DNS / dns (3. katman):** Hedef adı IP adresine çözer; hedef zaten sayısal IP ise doğrudan **`ok`** sayar.
4. **TCP / tcp (4. katman):** Hedef porta zaman sınırlı TCP bağlantısı dener. Ad birden çok adrese çözülürse sırayla dener, biri yanıt verirse **`ok`** olur. Böylece IPv6 yolu olmayan makine yanlış alarm vermez. DNS başarısızsa **`skip`** olur.
5. **HTTP / http (5. katman):** Hedef adrese zaman sınırlı HTTP/HTTPS `HEAD` isteği gönderir. `1xx–5xx` durum kodu dönmesi web katmanına erişildiğini gösterir (**`ok`**); TLS/bağlantı/zaman aşımı hataları **`fail`** sayılır.

Varsayılan metin çıktısı beş katman satırının ardından tek cümlelik özet ve öneri satırını (`Summary: ...`) yazar.

## JSON çıktısı

- **Windows (PowerShell):** `{"Target":"127.0.0.1","Port":8080,"Scheme":"http","Status":"ok","FailedLayer":null,"Summary":"All 5 layers succeeded; connection is healthy.","Steps":[{"Layer":1,"Name":"Interface","Status":"ok","DurationMs":12,"Detail":"..."}]}`
- **Linux (Bash):** `{"target":"127.0.0.1","port":8080,"scheme":"http","status":"ok","failed_layer":null,"summary":"All 5 layers succeeded; connection is healthy.","steps":[{"layer":1,"name":"interface","status":"ok","duration_ms":8,"detail":"..."}]}`

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Gerekli tüm katmanlar başarılı (ağ geçidi `warn` uyarısı başarıyı bozmaz) |
| `1` | Bir veya daha fazla katman başarısız (ilk bozulan katman raporlanır; PowerShell'de tür uyumsuz parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz hedef adı, aralık dışı port/zaman aşımı, geçersiz protokol veya `-Json` ile `-DryRun`/`-WhatIf` (`--json` ile `--dry-run`) birlikte verildi |

- **Gereken yetki:** Standart kullanıcı. Yönetici veya `sudo` gerekmez.
- **Risk:** Salt okunur; ağ arayüzü, DNS, yönlendirme veya güvenlik duvarı ayarlarında hiçbir değişiklik yapmaz. Her katman zaman sınırlıdır ve takılı kalmaz.

---

- **Ders:** [Ağ teşhisi](../../lessons/3-sysadmin/20-ag-teshisi.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
