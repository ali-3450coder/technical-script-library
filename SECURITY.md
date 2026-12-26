# Güvenlik Politikası

Technical Script Library, [Manifesto](MANIFESTO.md) ilkeleri gereği yalnızca savunma, yönetim ve öğrenme amaçlı içerik üretir. Depodaki betikler ve komut örnekleri yalnızca kendi sistemin veya açıkça yetkili olduğun sistemler içindir.

## Kapsam

Aşağıdaki alanlarda bulunan güvenlik sorunları bu politikanın kapsamındadır:

- `scripts/` altındaki Windows (`.ps1`) ve Linux (`.sh`) betiklerinde komut enjeksiyonu, hatalı alıntılama, yetki yükseltme, yanlış süreç kapatma veya veri kaybı riskleri.
- `.github/workflows/` ve `.github/` denetim araçlarındaki CI/CD güvenlik açıkları.
- `lessons/` veya `reference/` sayfalarında uyarı başlığı (`# Yönetici gerekir`, `# Sistemi değiştirir`) olmadan yıkıcı/tehlikeli etki doğuran komutlar.

## Desteklenen Sürüm

| Dal / Sürüm | Destek Durumu |
| :--- | :--- |
| `main` (güncel) | Destekleniyor |
| Eski commit'ler | Desteklenmiyor |

## Açık Bildirme Yolu

Güvenlik riski taşıyan bir bulguyu herkese açık bir Issue olarak paylaşma. Bunun yerine:

1. GitHub deposundaki **Security → Advisories → Report a vulnerability** akışını kullanarak özel bildirim aç.
2. Bildirime şu bilgileri ekle:
   - Etkilenen dosya ve satır numarası
   - İşletim sistemi ve kabuk sürümü (Windows PowerShell 5.1/7, Bash, CMD)
   - Hatayı en küçük adımla yeniden üreten zararsız örnek
   - Beklenen güvenli davranış ve olası etki

## Yanıt ve Düzeltme Süreci

- Bildirimler en geç **5 iş günü** içinde değerlendirilir.
- Doğrulanan bulgular için düzeltme, ilgili regresyon testi (`tests/test_scripts.py`) ve gerekiyorsa ders/rehber uyarısıyla birlikte yayımlanır.
- Depoda hiçbir zaman parola, API anahtarı, özel SSH anahtarı veya kişisel seri numarası paylaşılmaz.

---

[Harita](MAP.md) · [Manifesto](MANIFESTO.md) · [Katkı](docs/contributing.md)
