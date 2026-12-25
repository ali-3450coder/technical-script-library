<!-- ============================================================
     TECHNICAL SCRIPT LIBRARY â€” README
     Animasyonlar GitHub Ã¼zerinde SVG varlÄ±klarÄ± ile Ã§alÄ±ÅŸÄ±r.
     Terminal gÃ¶rselindeki kayÄ±tlar temsilÃ® arayÃ¼z metnidir.
     ============================================================ -->

<div align="center">

<img
  src="./docs/assets/brand-header.svg"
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

<sub><i>Terminal gÃ¶rseli temsilÃ®dir; gerÃ§ek Ã§Ä±ktÄ± iÃ§in <a href="#-quick-start">Quick Start</a> bÃ¶lÃ¼mÃ¼ndeki komutlarÄ± Ã§alÄ±ÅŸtÄ±r.</i></sub>

<p>
  <a href="#-system--introduction"><b>INTRO</b></a> Â·
  <a href="#-quick-start"><b>QUICK START</b></a> Â·
  <a href="#-script-registry"><b>REGISTRY</b></a> Â·
  <a href="#-repository-map"><b>MAP</b></a> Â·
  <a href="#-safety-contract"><b>SAFETY</b></a> Â·
  <a href="#-contributing"><b>CONTRIBUTE</b></a>
</p>

<img src="./docs/assets/divider.svg" alt="" width="100%" />

</div>

## `> SYSTEM // INTRODUCTION`

**Technical Script Library (TSL)**, farklÄ± iÅŸletim sistemlerinde ve geliÅŸtirme ortamlarÄ±nda kullanÄ±lan teknik komutlarÄ±, yÃ¶netim betiklerini ve otomasyon araÃ§larÄ±nÄ± tek bir merkezde toplayan aÃ§Ä±k kaynaklÄ± bir kÃ¼tÃ¼phanedir.

AmaÃ§ yalnÄ±zca Ã§alÄ±ÅŸan script biriktirmek deÄŸil: her aracÄ±n **ne yaptÄ±ÄŸÄ±nÄ±**, **nasÄ±l Ã§alÄ±ÅŸtÄ±ÄŸÄ±nÄ±**, **hangi yetkilere ihtiyaÃ§ duyduÄŸunu** ve **hangi riski taÅŸÄ±dÄ±ÄŸÄ±nÄ±** belgeleyen sÃ¼rdÃ¼rÃ¼lebilir bir teknik kaynak kurmaktÄ±r.

<table>
<tr>
<td width="50%" valign="top">

**â– Ne sunar**

- Platforma gÃ¶re ayrÄ±lmÄ±ÅŸ, modÃ¼ler script aÄŸacÄ±
- Her script iÃ§in parametre, Ã§Ä±ktÄ± ve risk aÃ§Ä±klamasÄ±
- `--dry-run` / `-WhatIf` ile Ã¶nce prova, sonra uygulama
- Yeni araÃ§lar iÃ§in hazÄ±r iskelet (`templates/`)
- CI Ã¼zerinde otomatik sÃ¶zdizimi denetimi

</td>
<td width="50%" valign="top">

**â– Kime gÃ¶re**

- Sistem yÃ¶neticileri ve destek ekipleri
- DevOps / otomasyon ile ilgilenen geliÅŸtiriciler
- Linux + Windows arasÄ±nda geÃ§iÅŸ yapanlar
- Kendi script arÅŸivini dÃ¼zene sokmak isteyenler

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
<summary><b>âŠ WINDOWS // PowerShell 5.1+</b></summary>

```powershell
# 1) Ä°nternetten indirilen dosyalarÄ±n kilidini kaldÄ±r (gerekirse)
Get-ChildItem -Recurse -Filter *.ps1 | Unblock-File

# 2) Ã–nce prova: sistemde hiÃ§bir deÄŸiÅŸiklik yapÄ±lmaz
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -DryRun

# 3) GerÃ§ek Ã§Ä±ktÄ± (tablo veya JSON)
.\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1
.\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -Json
```

</details>

<details>
<summary><b>ğŸ§ LINUX // bash 5+</b></summary>

```bash
# 1) Ã‡alÄ±ÅŸtÄ±rma izni
chmod +x scripts/linux/maintenance/system_health_snapshot.sh

# 2) Ã–nce prova
./scripts/linux/maintenance/system_health_snapshot.sh --dry-run

# 3) GerÃ§ek Ã§Ä±ktÄ± (metin veya JSON)
./scripts/linux/maintenance/system_health_snapshot.sh
./scripts/linux/maintenance/system_health_snapshot.sh --json
```

</details>

<details>
<summary><b>âŒ Beklenen Ã§Ä±ktÄ±</b></summary>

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
> Her yeni scripti **Ã¶nce** `-DryRun` / `--dry-run` ile Ã§alÄ±ÅŸtÄ±r. Yetki yÃ¼kseltme, gÃ¼venlik duvarÄ± ve silme iÅŸlemi iÃ§eren araÃ§larÄ± Ã§alÄ±ÅŸtÄ±rmadan Ã¶nce [`docs/security.md`](./docs/security.md) dosyasÄ±nÄ± oku.

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> SCRIPT REGISTRY`

| ID | Script | Platform | Kategori | Bayraklar | Durum |
| :-- | :--- | :--- | :--- | :--- | :--- |
| `W-001` | [`Get-SystemHealthSnapshot.ps1`](./scripts/windows/maintenance/Get-SystemHealthSnapshot.ps1) | ![pwsh](https://img.shields.io/badge/-PowerShell-00B8D9?style=flat-square&labelColor=05070D) | maintenance | `-DryRun` `-Json` `-WhatIf` | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |
| `L-001` | [`system_health_snapshot.sh`](./scripts/linux/maintenance/system_health_snapshot.sh) | ![bash](https://img.shields.io/badge/-Bash-00FF9D?style=flat-square&labelColor=05070D) | maintenance | `--dry-run` `--json` | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |
| `T-001` | [`script-template/`](./templates/script-template) | ![multi](https://img.shields.io/badge/-Multi-7B61FF?style=flat-square&labelColor=05070D) | template | â€” | ![ready](https://img.shields.io/badge/-READY-00FF9D?style=flat-square&labelColor=05070D) |

**Ã‡Ä±ktÄ± sÃ¶zleÅŸmesi:** her script sistem durumunu **okur**, hiÃ§bir ÅŸeyi deÄŸiÅŸtirmez; `--json` makine tarafÄ±ndan iÅŸlenebilir tek satÄ±r Ã¼retir; hata durumunda sÄ±fÄ±rdan farklÄ± Ã§Ä±kÄ±ÅŸ kodu dÃ¶ner (`set -euo pipefail` / `$ErrorActionPreference = 'Stop'`).

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> REPOSITORY MAP`

```text
technical-script-library/
â”œâ”€â”€ scripts/
â”‚   â”œâ”€â”€ windows/            # PowerShell (.ps1)  â†’ system Â· maintenance Â· networking Â· security Â· automation
â”‚   â”‚   â””â”€â”€ maintenance/
â”‚   â”‚       â””â”€â”€ Get-SystemHealthSnapshot.ps1
â”‚   â”œâ”€â”€ linux/              # Bash (.sh)
â”‚   â”‚   â””â”€â”€ maintenance/
â”‚   â”‚       â””â”€â”€ system_health_snapshot.sh
â”‚   â””â”€â”€ cross-platform/     # Python (.py)       â†’ development Â· git Â· utilities
â”œâ”€â”€ templates/
â”‚   â””â”€â”€ script-template/    # Yeni script iÃ§in iskelet + dokÃ¼man ÅŸablonu
â”œâ”€â”€ docs/
â”‚   â”œâ”€â”€ installation.md     # Gereksinimler
â”‚   â”œâ”€â”€ usage.md            # Ã‡alÄ±ÅŸtÄ±rma kurallarÄ±
â”‚   â”œâ”€â”€ security.md         # GÃ¼venlik politikasÄ±
â”‚   â””â”€â”€ assets/             # README animasyon varlÄ±klarÄ± (SVG)
â”œâ”€â”€ tests/                  # DoÄŸrulama adÄ±mlarÄ±
â””â”€â”€ .github/workflows/
    â””â”€â”€ lint.yml            # CI: bash sÃ¶zdizimi denetimi
```

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> SAFETY CONTRACT`

| # | Kural | Uygulama |
| :-- | :--- | :--- |
| 01 | Sessiz yÄ±kÄ±cÄ± iÅŸlem yok | DeÄŸiÅŸiklik yapan her script `-WhatIf` / `--dry-run` destekler |
| 02 | Ã–nce prova | Prova modu Ã§Ä±kar: `Dry-Run: No system changes performed.` |
| 03 | En az yetki | YÃ¶netici gerektiren adÄ±mlar scriptin baÅŸÄ±nda aÃ§Ä±kÃ§a belirtilir |
| 04 | SÄ±r yok | Parola, token ve ortama Ã¶zel deÄŸer repoya girmez |
| 05 | SÄ±kÄ± mod | `set -euo pipefail` Â· `Set-StrictMode -Version Latest` |
| 06 | Denetlenebilir | Her script okunabilir, parametreleri ve Ã§Ä±ktÄ±sÄ± belgelidir |
| 07 | CI kapÄ±sÄ± | Her push ve PR'da `bash -n` ile sÃ¶zdizimi denetimi |

```mermaid
flowchart LR
    A["âŒ Yeni script"] --> B["templates/script-template"]
    B --> C{"YÄ±kÄ±cÄ± iÅŸlem var mÄ±?"}
    C -- "Evet" --> D["--dry-run / -WhatIf<br/>zorunlu"]
    C -- "HayÄ±r" --> E["Salt-okunur<br/>snapshot"]
    D --> F["docs/ iÃ§inde<br/>parametre + risk notu"]
    E --> F
    F --> G["CI: bash -n<br/>sÃ¶zdizimi"]
    G --> H["Review"]
    H --> I(["âœ” main"])
```

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> ROADMAP`

| Faz | Kapsam | Durum |
| :-- | :--- | :--- |
| `01` | Ã‡ekirdek yapÄ± Â· template Â· CI lint Â· maintenance snapshot | ![done](https://img.shields.io/badge/-DONE-00FF9D?style=flat-square&labelColor=05070D) |
| `02` | `networking/` â€” baÄŸlantÄ± testi, DNS ve port teÅŸhis araÃ§larÄ± | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `03` | `security/` â€” sertleÅŸtirme denetimi, izin ve gÃ¼venlik duvarÄ± raporu | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `04` | `cross-platform/` â€” Python tabanlÄ± git ve geliÅŸtirme yardÄ±mcÄ±larÄ± | ![planned](https://img.shields.io/badge/-PLANNED-00B8D9?style=flat-square&labelColor=05070D) |
| `05` | `tests/` â€” her script iÃ§in otomatik doÄŸrulama + ShellCheck/PSScriptAnalyzer | ![planned](https://img.shields.io/badge/-PLANNED-7B61FF?style=flat-square&labelColor=05070D) |

<img src="./docs/assets/divider.svg" alt="" width="100%" />

## `> CONTRIBUTING`

```console
$ git checkout -b feat/<platform>-<kategori>-<script-adi>
$ cp -r templates/script-template scripts/<platform>/<kategori>/
$ bash -n scripts/linux/**/*.sh        # gÃ¶ndermeden Ã¶nce sÃ¶zdizimi denetimi
$ git commit -m "feat(<platform>): add <script-adi>"
```

**Kabul Ã¶lÃ§Ã¼tleri**

- [x] Template'ten tÃ¼retilmiÅŸ, tek amaca odaklÄ± script
- [x] Prova modu (`--dry-run` / `-WhatIf`) veya salt-okunur davranÄ±ÅŸ
- [x] Parametre, Ã§Ä±ktÄ±, gereken yetki ve risk aÃ§Ä±klamasÄ±
- [x] TÃ¼rkÃ§e aÃ§Ä±klama satÄ±rlarÄ±, Ä°ngilizce komut/kimlik adlarÄ±
- [x] CI sÃ¶zdizimi denetiminden geÃ§miÅŸ deÄŸiÅŸiklik

<img src="./docs/assets/matrix-strip.svg" alt="" width="100%" />

## `> LICENSE`

[MIT](./LICENSE) â€” kullanabilir, deÄŸiÅŸtirebilir ve daÄŸÄ±tabilirsin. Scriptler **olduÄŸu gibi** sunulur; Ã¼retim ortamÄ±nda Ã§alÄ±ÅŸtÄ±rmadan Ã¶nce incele ve prova modunda dene.

<div align="center">

<strong>ã€Œ Understand the system. Automate the work. Stay in control. ã€</strong>

<img
  src="https://capsule-render.vercel.app/api?type=waving&section=footer&height=140&color=0:00FF9D,55:0B1B25,100:05070D&text=STAY%20IN%20CONTROL&fontSize=22&fontColor=EAFBF4&fontAlignY=78&animation=twinkling"
  alt=""
  width="100%"
/>

</div>
