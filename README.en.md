<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-en-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/hero-en-light.svg">
  <img src="./assets/hero-en-light.svg" alt="Technical Script Library: Learn the terminal from zero, use it every day" width="100%">
</picture>

<p align="center">
  <a href="#where-to-start">Start here</a> &nbsp;&nbsp;&nbsp;
  <a href="#learning-path">Learning path</a> &nbsp;&nbsp;&nbsp;
  <a href="#quick-reference">Quick reference</a> &nbsp;&nbsp;&nbsp;
  <a href="#scripts">Scripts</a> &nbsp;&nbsp;&nbsp;
  <a href="./MAP.md">Map</a> &nbsp;&nbsp;&nbsp;
  <a href="./README.md">Türkçe</a>
</p>

**What can you do with a terminal?** This library teaches the answer and gives it to you. It covers CMD, PowerShell and Bash from zero with hands-on lessons, a quick reference for daily work, and ready-to-run scripts.

The lessons and reference pages are written in Turkish. Commands, tables and scripts are usable in any language.

## Where to start

| You | Go to |
| :--- | :--- |
| Never opened a terminal | [First lesson](./lessons/1-basics/01-terminal-nedir.md) |
| Forgot a command | [Quick reference](#quick-reference) |
| Need a job done now | [Scripts](#scripts) |
| Want to know the project principles | [Manifesto](./MANIFESTO.md) |

Study guide and setup: [Learning path & level exams](./docs/learning-path.md) · [Installation & Obsidian](./docs/installation.md)

```bash
git clone https://github.com/ali-3450coder/technical-script-library.git
cd technical-script-library
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/divider-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/divider-light.svg">
  <img src="./assets/divider-light.svg" alt="" width="100%">
</picture>

## Learning path

55 lessons in six levels, from opening a terminal to publishing your own tested script. Each lesson shows the same job in all three terminals. Many end with a script task that you write yourself.

| Level | Topics |
| :--- | :--- |
| 1. Basics | Navigation, files, text, pipes, variables, first script, functions |
| 2. Security | Users and permissions, processes, open ports, firewall, logs, file verification |
| 3. System administration | Health, disks, packages, network diagnosis, backup, scheduling, SSH |
| 4. Developer workflow | Git from first commit to recovery, GitHub, profiles, regular expressions, JSON, WSL, testing and CI, PowerShell 7, Zsh, portable sh |
| 5. Hardware | Inventory, bottlenecks, disk health, power, devices, system repair, GPU, local AI, containers |
| 6. Production scripts | Quoting, data structures, object pipelines, command interfaces, robustness, debugging, parallel work, secure scripting, modules, repository management, final project |

The full list is on the [map page](./MAP.md).

## Quick reference

Have a specific problem? Start with **[Find a fix by symptom](./reference/needs.md)**.

- [Files and folders](./reference/files.md)
- [Text and search](./reference/text.md)
- [Processes and services](./reference/processes.md)
- [Network and ports](./reference/network.md)
- [System information](./reference/system.md)
- [Hardware](./reference/hardware.md)
- [Git and GitHub](./reference/git.md)
- [Script syntax](./reference/scripting.md)
- [Glossary (Turkish and English terms)](./reference/terms.md)

## Scripts

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/code-strip-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./assets/code-strip-light.svg">
  <img src="./assets/code-strip-light.svg" alt="" width="100%">
</picture>

| Script | Job | Windows | Linux |
| :--- | :--- | :--- | :--- |
| [admin-report](./scripts/security/admin-report.md) | Report accounts with administrator privileges | [`admin-report.ps1`](./scripts/security/admin-report.ps1) | [`admin-report.sh`](./scripts/security/admin-report.sh) |
| [folder-integrity](./scripts/security/folder-integrity.md) | Create and verify SHA-256 folder integrity manifests | [`folder-integrity.ps1`](./scripts/security/folder-integrity.ps1) | [`folder-integrity.sh`](./scripts/security/folder-integrity.sh) |
| [hardware-report](./scripts/hardware/hardware-report.md) | Generate a shareable, privacy-safe hardware inventory report | [`hardware-report.ps1`](./scripts/hardware/hardware-report.ps1) | [`hardware-report.sh`](./scripts/hardware/hardware-report.sh) |
| [large-files](./scripts/system/large-files.md) | Report the largest files in a directory | [`large-files.ps1`](./scripts/system/large-files.ps1) | [`large-files.sh`](./scripts/system/large-files.sh) |
| [net-diagnose](./scripts/network/net-diagnose.md) | Run a 5-layer network diagnostic and report the first failing layer | [`net-diagnose.ps1`](./scripts/network/net-diagnose.ps1) | [`net-diagnose.sh`](./scripts/network/net-diagnose.sh) |
| [open-ports](./scripts/network/open-ports.md) | Find open ports, close with confirmation | [`open-ports.ps1`](./scripts/network/open-ports.ps1) | [`open-ports.sh`](./scripts/network/open-ports.sh) |
| [ssh-audit](./scripts/network/ssh-audit.md) | Audit SSH server settings and private key permissions (read-only) | [`ssh-audit.ps1`](./scripts/network/ssh-audit.ps1) | [`ssh-audit.sh`](./scripts/network/ssh-audit.sh) |
| [system-health](./scripts/system/system-health.md) | System and free disk space report | [`system-health.ps1`](./scripts/system/system-health.ps1) | [`system-health.sh`](./scripts/system/system-health.sh) |
| [verified-backup](./scripts/system/verified-backup.md) | Create dated directory backups and verify by restoring with SHA-256 | [`verified-backup.ps1`](./scripts/system/verified-backup.ps1) | [`verified-backup.sh`](./scripts/system/verified-backup.sh) |

```powershell
powershell -ep Bypass -File .\scripts\network\open-ports.ps1 -Port 8080 -Close -DryRun
```

```bash
./scripts/network/open-ports.sh --port 8080 --close --dry-run
```

Every script that changes the system has a dry-run mode. Security content is for systems you own or are authorized to manage.

## Contributing & Community

The project welcomes documentation fixes, new lessons, and scripts. Before opening a pull request, read the [contributing guide](./docs/contributing.md), [code of conduct](./CODE_OF_CONDUCT.md), and [security policy](./SECURITY.md), and run the repository checks. For questions on lessons or scripts, use [GitHub Discussions](https://github.com/ali-3450coder/technical-script-library/discussions). Release history: [CHANGELOG](./CHANGELOG.md).

## License

[MIT](./LICENSE)
