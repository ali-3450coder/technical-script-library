<!-- Görseller docs/assets/ altındadır ve kendi içinde animasyonludur.
     Yalnız canlı repo rozetleri shields.io'dan gelir. -->

<div align="center">

<img src="./docs/assets/hero-dawn.svg" alt="Technical Script Library: Windows ve Linux için hazır, güvenli betikler. Yörüngeden gün doğumu." width="100%" />

<p>
  <a href="#hızlı-başlangıç"><b>Hızlı başlangıç</b></a> &nbsp;&nbsp;
  <a href="#betikler"><b>Betikler</b></a> &nbsp;&nbsp;
  <a href="#depo-haritası"><b>Depo haritası</b></a> &nbsp;&nbsp;
  <a href="#güvenlik-kuralları"><b>Güvenlik</b></a> &nbsp;&nbsp;
  <a href="#katkı"><b>Katkı</b></a>
</p>

<p>
  <img src="https://img.shields.io/github/last-commit/ali-3450coder/technical-script-library?style=flat-square&labelColor=3B2A9E&color=F0508C&label=son%20commit" height="20" alt="Son commit" />
  <img src="https://img.shields.io/github/repo-size/ali-3450coder/technical-script-library?style=flat-square&labelColor=3B2A9E&color=FF8A3D&label=boyut" height="20" alt="Depo boyutu" />
  <img src="https://img.shields.io/github/languages/count/ali-3450coder/technical-script-library?style=flat-square&labelColor=3B2A9E&color=1F7BFF&label=dil" height="20" alt="Dil sayısı" />
  <img src="https://img.shields.io/github/stars/ali-3450coder/technical-script-library?style=flat-square&labelColor=3B2A9E&color=FFC46B&label=y%C4%B1ld%C4%B1z" height="20" alt="Yıldız sayısı" />
</p>

</div>

## Neden var?

**Technical Script Library (TSL)**, farklı işletim sistemlerinde ve geliştirme ortamlarında kullanılan teknik komutları, yönetim betiklerini ve otomasyon araçlarını tek bir merkezde toplayan açık kaynaklı bir kütüphanedir.

Amaç yalnızca çalışan script biriktirmek değil: her aracın **ne yaptığını**, **nasıl çalıştığını**, **hangi yetkilere ihtiyaç duyduğunu** ve **hangi riski taşıdığını** belgeleyen sürdürülebilir bir teknik kaynak kurmaktır.

<table>
<tr>
<td width="50%" valign="top">

**Ne sunar?**

- Platforma göre ayrılmış, modüler script ağacı
- Her script için parametre, çıktı ve risk açıklaması
- `--dry-run` / `-WhatIf` ile önce prova, sonra uygulama
- Yeni araçlar için hazır iskelet (`templates/`)
- CI üzerinde otomatik sözdizimi denetimi

</td>
<td width="50%" valign="top">

**Kimler için?**

- Sistem yöneticileri ve destek ekipleri
- DevOps / otomasyon ile ilgilenen geliştiriciler
- Linux + Windows arasında geçiş yapanlar
- Kendi script arşivini düzene sokmak isteyenler

</td>
</tr>
</table>

## Hızlı başlangıç

<img src="./docs/assets/terminal-live.svg" alt="Linux sağlık betiği önce prova modunda, sonra gerçekten çalışıyor" width="100%" />

<sub>Görseldeki sistem değerleri örnektir.</sub>

```console
$ git clone https://github.com/ali-3450coder/technical-script-library.git
$ cd technical-script-library
```

<details open>
<summary><b>Windows (PowerShell 5.1+)</b></summary>

```powershell
# 1) İnternetten indirilen dosyaların kilidini kaldır (gerekirse)
Get-ChildItem -Recurse -Filter *.ps1 | Unblock-File

# 2) Önce prova: sistemde hiçbir değişiklik yapılmaz
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -DryRun

# 3) Gerçek çıktı (tablo veya JSON)
.\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1
.\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -Json
```

</details>

<details>
<summary><b>Linux (bash)</b></summary>

```bash
# 1) Çalıştırma izni
chmod +x scripts/linux/maintenance/system_health_snapshot.sh

# 2) Önce prova
./scripts/linux/maintenance/system_health_snapshot.sh --dry-run

# 3) Gerçek çıktı (metin veya JSON)
./scripts/linux/maintenance/system_health_snapshot.sh
./scripts/linux/maintenance/system_health_snapshot.sh --json
```

</details>

<details>
<summary><b>Beklenen çıktı</b></summary>

```json
{"timestamp":"2026-12-25T18:04:11Z","os":"Linux 6.8.0 x86_64 GNU/Linux","root_free":"184G"}
```

```text
Timestamp : 2026-12-25T18:04:11Z
OS        : Linux 6.8.0 x86_64 GNU/Linux
Root Free : 184G
```

</details>

> [!IMPORTANT]
> Her yeni scripti **önce** `-DryRun` / `--dry-run` ile çalıştır. Yetki yükseltme, güvenlik duvarı ve silme işlemi içeren araçları çalıştırmadan önce [`docs/security.md`](./docs/security.md) dosyasını oku.

## Betikler

<img src="./docs/assets/orbit-map.svg" alt="Windows 1 betik, Linux 1 betik, Şablonlar 1 iskelet, Python yolda" width="100%" />

| ID | Script | Platform | Kategori | Bayraklar | Durum |
| :-- | :--- | :--- | :--- | :--- | :--- |
| `W-001` | [`Get-SystemHealthSnapshot.ps1`](./scripts/windows/maintenance/Get-SystemHealthSnapshot.ps1) | PowerShell | maintenance | `-DryRun` `-Json` `-WhatIf` | **Hazır** |
| `L-001` | [`system_health_snapshot.sh`](./scripts/linux/maintenance/system_health_snapshot.sh) | Bash | maintenance | `--dry-run` `--json` | **Hazır** |
| `T-001` | [`script-template/`](./templates/script-template) | Multi-runtime | template | — | **Hazır** |

**Çıktı sözleşmesi:** her script sistem durumunu **okur**, hiçbir şeyi değiştirmez; `--json` makine tarafından işlenebilir tek satır üretir; hata durumunda sıfırdan farklı çıkış kodu döner (`set -euo pipefail` / `$ErrorActionPreference = 'Stop'`).

## Depo haritası

```text
technical-script-library/
├── scripts/
│   ├── windows/            # PowerShell (.ps1)
│   │   └── maintenance/
│   │       └── Get-SystemHealthSnapshot.ps1
│   ├── linux/              # Bash (.sh)
│   │   └── maintenance/
│   │       └── system_health_snapshot.sh
│   └── cross-platform/     # Python (.py), planlandı
├── templates/
│   └── script-template/    # Yeni script için iskelet + doküman şablonu
├── docs/
│   ├── installation.md     # Gereksinimler
│   ├── usage.md            # Çalıştırma kuralları
│   ├── security.md         # Güvenlik politikası
│   └── assets/             # README görselleri (SVG)
├── tests/                  # Planlandı
└── .github/workflows/
    └── lint.yml            # CI: bash sözdizimi denetimi
```

## Güvenlik kuralları

| # | Kural | Uygulama |
| :-- | :--- | :--- |
| 01 | Sessiz yıkıcı işlem yok | Değişiklik yapan her script `-WhatIf` / `--dry-run` destekler |
| 02 | Önce prova | Prova modu çıkar: `Dry-Run: No system changes performed.` |
| 03 | En az yetki | Yönetici gerektiren adımlar scriptin başında açıkça belirtilir |
| 04 | Sır yok | Parola, token ve ortama özel değer repoya girmez |
| 05 | Sıkı mod | `set -euo pipefail` · `Set-StrictMode -Version Latest` |
| 06 | Denetlenebilir | Her script okunabilir, parametreleri ve çıktısı belgelidir |
| 07 | CI kapısı | Her push ve PR'da `bash -n` ile sözdizimi denetimi |

```mermaid
flowchart LR
    A["Yeni script"] --> B["templates/script-template"]
    B --> C{"Yıkıcı işlem var mı?"}
    C -- "Evet" --> D["--dry-run / -WhatIf<br/>zorunlu"]
    C -- "Hayır" --> E["Salt-okunur<br/>snapshot"]
    D --> F["docs/ içinde<br/>parametre + risk notu"]
    E --> F
    F --> G["CI: bash -n<br/>sözdizimi"]
    G --> H["Review"]
    H --> I(["main"])
    classDef gun fill:#FFC46B,stroke:#FF8A3D,color:#2A1470
    classDef gok fill:#7F73FF,stroke:#4B3BE0,color:#ffffff
    classDef bitis fill:#F0508C,stroke:#FF93B8,color:#ffffff
    class A,B,E,F gok
    class C,D gun
    class G,H gok
    class I bitis
```

## Yol haritası

| Faz | Kapsam | Durum |
| :-- | :--- | :--- |
| `01` | Çekirdek yapı · template · CI lint · maintenance snapshot | **Tamamlandı** |
| `02` | `networking/` — bağlantı testi, DNS ve port teşhis araçları | Planlandı |
| `03` | `security/` — sertleştirme denetimi, izin ve güvenlik duvarı raporu | Planlandı |
| `04` | `cross-platform/` — Python tabanlı git ve geliştirme yardımcıları | Planlandı |
| `05` | `tests/` — her script için otomatik doğrulama + ShellCheck/PSScriptAnalyzer | Planlandı |

## Katkı

```console
$ git checkout -b feat/<platform>-<kategori>-<script-adi>
$ cp -r templates/script-template scripts/<platform>/<kategori>/
$ bash -n scripts/linux/**/*.sh        # göndermeden önce sözdizimi denetimi
$ git commit -m "feat(<platform>): add <script-adi>"
```

**Kabul ölçütleri**

- [x] Template'ten türetilmiş, tek amaca odaklı script
- [x] Prova modu (`--dry-run` / `-WhatIf`) veya salt-okunur davranış
- [x] Parametre, çıktı, gereken yetki ve risk açıklaması
- [x] Türkçe açıklama satırları, İngilizce komut/kimlik adları
- [x] CI sözdizimi denetiminden geçmiş değişiklik

## Lisans

[MIT](./LICENSE) — kullanabilir, değiştirebilir ve dağıtabilirsin. Scriptler **olduğu gibi** sunulur; üretim ortamında çalıştırmadan önce incele ve prova modunda dene.

<div align="center">

<img src="./docs/assets/footer-sunset.svg" alt="Önce dene, sonra çalıştır." width="100%" />

</div>
