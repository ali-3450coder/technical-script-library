<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/hero-light.svg">
  <img src="./docs/assets/hero-dark.svg" alt="Technical Script Library: Windows ve Linux için denetlenebilir betikler" width="100%">
</picture>

<p align="center">
  <a href="#hızlı-başlangıç">Hızlı başlangıç</a> &nbsp;&nbsp;&nbsp;
  <a href="#betikler">Betikler</a> &nbsp;&nbsp;&nbsp;
  <a href="#güvenlik">Güvenlik</a> &nbsp;&nbsp;&nbsp;
  <a href="#katkı">Katkı</a>
</p>

Sistem yönetimi için küçük, okunabilir betikler. Her birinin ne yaptığı, hangi parametreleri aldığı ve neyi değiştirdiği açıktır. Hepsi prova modunu destekler: önce dene, çıktıyı incele, sonra çalıştır.

## Hızlı başlangıç

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/terminal-light.svg">
  <img src="./docs/assets/terminal-dark.svg" alt="Linux sağlık betiği önce prova modunda, sonra JSON çıktısıyla çalışıyor" width="100%">
</picture>

```bash
git clone https://github.com/ali-3450coder/technical-script-library.git
cd technical-script-library
```

**Linux**

```bash
./scripts/linux/maintenance/system_health_snapshot.sh --dry-run
./scripts/linux/maintenance/system_health_snapshot.sh --json
```

**Windows** (PowerShell 5.1+)

```powershell
powershell -ep Bypass -File .\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -DryRun
powershell -ep Bypass -File .\scripts\windows\maintenance\Get-SystemHealthSnapshot.ps1 -Json
```

`Bypass` yalnızca o komut için geçerlidir, sistem ayarını değiştirmez.

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/divider-light.svg">
  <img src="./docs/assets/divider-dark.svg" alt="" width="100%">
</picture>

## Betikler

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/code-strip-light.svg">
  <img src="./docs/assets/code-strip-dark.svg" alt="Depodaki Bash ve PowerShell betiklerinden akan kaynak satırları" width="100%">
</picture>

| Betik | Platform | Görev | Parametreler |
| :--- | :--- | :--- | :--- |
| [`system_health_snapshot.sh`](./scripts/linux/maintenance/system_health_snapshot.sh) | Linux | İşletim sistemi ve boş disk alanını raporlar | `--dry-run` `--json` |
| [`Get-SystemHealthSnapshot.ps1`](./scripts/windows/maintenance/Get-SystemHealthSnapshot.ps1) | Windows | İşletim sistemi ve boş disk alanını raporlar | `-DryRun` `-WhatIf` `-Json` |

İki betik de yalnızca okur, sistemde değişiklik yapmaz.

**Sırada:** ağ teşhis araçları, güvenlik denetim raporları ve Python tabanlı geliştirme yardımcıları.

## Güvenlik

- **Önce prova:** Değişiklik yapan her betik prova modunu desteklemek zorundadır.
- **En az yetki:** Yönetici izni gerekiyorsa betiğin başında yazar.
- **Sır yok:** Parola, token ve ortama özel değerler depoya girmez.
- **Otomatik denetim:** Her PR'da Bash ve PowerShell sözdizimi kontrol edilir, Linux betiği çalıştırılır.

Ayrıntılar: [güvenlik](./docs/security.md), [kurulum](./docs/installation.md), [kullanım](./docs/usage.md).

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/divider-light.svg">
  <img src="./docs/assets/divider-dark.svg" alt="" width="100%">
</picture>

## Katkı

1. [`templates/script-template`](./templates/script-template) klasöründeki şablonla başla.
2. Betiği `scripts/<platform>/<kategori>/` altına koy.
3. Amacını, parametrelerini, gereken yetkiyi ve riskini yaz.
4. Prova modunda dene, ardından PR aç.

## Lisans

[MIT](./LICENSE)

<picture>
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/footer-light.svg">
  <img src="./docs/assets/footer-dark.svg" alt="Technical Script Library: Önce dene, incele, sonra çalıştır." width="100%">
</picture>
