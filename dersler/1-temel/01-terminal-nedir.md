---
durum: hazır
tags: [ders, temel]
---

# 01. Terminal nedir, nasıl açılır?

Bu dersin sonunda üç terminali de açabilecek, ilk komutunu çalıştırıp sonucunu okuyabileceksin.

## Terminal ne işe yarar?

Terminal, bilgisayara fareyle değil yazıyla iş yaptırdığın penceredir. Komutu yazarsın, Enter'a basarsın, yanıtı okursun. Aynı işi yüz dosyaya uygulayabilir, komutları kaydedip betiğe dönüştürebilirsin.

Pencere ile komutları yorumlayan program farklı şeylerdir. Yorumlayana **kabuk** (shell) denir. Bu kütüphanede üç kabuk var:

| Kabuk | Nerede | Ne zaman |
| :--- | :--- | :--- |
| CMD | Windows | Basit komutlar ve eski `.bat` dosyaları |
| PowerShell | Windows (Linux ve macOS'a da kurulur) | Windows yönetimi ve yeni betikler |
| Bash | Linux, WSL, Git Bash | Linux, sunucular ve geliştirme |

## Nasıl açılır?

- **CMD:** Başlat menüsüne `cmd` yaz.
- **PowerShell:** Başlat menüsüne `powershell` yaz.
- **Bash:** Linux'ta Terminal uygulamasını aç. Windows'ta WSL veya Git Bash kur.

Hangi kabukta olduğunu satırın başından anlarsın: `C:\>` CMD, `PS C:\>` PowerShell, `$` Bash.

## Uygulama

Kim olduğunu ve tarihi sor. Bu komutlar hiçbir şeyi değiştirmez.

**CMD**

```bat
whoami
echo %DATE%
```

**PowerShell**

```powershell
whoami
Get-Date
```

**Bash**

```bash
whoami
date
```

## Sık karşılaşılan sorunlar

- **Komut bulunamadı:** Yanlış kabukta olabilirsin. Satır başındaki işarete bak.
- **Komut bitmiyor:** `Ctrl + C` çalışan komutu durdurur.
- **Aynı komutu yeniden yazma:** Yukarı ok önceki komutu getirir.

## Kendini dene

1. Üç kabuğu da aç ve `whoami` çalıştır. Çıktılar arasındaki farkı yaz.
2. Bilerek yanlış bir komut yaz. Hata mesajı sana neyi söylüyor?

---

- **Sonraki:** [Klasörlerde yön bulma](02-yon-bulma.md)
- **Hızlı rehber:** [Sistem bilgisi](../../rehber/sistem-bilgisi.md)
- **Tüm konular:** [Harita](../../HARITA.md)
