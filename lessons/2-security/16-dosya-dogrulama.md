---
durum: geliştiriliyor
tags: [ders, security]
---

# 16. Dosya doğrulama ve betik güvenliği

> [!NOTE]
> Bu ders geliştirilme sürecinde. Aşağıda dersin planı var.

**Hedef:** İndirdiğin dosyanın ve betiğin güvenilir olup olmadığını çalıştırmadan önce sınarsın.

## İşlenecek konular

- SHA-256 özeti
- Dijital imza
- İndirileni okumadan çalıştırmama
- Betiklerde sır tutmama

## Komutlar

- **CMD:** `certutil -hashfile`
- **PowerShell:** `Get-FileHash`, `Get-AuthenticodeSignature`
- **Bash:** `sha256sum`

## Uygulama

Bir dosyanın özetini al, dosyayı değiştir ve farkı gözle.

## Üretilecek betik

Klasör bütünlük denetimi.

---

- **Önceki:** [Günlük kayıtlarını okuma](15-gunluk-kayitlari.md)
- **Sonraki:** [Sistem bilgisi ve sağlık](../3-sysadmin/17-sistem-sagligi.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
