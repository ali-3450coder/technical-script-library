---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, workflow]
---

# 28. JSON ve web servisleri

Bu dersin sonunda terminalden bir web servisine istek atacak, yanıttan istediğin alanı alacak ve anahtarını açığa çıkarmadan kullanacaksın.

## Neden önemli?

Tarayıcıda her sabah aynı sayfayı açıp tek bir sayıya bakıyorsan bunu bir komut yapabilir. Çoğu servis aynı bilgiyi programların okuyacağı biçimde de verir. Buna API denir.

## İstek ve yanıt

İstekte bir **yöntem** ve bir **adres** vardır:

| Yöntem | Ne yapar? |
| :--- | :--- |
| `GET` | Veri okur, bir şeyi değiştirmez |
| `POST` | Yeni kayıt gönderir |
| `PUT`, `PATCH` | Var olan kaydı değiştirir |
| `DELETE` | Kaydı siler |

Bu derste yalnız `GET` kullanacaksın. Yanıtın ilk bilgisi **durum kodudur**:

| Kod | Anlamı | Ne yapmalı? |
| :--- | :--- | :--- |
| 200 | Başarılı | Yanıtı oku |
| 301, 302 | Adres taşındı | `curl` için `-L` ekle |
| 401 | Kimlik doğrulanmadı | Anahtarı kontrol et |
| 403 | İzin yok ya da sınır doldu | Yetkini ve istek sınırını kontrol et |
| 404 | Bulunamadı | Adresi kontrol et |
| 429 | Çok sık istek | Bekle, isteği seyrelt |
| 500 ve üstü | Sunucuda sorun | Daha sonra dene |

## JSON

JSON, veriyi ad ve değer çiftleriyle yazar. Süslü parantez nesne, köşeli parantez listedir:

```json
{ "ad": "ornek", "yildiz": 12, "etiketler": ["terminal", "ders"] }
```

`yildiz` alanına PowerShell'de `$veri.yildiz`, `jq` ile `.yildiz` diye ulaşırsın. Listenin ilk elemanı `$veri.etiketler[0]` ve `.etiketler[0]` olur.

`jq`, JSON ayıklayan küçük bir programdır ve kurulu olmayabilir. `jq --version` hata verirse Ubuntu'da:

```bash
# Yönetici gerekir, sistemi değiştirir
sudo apt install jq
```

Kaldırmak için `sudo apt remove jq`. PowerShell'de ek kurulum gerekmez.

## Komutlar

| İş | CMD | PowerShell | Bash |
| :--- | :--- | :--- | :--- |
| Yanıtı göster | `curl -s URL` | `Invoke-RestMethod URL` | `curl -s URL` |
| Durum ve başlıklar | `curl -sI URL` | `(Invoke-WebRequest URL -UseBasicParsing).StatusCode` | `curl -sI URL` |
| Bir alanı al | Yok | `(Invoke-RestMethod URL).ad` | `curl -s URL \| jq -r .ad` |
| JSON metnini nesneye çevir | Yok | `Get-Content a.json -Raw \| ConvertFrom-Json` | `jq . a.json` |
| Nesneyi JSON yap | Yok | `$veri \| ConvertTo-Json -Depth 5` | `jq -n --arg ad ornek '{ad: $ad}'` |

`URL` yerine tırnak içinde tam adres yaz. `Invoke-RestMethod` JSON'u kendiliğinden nesneye çevirir.

PowerShell 5.1'de yalın `curl` yazmak gerçek curl'ü değil `Invoke-WebRequest` takma adını çalıştırır. Gerçeği için `curl.exe` yaz.

## Uygulama

GitHub'ın herkese açık servisinden bir deponun bilgisini al. Anahtar gerekmez, ama anahtarsız istek sayısı saatlik olarak sınırlıdır.

**CMD**

CMD JSON'u tanımaz. Durumu görüp satır bazında arama yapabilirsin:

```bat
curl -sI https://api.github.com/repos/git/git | findstr HTTP
curl -s https://api.github.com/repos/git/git | findstr stargazers_count
```

**PowerShell**

```powershell
$url = 'https://api.github.com/repos/git/git'
try {
    $depo = Invoke-RestMethod $url -TimeoutSec 15
    '{0}: {1} yildiz' -f $depo.full_name, $depo.stargazers_count
} catch {
    'Istek basarisiz: ' + $_.Exception.Message
}
```

**Bash**

```bash
url=https://api.github.com/repos/git/git
if ! command -v jq > /dev/null; then
    echo "jq kurulu degil"
elif yanit=$(curl -fsS --max-time 15 "$url"); then
    printf '%s' "$yanit" | jq -r '"\(.full_name): \(.stargazers_count) yildiz"'
else
    echo "Istek basarisiz"
fi
```

Tek satırlık bir özet görmelisin. Sayı zamanla değişir:

```text
git/git: 64930 yildiz
```

`curl -f`, 400 ve üstü kodlarda hata koduyla çıkar. Bunu yazmazsan curl 404 yanıtını da başarı sayar. `-sS` ilerleme çubuğunu gizler, hatayı gösterir. `--max-time` sonsuza kadar beklemeyi önler.

Şimdi adresin sonunu `yok-boyle-bir-depo` yap ve yeniden çalıştır. İki terminalde de 404 bilgisini görmelisin.

## Anahtarı güvenle kullanma

Bazı servisler senden bir anahtar (token) ister. Anahtar parola gibidir.

- Komuta yazma: `curl -H "Authorization: Bearer gercek-anahtar"` satırı geçmiş dosyana kaydolur.
- Betiğe, depoya, adrese (`?key=...`) ya da ekran görüntüsüne koyma.
- Yalnız gereken yetkiyi ver, son kullanma tarihi koy. Sızdıysa hemen iptal et.

Anahtarı gizli sor, ortam değişkeninde tut, iş bitince sil. CMD'de gizli giriş yoktur, bu iş için PowerShell kullan.

**PowerShell**

```powershell
# Anahtarı klavyeden sorar
$gizli = Read-Host 'Anahtar' -AsSecureString
$env:API_ANAHTARI = (New-Object Net.NetworkCredential('', $gizli)).Password
$baslik = @{ Authorization = "Bearer $env:API_ANAHTARI" }
try { (Invoke-RestMethod https://api.github.com/user -Headers $baslik).login }
catch {
    if ($_.Exception.Response) { 'Durum: ' + [int]$_.Exception.Response.StatusCode }
    else { 'Baglanti hatasi: ' + $_.Exception.Message }
}
Remove-Item Env:\API_ANAHTARI
Remove-Variable gizli, baslik
```

**Bash**

```bash
read -rsp 'Anahtar: ' API_ANAHTARI; echo
printf 'header = "Authorization: Bearer %s"\n' "$API_ANAHTARI" |
    curl -sS -o /dev/null -w 'Durum: %{http_code}\n' --config - https://api.github.com/user
unset API_ANAHTARI
```

Denemek için `ornek` yaz. `Durum: 401` görmelisin, çünkü bu geçerli bir anahtar değil. Bash örneğinde başlık curl'e boru hattıyla gider. Komut satırına yazılsaydı aynı makinedeki başka kullanıcılar süreç listesinde görebilirdi.

Ortam değişkeni de kasa değildir: o pencereden başlattığın her program okuyabilir. Kalıcı saklama için parola yöneticisi ya da işletim sisteminin kimlik deposunu kullan.

## Hız kazandıran kullanım

- `jq 'keys' a.json` tanımadığın bir yanıtın alan adlarını listeler. PowerShell karşılığı `$veri | Get-Member -MemberType NoteProperty`.
- `jq -r '.[] | [.ad, .port] | @csv' a.json` nesne listesini CSV yapar.
- `curl -sL -o /dev/null -w '%{http_code} %{time_total}\n' https://example.com` durum kodunu ve süreyi verir.

## Sık karşılaşılan sorunlar

- **`jq: parse error`:** Yanıt JSON değil, çoğunlukla bir HTML hata sayfası. Önce ham yanıta bak.
- **`null` çıkıyor:** Alan adı yanlış ya da büyük küçük harf farklı. `jq keys` ile adı kontrol et.
- **PowerShell 4xx yanıtta duruyor:** `Invoke-RestMethod` bunu hata sayar. `try` ve `catch` içinde kodu oku.
- **Adresteki `&` komutu bölüyor:** Adresi çift tırnağa al.
- **Sertifika hatası:** Denetimi `-k` ile kapatma. Bilgisayarın saatini ve ağdaki vekil sunucuyu kontrol et.

## Kendini dene

1. Aynı yanıttan `open_issues_count` alanını da özet satırına ekle.
2. `https://api.github.com/rate_limit` adresinden kalan istek hakkını bul.
3. Var olmayan bir alanı iste. PowerShell ve `jq` ne gösteriyor, bu durumu betikte nasıl ayırt edersin?

## Betik görevin

- **Görev:** Verilen adreslerin durum kodunu ve yanıt süresini raporla.
- **Dosya:** `scripts/network/service-status.ps1` ve `.sh`
- **Gereksinimler:** Girdi: bir ya da daha çok adres. Çıktı: adres, durum, süre. JSON çıktı seçeneği. Her istekte zaman sınırı. Hepsi başarılıysa 0, biri bile başarısızsa 1 koduyla çık.
- **Bitti sayılması için:**
  1. Çalışan bir adres 200 ve süre gösteriyor.
  2. 404 veren adres raporlanıyor, sonraki adres yine deneniyor.
  3. Olmayan alan adında betik takılmıyor ve çıkış kodu 1.
  4. JSON çıktısı `ConvertFrom-Json` ya da `jq` ile okunuyor.

<details>
<summary>İpuçları</summary>

- PowerShell: `Invoke-WebRequest -UseBasicParsing -TimeoutSec`, `Measure-Command`, `try`, `catch`, `ConvertTo-Json`.
- Bash: `curl -w` ile `%{http_code}` ve `%{time_total}`, `--max-time`. Bağlantı kurulamazsa kod `000` olur.
- Sıra: önce tek adres, sonra döngü, sonra hata sayacı, en son JSON.

</details>

Kendi denemeni tamamladıktan sonra depodaki hazır sürümle karşılaştırabilirsin: [service-status](../../scripts/network/service-status.md).

---

- **Önceki:** [İleri metin işleme](27-metin-isleme.md)
- **Sonraki:** [WSL ile iki dünyayı birleştirme](29-wsl.md)
- **Hızlı rehber:** [Ağ ve port](../../reference/network.md)
- **Tüm konular:** [Harita](../../MAP.md)
