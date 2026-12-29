---
tags: [rehber]
---

# Ağ ve port

Bağlantı, DNS, port ve web isteği.

## Bakma ve bulma

Bu komutlar yalnızca bilgi verir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| IP adresim | `ipconfig` | `Get-NetIPAddress -AddressFamily IPv4` | `ip -4 addr` |
| Ağ geçidim | `ipconfig \| findstr /i "gateway geçidi"` | `(Get-NetRoute -DestinationPrefix 0.0.0.0/0).NextHop` | `ip route show default` |
| Makine yanıt veriyor mu? | `ping example.com` | `Test-Connection example.com -Count 4` | `ping -c 4 example.com` |
| Alan adını çöz | `nslookup example.com` | `Resolve-DnsName example.com` | `getent hosts example.com` |
| Bağlantı nerede kopuyor? | `tracert example.com` | `Test-NetConnection example.com -TraceRoute` | `tracepath example.com` |
| Uzak port açık mı? | Yok | `Test-NetConnection example.com -Port 443` | `nc -zv example.com 443` |
| Bende hangi portlar açık? | `netstat -ano \| findstr LISTENING` | `Get-NetTCPConnection -State Listen` | `ss -tlnp` |
| 8080 portunu kim açtı? | `netstat -ano \| findstr :8080` | `Get-Process -Id (Get-NetTCPConnection -LocalPort 8080 -State Listen).OwningProcess` | `sudo ss -tlnp "sport = :8080"` |
| Web yanıtının başlıkları | `curl -I https://example.com` | `(Invoke-WebRequest https://example.com -Method Head -UseBasicParsing).Headers` | `curl -I https://example.com` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| DNS önbelleğini temizle | `ipconfig /flushdns` | `Clear-DnsClientCache` | `sudo resolvectl flush-caches` |
| Dosya indir | `curl -LO https://example.com/a.zip` | `Invoke-WebRequest https://example.com/a.zip -OutFile a.zip` | `curl -LO https://example.com/a.zip` |

Portu programıyla listeleyip onayla kapatmak için hazır betik: [open-ports](../scripts/network/open-ports.md). Bağlantıyı beş katmanda sırayla sınamak için: [net-diagnose](../scripts/network/net-diagnose.md). SSH sunucu ayarlarını ve özel anahtar izinlerini salt okunur denetlemek için: [ssh-audit](../scripts/network/ssh-audit.md).

Bash'te `tracepath` kurulu değilse: `sudo apt install iputils-tracepath`.

Hazır betikler: [service-status](../scripts/network/service-status.md) · [firewall-report](../scripts/security/firewall-report.md) · [open-ports](../scripts/network/open-ports.md) · [net-diagnose](../scripts/network/net-diagnose.md).

## Bu konunun dersleri

- [13. Açık portları bulma ve kapatma](../lessons/2-security/13-acik-portlar.md)
- [14. Güvenlik duvarı](../lessons/2-security/14-guvenlik-duvari.md)
- [20. Ağ teşhisi](../lessons/3-sysadmin/20-ag-teshisi.md)
- [23. SSH ile uzak yönetim](../lessons/3-sysadmin/23-uzak-yonetim.md)
- [28. JSON ve web servisleri](../lessons/4-workflow/28-json-api.md)

---

**Diğer rehberler:** [İhtiyaç kataloğu](needs.md) · [Donanım](hardware.md) · [Git ve GitHub](git.md) · [Terimler sözlüğü](terms.md) · [Betik yazma](scripting.md) · [Dosya ve klasör](files.md) · [Metin ve arama](text.md) · [Süreç ve servis](processes.md) · [Sistem bilgisi](system.md) · [Harita](../MAP.md)
