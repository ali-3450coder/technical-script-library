---
tags: [betik]
---

# bulk-rename

Bir klasördeki bütün dosya adlarında verdiğin metni yenisiyle değiştirir. Önce eski ve yeni adları yan yana gösterir.

**Kaynak:** [PowerShell](bulk-rename.ps1) · [Bash](bulk-rename.sh)

**Windows**

```powershell
.\bulk-rename.ps1 -Path .\foto -Find IMG_ -Replace tatil-
.\bulk-rename.ps1 -Path .\foto -Find IMG_ -Replace tatil- -Apply
```

**Linux**

```bash
./bulk-rename.sh --path ./foto --find IMG_ --replace tatil-
./bulk-rename.sh --path ./foto --find IMG_ --replace tatil- --apply
```

**Örnek çıktı**

```text
IMG_1.jpg  ->  tatil-1.jpg
IMG_2.jpg  ->  tatil-2.jpg

2 files would be renamed. Preview only, add -Apply to rename.
```

| PowerShell | Bash | Görev |
| :--- | :--- | :--- |
| `-Path KLASÖR` | `--path KLASÖR` | Dosyaların bulunduğu klasör (varsayılan: `.`) |
| `-Find METİN` | `--find METİN` | Aranan metin, büyük küçük harfe duyarlı |
| `-Replace METİN` | `--replace METİN` | Yeni metin. Boş verilirse aranan metin silinir |
| `-Apply` | `--apply` | Onay alıp uygular. Yazmazsan yalnız önizleme yapar |
| `-Yes` | `--yes` | Soruyu atlar |
| `Get-Help .\bulk-rename.ps1` | `-h, --help` | Yardım metnini ve çıkış kodlarını gösterir |

## Çıkış kodları

| Kod | Anlamı |
| :--- | :--- |
| `0` | Tamamlandı, önizlendi ya da eşleşme yok |
| `1` | Ad çakışması (hiçbir dosyaya dokunulmaz) ya da yeniden adlandırma hatası |
| `2` | Geçersiz kullanım: hatalı seçenek ya da olmayan klasör |

- **Gereken yetki:** Klasöre yazma izni.
- **Risk:** Dosya adlarını değiştirir, içeriğe dokunmaz. Geri almak için aynı komutu ters çevirebilirsin, ama yeni metin adlarda önceden de geçiyorsa onlar da değişir.

## Bilmen gerekenler

- Metin olduğu gibi aranır, joker karakter ya da kalıp değildir. Uzantı da adın parçasıdır.
- Alt klasörlere ve gizli dosyalara girmez.

---

- **Ders:** [İleri metin işleme](../../lessons/4-workflow/27-metin-isleme.md)
- **Hızlı rehber:** [Dosya ve klasör](../../reference/files.md)
- **Tüm konular:** [Harita](../../MAP.md)
