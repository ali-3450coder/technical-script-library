<!-- ============================================================
     TECHNICAL SCRIPT LIBRARY — README
     Animasyonlar GitHub üzerinde SVG varlıkları ile çalışır.
     Terminal görselindeki kayıtlar temsilî arayüz metnidir.
     ============================================================ -->

<div align="center">

<img
  src="https://capsule-render.vercel.app/api?type=waving&height=200&color=0:05070D,45:0B1B25,100:00FF9D&text=TECHNICAL%20SCRIPT%20LIBRARY&fontSize=40&fontColor=EAFBF4&fontAlignY=36&animation=twinkling&desc=AUTOMATE%20%20%7C%20%20INSPECT%20%20%7C%20%20CONTROL&descSize=14&descAlignY=56&descColor=9FECCB"
  alt="Technical Script Library"
  width="100%"
/>

<a href="#-quick-start">
  <img
    src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=17&duration=2800&pause=900&color=00FF9D&center=true&vCenter=true&width=820&height=44&lines=SYSTEM+ADMINISTRATION+%2F%2F+AUTOMATION+%2F%2F+NETWORKING;PowerShell+%C2%B7+Bash+%C2%B7+Python+%C2%B7+Batch;G%C3%BCvenli+varsay%C4%B1lanlar.+A%C3%A7%C4%B1k+dok%C3%BCmantasyon.+Kontroll%C3%BC+i%C5%9Flemler."
    alt="System administration, automation, networking"
  />
</a>

<p>
  <img src="https://img.shields.io/badge/STATUS-ACTIVE_BUILD-00FF9D?style=for-the-badge&labelColor=05070D" alt="Status" />
  <img src="https://img.shields.io/badge/MODE-DRY--RUN_FIRST-00B8D9?style=for-the-badge&labelColor=05070D" alt="Dry-run first" />
  <img src="https://img.shields.io/badge/IMPACT-NON--DESTRUCTIVE-7B61FF?style=for-the-badge&labelColor=05070D" alt="Non destructive" />
  <a href="./LICENSE"><img src="https://img.shields.io/badge/LICENSE-MIT-EAFBF4?style=for-the-badge&labelColor=05070D" alt="MIT license" /></a>
</p>

<p>
  <img src="https://img.shields.io/github/last-commit/ali-3450coder/technical-script-library?style=flat-square&labelColor=05070D&color=00FF9D&label=LAST%20COMMIT" alt="Last commit" />
  <img src="https://img.shields.io/github/repo-size/ali-3450coder/technical-script-library?style=flat-square&labelColor=05070D&color=00B8D9&label=SIZE" alt="Repository size" />
  <img src="https://img.shields.io/github/languages/count/ali-3450coder/technical-script-library?style=flat-square&labelColor=05070D&color=7B61FF&label=LANGUAGES" alt="Language count" />
  <img src="https://img.shields.io/github/stars/ali-3450coder/technical-script-library?style=flat-square&labelColor=05070D&color=EAFBF4&label=STARS" alt="Stars" />
</p>

<img src="./docs/assets/hero-terminal.svg" alt="Boot sequence terminal" width="100%" />

<sub><i>Terminal görseli temsilîdir; gerçek çıktı için <a href="#-quick-start">Quick Start</a> bölümündeki komutları çalıştır.</i></sub>

<p>
  <a href="#-system--introduction"><b>INTRO</b></a> ·
  <a href="#-quick-start"><b>QUICK START</b></a> ·
  <a href="#-script-registry"><b>REGISTRY</b></a> ·
  <a href="#-repository-map"><b>MAP</b></a> ·
  <a href="#-safety-contract"><b>SAFETY</b></a> ·
  <a href="#-contributing"><b>CONTRIBUTE</b></a>
</p>

<img src="./docs/assets/divider.svg" alt="" width="100%" />

</div>

## `> SYSTEM // INTRODUCTION`

**Technical Script Library (TSL)**, farklı işletim sistemlerinde ve geliştirme ortamlarında kullanılan teknik komutları, yönetim betiklerini ve otomasyon araçlarını tek bir merkezde toplayan açık kaynaklı bir kütüphanedir.

Amaç yalnızca çalışan script biriktirmek değil: her aracın **ne yaptığını**, **nasıl çalıştığını**, **hangi yetkilere ihtiyaç duyduğunu** ve **hangi riski taşıdığını** belgeleyen sürdürülebilir bir teknik kaynak kurmaktır.

<table>
<tr>
<td width="50%" valign="top">

**▞ Ne sunar**

- Platforma göre ayrılmış, modüler script ağacı
- Her script için parametre, çıktı ve risk açıklaması
- `--dry-run` / `-WhatIf` ile önce prova, sonra uygulama
- Yeni araçlar için hazır iskelet (`templates/`)
- CI üzerinde otomatik sözdizimi denetimi

</td>
<td width="50%" valign="top">

**▞ Kime göre**

- Sistem yöneticileri ve destek ekipleri
- DevOps / otomasyon ile ilgilenen geliştiriciler
- Linux + Windows arasında geçiş yapanlar
- Kendi script arşivini düzene sokmak isteyenler

</td>
</tr>
</table>

<div align="center">
  <img src="https://skillicons.dev/icons?i=powershell,bash,python,linux,windows,git,github,vscode&theme=dark&perline=8" alt="PowerShell, Bash, Python, Linux, Windows, Git, GitHub, VS Code" />
</div>

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> QUICK START`

```console
$ git clone https://github.com/ali-3450coder/technical-script-library.git
$ cd technical-script-library
```

<details open>
<summary><b>⊞ WINDOWS // PowerShell 5.1+</b></summary>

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
<summary><b>🐧 LINUX // bash 5+</b></summary>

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
<summary><b>⌁ Beklenen çıktı</b></summary>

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

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> SCRIPT REGISTRY`

| ID | Script | Platform | Kategori | Bayraklar | Durum |
| :-- | :--- | :--- | :--- | :--- | :--- |
| `W-001` | [`Get-SystemHealthSnapshot.ps1`](./scripts/windows/maintenance/Get-SystemHealthSnapshot.ps1) | ![pwsh](https://img.shields.io/badge/-PowerShell-00B8D9?style=flat-square&labelColor=05070D) | maintenance | `-DryRun` `-Json` `-WhatIf` | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |
| `L-001` | [`system_health_snapshot.sh`](./scripts/linux/maintenance/system_health_snapshot.sh) | ![bash](https://img.shields.io/badge/-Bash-00FF9D?style=flat-square&labelColor=05070D) | maintenance | `--dry-run` `--json` | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |
| `T-001` | [`script-template/`](./templates/script-template) | ![multi](https://img.shields.io/badge/-Multi-7B61FF?style=flat-square&labelColor=05070D) | template | — | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |

**Çıktı sözleşmesi:** her script sistem durumunu **okur**, hiçbir şeyi değiştirmez; `--json` makine tarafından işlenebilir tek satır üretir; hata durumunda sıfırdan farklı çıkış kodu döner (`set -euo pipefail` / `$ErrorActionPreference = 'Stop'`).

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> REPOSITORY MAP`

```text
technical-script-library/
├── scripts/
│   ├── windows/            # PowerShell (.ps1)  → system · maintenance · networking · security · automation
│   │   └── maintenance/
│   │       └── Get-SystemHealthSnapshot.ps1
│   ├── linux/              # Bash (.sh)
│   │   └── maintenance/
│   │       └── system_health_snapshot.sh
│   └── cross-platform/     # Python (.py)       → development · git · utilities
├── templates/
│   └── script-template/    # Yeni script için iskelet + doküman şablonu
├── docs/
│   ├── installation.md     # Gereksinimler
│   ├── usage.md            # Çalıştırma kuralları
│   ├── security.md         # Güvenlik politikası
│   └── assets/             # README animasyon varlıkları (SVG)
├── tests/                  # Doğrulama adımları
└── .github/workflows/
    └── lint.yml            # CI: bash sözdizimi denetimi
```

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> SAFETY CONTRACT`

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
    A["⌁ Yeni script"] --> B["templates/script-template"]
    B --> C{"Yıkıcı işlem var mı?"}
    C -- "Evet" --> D["--dry-run / -WhatIf<br/>zorunlu"]
    C -- "Hayır" --> E["Salt-okunur<br/>snapshot"]
    D --> F["docs/ içinde<br/>parametre + risk notu"]
    E --> F
    F --> G["CI: bash -n<br/>sözdizimi"]
    G --> H["Review"]
    H --> I(["✔ main"])
```

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> ROADMAP`

| Faz | Kapsam | Durum |
| :-- | :--- | :--- |
| `01` | Çekirdek yapı · template · CI lint · maintenance snapshot | ![done](https://img.shields.io/badge/-DONE-00FF9D?style=flat-square&labelColor=05070D) |
| `02` | `networking/` — bağlantı testi, DNS ve port teşhis araçları | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `03` | `security/` — sertleştirme denetimi, izin ve güvenlik duvarı raporu | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `04` | `cross-platform/` — Python tabanlı git ve geliştirme yardımcıları | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `05` | `tests/` — her script için otomatik doğrulama + ShellCheck/PSScriptAnalyzer | ![planned](https://img.shields.io/badge/-PLANNED-7B61FF?style=flat-square&labelColor=05070D) |

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> CONTRIBUTING`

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

<img src="./docs/assets/matrix-strip.svg" alt="" width="100%" />

## `> LICENSE`

[MIT](./LICENSE) — kullanabilir, değiştirebilir ve dağıtabilirsin. Scriptler **olduğu gibi** sunulur; üretim ortamında çalıştırmadan önce incele ve prova modunda dene.

<div align="center">

<strong>「 Understand the system. Automate the work. Stay in control. 」</strong>

<img
  src="https://capsule-render.vercel.app/api?type=waving&section=footer&height=140&color=0:00FF9D,55:0B1B25,100:05070D&text=STAY%20IN%20CONTROL&fontSize=22&fontColor=EAFBF4&fontAlignY=78&animation=twinkling"
  alt=""
  width="100%"
/>

</div>
