---
tags: [betik]
---

# folder-integrity

Bir klasördeki tüm dosyalar için SHA-256 özet listesi (manifest) oluşturur ve daha sonra klasörü bu listeyle karşılaştırarak değişen, eklenen ve silinen dosyaları ayrı ayrı raporlar. Liste dosyası `<sha256>  <göreli-yol>` biçiminde UTF-8 (BOM'suz) ve `/` ayırıcılı yazılır; Windows ile Linux arasında çapraz uyumludur.

**Kaynak:** [PowerShell](folder-integrity.ps1) · [Bash](folder-integrity.sh)

**Windows**

```powershell
.\folder-integrity.ps1 -Path .\belgeler -Manifest ..\belgeler.sha256 -Mode Create
.\folder-integrity.ps1 -Path .\belgeler -Manifest ..\belgeler.sha256 -Mode Verify
.\folder-integrity.ps1 -Path .\belgeler -Manifest ..\belgeler.sha256 -Mode Verify -Json
.\folder-integrity.ps1 -Path .\belgeler -Manifest ..\belgeler.sha256 -Mode Create -Force -DryRun
```

**Linux**

```bash
./folder-integrity.sh --path ./belgeler --manifest ../belgeler.sha256 --create
./folder-integrity.sh --path ./belgeler --manifest ../belgeler.sha256 --verify
./folder-integrity.sh --path ./belgeler --manifest ../belgeler.sha256 --verify --json
./folder-integrity.sh --path ./belgeler --manifest ../belgeler.sha256 --create --force --dry-run
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Path DIR` | `--path DIR` | Özeti alınacak veya doğrulanacak hedef klasör (zorunlu) |
| `-Manifest FILE` | `--manifest FILE` | Özet listesi dosyası; hedef klasörün dışında olmalıdır (zorunlu) |
| `-Mode Create` | `--create` | Klasör için yeni SHA-256 özet listesi oluşturur (PowerShell'de varsayılan) |
| `-Mode Verify` | `--verify` | Klasörü mevcut özet listesiyle karşılaştırır |
| `-Force` | `--force` | Oluşturma kipinde var olan liste dosyasının üstüne yazmaya izin verir |
| `-DryRun, -WhatIf` | `--dry-run` | Dosya yazmadan kaç dosyanın işleneceğini gösterir |
| `-Json` | `--json` | Sonucu sıkıştırılmış JSON olarak verir (`-DryRun`/`-WhatIf` veya `--dry-run` ile birlikte kullanılamaz) |
| `Get-Help .\folder-integrity.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## JSON çıktısı

- **Windows (PowerShell):**
  - Oluşturma: `{"Mode":"Create","Path":"C:\\ornek\\belgeler","Manifest":"C:\\ornek\\belgeler.sha256","FileCount":3}`
  - Doğrulama: `{"Mode":"Verify","Path":"C:\\ornek\\belgeler","Manifest":"C:\\ornek\\belgeler.sha256","Status":"changed","Modified":["rapor örneği.txt"],"Added":["yeni.txt"],"Removed":["silinen.txt"]}` (fark yoksa `"Status":"ok"` ve diziler `[]`).
- **Linux (Bash):**
  - Oluşturma: `{"mode":"create","path":"/ornek/belgeler","manifest":"/ornek/belgeler.sha256","file_count":3}`
  - Doğrulama: `{"mode":"verify","path":"/ornek/belgeler","manifest":"/ornek/belgeler.sha256","status":"changed","modified":["rapor örneği.txt"],"added":["yeni.txt"],"removed":["silinen.txt"]}` (fark yoksa `"status":"ok"` ve diziler `[]`).

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Başarılı (liste oluşturuldu ya da doğrulamada fark bulunmadı) |
| `1` | Doğrulama değişen, eklenen veya silinen dosya buldu (PowerShell'de geçersiz `-Mode` gibi parametre bağlama hataları da `1` döner) |
| `2` | Geçersiz argüman, hedef klasör içinde liste yolu, `-Force`/`--force` olmadan üstüne yazma girişimi, bozuk liste biçimi veya dosya okuma/yazma hatası |
| `127` | Yalnız Linux: `sha256sum` ve `shasum` komutlarının ikisi de bulunamadı |

- **Gereken yetki:** Hedef klasördeki dosyaları okuma ve (oluşturma kipinde) liste dosyasının bulunduğu üst klasöre yazma izni yeterlidir; yönetici yetkisi gerekmez.
- **Risk:** Doğrulama salt okunurdur. Oluşturma yalnız `-Manifest`/`--manifest` dosyasına yazar ve `-Force`/`--force` olmadan var olan listenin üstüne yazmaz. Liste dosyasını hedef klasörün içinde tutmayı reddeder; saldırganın listeyi de değiştirememesi için güvenilir bir kopyayı ayrı ve salt okunur bir ortamda saklayın.

---

- **Ders:** [Dosya doğrulama ve betik güvenliği](../../lessons/2-security/16-dosya-dogrulama.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
