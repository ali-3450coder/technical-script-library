# Kurulum

```bash
git clone https://github.com/ali-3450coder/technical-script-library.git
cd technical-script-library
```

## Windows

CMD ve PowerShell 5.1 Windows ile gelir. Betiği yalnızca o çalıştırma için izin vererek başlat:

```powershell
powershell -ep Bypass -File .\scripts\windows\network\Get-OpenPort.ps1
```

`Bypass` sistem ayarını değiştirmez. Betiği çalıştırmadan önce oku.

## Linux ve WSL

Bash yeterlidir. Port betiği `ss` komutunu kullanır, çoğu dağıtımda `iproute2` paketiyle hazır gelir. Windows'ta Bash derslerini izlemek için WSL kur: `wsl --install`.

## Obsidian

1. Obsidian'da **Open folder as vault** seç ve depo klasörünü göster.
2. [Harita](../HARITA.md) sayfasını aç.
3. Grafik görünümünü aç. Dersler, rehberler ve betik kartları Harita'nın çevresinde bağlı görünür.

Bağlantılar standart Markdown'dur, bu yüzden GitHub'da da çalışır. Grafikte renk vermek için `tag:#ders`, `tag:#rehber` ve `tag:#betik` gruplarını ekleyebilirsin.

---

[Harita](../HARITA.md) · [Kullanım](usage.md)
