---
durum: hazır
tags: [ders, guvenlik]
---

# 13. Açık portları bulma ve kapatma

Bu dersin sonunda bilgisayarında hangi portların dinlendiğini görecek, portu hangi programın açtığını bulacak ve gerekirse kapatacaksın.

## Açık port ne demek?

Port, bir programın bağlantı beklediği numaralı kapıdır. Dinlenen her port kötü değildir. Asıl soru, onu kimin açtığı ve kimin erişebildiğidir.

Adres sütunu erişimi gösterir:

| Adres | Anlamı |
| :--- | :--- |
| `127.0.0.1`, `::1` | Yalnızca bu bilgisayar erişebilir |
| `0.0.0.0`, `::`, `*` | Ağdaki başka cihazlar da deneyebilir, son sözü güvenlik duvarı söyler |

## Elle bulma

**CMD**

```bat
netstat -ano | findstr LISTENING
tasklist /fi "PID eq 1234"
```

**PowerShell**

```powershell
Get-NetTCPConnection -State Listen | Sort-Object LocalPort
Get-Process -Id 1234
```

**Bash**

```bash
ss -tlnp
ps -p 1234
```

`1234` yerine listede gördüğün PID değerini yaz. Linux'ta başka kullanıcıların süreçlerini görmek için `sudo` gerekir.

## Hazır betikle

Betikler port, adres ve programı tek tabloda gösterir.

**PowerShell** ([kart](../../scripts/windows/network/Get-OpenPort.md))

```powershell
.\scripts\windows\network\Get-OpenPort.ps1
.\scripts\windows\network\Get-OpenPort.ps1 -Port 8080 -Close -DryRun
.\scripts\windows\network\Get-OpenPort.ps1 -Port 8080 -Close
```

**Bash** ([kart](../../scripts/linux/network/open_ports.md))

```bash
./scripts/linux/network/open_ports.sh
./scripts/linux/network/open_ports.sh --port 8080 --close --dry-run
./scripts/linux/network/open_ports.sh --port 8080 --close
```

## Hangi yöntemle kapatmalı?

1. **Programı kendi menüsünden kapat.** En temiz yol budur.
2. **Servisi durdur.** Port bir servise aitse süreci kapatmak yetmez, servis yeniden başlar.
3. **Süreci durdur.** Betiğin yaptığı budur. Kaydedilmemiş veri kaybolabilir.
4. **Güvenlik duvarıyla engelle.** Program çalışmalı ama dışarıdan erişilmemeliyse doğru yol budur.

Betikler `svchost`, `lsass` ve `systemd` gibi sistem süreçlerini kapatmayı reddeder.

## Uygulama

Kendi test portunu aç, bul ve kapat. Python kurulu olmalı.

1. Birinci terminalde `python -m http.server 8080 --bind 127.0.0.1` çalıştır. Linux'ta `python3` yaz.
2. İkinci terminalde betikle 8080 portunu bul.
3. Önce prova ile, sonra gerçekten kapat.
4. Listeye yeniden bakıp portun kapandığını doğrula.

## Kendini dene

1. Dışarıya açık (`0.0.0.0` veya `::`) portlarını listele.
2. Tanımadığın bir program varsa dosyasının yerini bul: PowerShell'de `(Get-Process -Id 1234).Path`, Linux'ta `readlink /proc/1234/exe`.

---

- **Önceki:** [Süreçler ve servisler](12-surec-servis.md)
- **Sonraki:** [Güvenlik duvarı](14-guvenlik-duvari.md)
- **Hızlı rehber:** [Ağ ve port](../../rehber/ag-ve-port.md)
- **Tüm konular:** [Harita](../../HARITA.md)
