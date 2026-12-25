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
| Web yanıtının başlıkları | `curl -I https://example.com` | `(Invoke-WebRequest https://example.com -UseBasicParsing).Headers` | `curl -I https://example.com` |

## Değiştirme

> [!WARNING]
> Bu komutlar dosyaları veya sistemi değiştirir.

| Ne yapmak istiyorsun? | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| DNS önbelleğini temizle | `ipconfig /flushdns` | `Clear-DnsClientCache` | `sudo resolvectl flush-caches` |
| Dosya indir | `curl -LO https://example.com/a.zip` | `Invoke-WebRequest https://example.com/a.zip -OutFile a.zip` | `curl -LO https://example.com/a.zip` |

Portu programıyla listeleyip onayla kapatmak için hazır betikler: [Windows](../scripts/windows/network/Get-OpenPort.md), [Linux](../scripts/linux/network/open_ports.md).

## Bu konunun dersleri

- [13. Açık portları bulma ve kapatma](../dersler/2-guvenlik/13-acik-portlar.md)
- [14. Güvenlik duvarı](../dersler/2-guvenlik/14-guvenlik-duvari.md)
- [20. Ağ teşhisi](../dersler/3-sistem/20-ag-teshisi.md)
- [23. SSH ile uzak yönetim](../dersler/3-sistem/23-uzak-yonetim.md)
- [28. JSON ve web servisleri](../dersler/4-gelistirici/28-json-api.md)

---

**Diğer rehberler:** [Dosya ve klasör](dosya-ve-klasor.md) · [Metin ve arama](metin-ve-arama.md) · [Süreç ve servis](surec-ve-servis.md) · [Sistem bilgisi](sistem-bilgisi.md) · [Harita](../HARITA.md)
