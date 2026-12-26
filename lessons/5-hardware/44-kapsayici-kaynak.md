---
durum: hazır
guncelleme: 2026-12-26
tags: [ders, hardware]
---

# 44. Kapsayıcılar ve kaynak sınırı

Bu dersin sonunda bir programı kendi küçük ortamında çalıştıracak, belleğini ve işlemcisini sınırlayacak ve betiğini tertemiz bir sistemde sınayacaksın.

## Neden önemli?

Betiğin sende çalışıyor, arkadaşında `jq: command not found` diyor. Çünkü sende aylar önce kurduğun bir araç var ve unutmuşsun. Kapsayıcı, saniyeler içinde boş bir Linux verir. Betiği orada dener, sonra ortamı atarsın.

## İçeride ne oluyor?

Sanal makine sahte bir bilgisayardır, içinde **kendi çekirdeği** olan tam bir sistem açılır. Kapsayıcı (container) ise ana makinede çalışan sıradan bir süreçtir. Çekirdek ortaktır, ama süreç kendi dosyalarını, süreç listesini ve ağını görür.

```text
 Sanal makine                      Kapsayıcı
 [program]   [program]             [program]   [program]
 [çekirdek]  [çekirdek]            [dosyalar]  [dosyalar]
 [  sanal donanım     ]            [  ortak Linux çekirdeği ]
 [  gerçek makine     ]            [  gerçek makine         ]
```

Linux bunu iki özellikle yapar. **Ad alanı** (namespace) sürecin neyi **gördüğünü**, **cgroup** ne kadar kaynak **kullandığını** sınırlar. Docker kurmadan ikisini de WSL'de görebilirsin.

**Ad alanı.** İçeride kaç süreç göreceksin, çekirdek sürümü değişecek mi?

```bash
uname -r
unshare --user --map-root-user --pid --fork --mount-proc sh -c 'uname -r; id -un; ps -e'
```

<details>
<summary>Beklenen</summary>

İki `uname -r` aynıdır, çekirdek ortaktır. İçeride adın `root` olur ve yalnız `sh` ile `ps` görünür, `sh` 1 numaradır. Bu `root` dışarıda hâlâ senin sıradan hesabındır. Farklıysa: "Operation not permitted" iletisi, dağıtımın bu özelliği sıradan kullanıcıya kapattığını söyler.

</details>

**cgroup.** `systemd-run` komutu yeni bir cgroup içinde başlatır, `--slice` ona ad verir. 100 MB sınırı olan süreç 300 MB tutmaya çalışıyor. Ne olur?

```bash
systemd-run --user --scope -q --slice="ders44$$.slice" \
    -p MemoryMax=100M -p MemorySwapMax=0 -p OOMPolicy=continue \
    bash -c 'head -c 300M /dev/zero | tail > /dev/null; echo "Kod: $?"'
```

<details>
<summary>Beklenen</summary>

`Killed` ve `Kod: 137`, yani 128 + 9. Çekirdek sınırı aşan süreci SIGKILL ile öldürür. Kapsayıcı nedensiz kapanıp 137 veriyorsa ilk şüphelin bellek sınırı olsun. Farklıysa: `Kod: 0` sınırın uygulanmadığını, "Failed to connect" iletisi kullanıcı oturumunda systemd çalışmadığını söyler.

</details>

Ortak çekirdeğin iki sonucu var. Linux kapsayıcısı Linux çekirdeği ister, Windows'ta bu çekirdeği WSL sağlar. Yalıtım da sanal makineden zayıftır: çekirdekteki bir açık herkesi etkiler. Güvenmediğin programı çalıştırmak için kapsayıcıya tek başına güvenme.

## Dört sözcük

| Terim | Anlamı | Silinirse |
| :--- | :--- | :--- |
| İmaj (image) | Salt okunur kalıp: `ubuntu:24.04` | Yeniden indirilir |
| Katman (layer) | İmajın her yapım adımının dosya farkı, imajlar arasında paylaşılır | İmajla gider |
| Kapsayıcı (container) | İmajdan başlatılan örnek, üstünde yazılabilir ince bir katman vardır | İçine yazdıkların **gider** |
| Birim (volume) | Kapsayıcıdan bağımsız yaşayan veri alanı | Veri gider, geri gelmez |

## Kurulum seçenekleri

- **Docker Desktop (Windows):** Belgesine göre kişisel kullanım, eğitim, ticari olmayan açık kaynak ve küçük şirket (250'den az çalışan **ve** yıllık 10 milyon dolardan az gelir) için ücretsizdir. Diğerleri ücretli abonelik ister. İş bilgisayarında önce bunu sor.
- **Docker Engine (Linux, WSL):** Açık kaynaktır. [Belgedeki](https://docs.docker.com/engine/install/ubuntu/) apt adımlarıyla kurulur.
- **Podman:** Arka plan servisi olmadan çalışan, komutları Docker'a çok benzeyen açık kaynak seçenektir. Yeni WSL sürümlerinde (2.9.3 ve sonrası) benzer komutları olan `wslc` de yerleşik gelir.

```powershell
# Sistemi değiştirir
winget install --id Docker.DockerDesktop -e
```

Geri alma: `winget uninstall --id Docker.DockerDesktop -e`. İmajlar ve birimler de gider, önce verini al.

> [!WARNING]
> Linux'ta `docker` grubuna eklenen kullanıcı `sudo` yazmadan **root yetkisi** kazanır. Ana diski bir kapsayıcıya bağlayıp her dosyayı değiştirebilir. Gruba yalnız zaten yönetici olan hesabı ekle.

## Temel kullanım

`docker` komutları üç kabukta aynıdır. İlk `run` imajı indirir.

```bash
# Sistemi değiştirir
docker run --rm -it ubuntu:24.04 bash
```

`-it` klavyeni içeri bağlar, `--rm` çıkınca kapsayıcıyı siler. İçeride `whoami`, `ls /home`, `jq --version` dene, `exit` ile çık. Aynı komutu yeniden çalıştırırsan az önce oluşturduğun dosya yoktur. İmajı silmek için: `docker image rm ubuntu:24.04`.

Arka planda çalışan bir web sunucusu için sıra budur:

```bash
# Sistemi değiştirir
docker run -d --rm --name web --memory 256m --cpus 1 -p 127.0.0.1:8080:80 nginx
docker ps
sleep 1
curl -sI http://127.0.0.1:8080
docker logs --tail 5 web
docker exec web nginx -v
docker stop web
```

PowerShell 5.1'de `curl` yerine `curl.exe` yaz. Etkileşimli kabuğa girmek için `docker exec -it web sh` kullanıp `exit` ile çıkabilirsin. İmajı silmek için: `docker image rm nginx`.

| Parça | Ne yapar, neden? |
| :--- | :--- |
| `-p 127.0.0.1:8080:80` | Makinedeki 8080'i içerideki 80'e bağlar. Adres yazmazsan port **bütün ağa** açılır, Linux'ta Docker `ufw` kurallarını da aşar. |
| `--memory 256m` | Bellek üst sınırı. Sınır yazmazsan kapsayıcı makinenin tamamını kullanabilir. |
| `--cpus 1` | En çok bir çekirdeklik süre |
| `docker logs` | Ana sürecin standart çıktı ve hatası. Dosyaya yazılan günlük burada görünmez. |
| `docker exec` | Çalışan kapsayıcıda ek komut |
| `docker stop` | SIGTERM gönderir, 10 saniye bekler, sonra öldürür |

İçeride `nproc` ve `free` makinenin tamamını gösterir, sınırı göstermez. Gerçek sınır `/sys/fs/cgroup/memory.max` ve `cpu.max` dosyalarındadır. Anlık kullanım: `docker stats --no-stream`.

## Betiğini temiz ortamda sına

Klasörünü **salt okunur** bağla. Sonuna `:ro` eklemezsen içerideki `rm` senin gerçek dosyanı siler.

| CMD | PowerShell | Bash |
| :--- | :--- | :--- |
| `-v "%cd%:/is:ro"` | `-v "${PWD}:/is:ro"` | `-v "$PWD:/is:ro"` |

```bash
# Sistemi değiştirir
d=$(mktemp -d) && cd "$d"
echo 'echo "{\"ad\":\"ali\"}" | jq -r .ad' > betik.sh
docker run --rm --network none -v "$PWD:/is:ro" -w /is ubuntu:24.04 bash betik.sh
echo "Kod: $?"
cd / && rm -r -- "$d"
```

`jq: command not found` ve `Kod: 127` görmelisin. Gizli bağımlılık bulundu. Kapsayıcının çıkış kodu dışarı aynen gelir, bu yüzden CI'da da işe yarar. `--network none` ağı keser: betiğin haber vermeden bir yere bağlanıyorsa burada kırılır.

### Dockerfile

Aynı ortamı her seferinde kurmak için tarifini yaz:

```dockerfile
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends jq && rm -rf /var/lib/apt/lists/*
RUN useradd --create-home --uid 10001 calisan
WORKDIR /is
COPY --chmod=755 betik.sh .
USER calisan
ENTRYPOINT ["bash", "/is/betik.sh"]
```

`docker build -t betigim .` ile kurulur, `docker run --rm betigim` ile çalışır.

- **Sıra önemlidir.** Bir satır değişince ondan sonrakiler yeniden yapılır. Az değişen üste, betiğin alta.
- **`USER` satırı** olmazsa program içeride root çalışır. Hatalı bir bağlamada bu, makinedeki dosyalara root erişimi demektir.
- **Etiket sabit değildir.** `ubuntu:24.04` yarın başka içeriği gösterebilir. Birebir aynı imaj için `ubuntu@sha256:...` özetiyle sabitle ve düzenli güncelle.
- **Sırrı `COPY` ya da `ENV` ile koyma.** Sonraki satırda silsen de eski katmanda kalır. `.dockerignore` içine `.git` ve `.env` yaz.

## WSL'in kendisini sınırlama

Bütün WSL 2 dağıtımları tek bir hafif sanal makineyi paylaşır. Belgeye göre varsayılan bellek sınırı makinenin yarısıdır. Windows yavaşlıyorsa sınırı `.wslconfig` ile düşür. Önce `wsl -e free -h` ve `wsl -e nproc` ile bugünkü durumu gör.

```powershell
# Sistemi değiştirir
$dosya = Join-Path $env:USERPROFILE '.wslconfig'
if (Test-Path -LiteralPath $dosya) { throw "$dosya zaten var. Kopyasını al, elle düzenle." }
"[wsl2]`nmemory=4GB`nprocessors=4" | Set-Content -LiteralPath $dosya -Encoding Ascii
```

Ayar WSL tamamen kapanınca geçerli olur: `wsl --shutdown`. Bu komut **bütün** dağıtımları, içlerindeki kaydedilmemiş işleri ve WSL kullanan Docker Desktop'ı kapatır. Sonra iki ölçümü yinele.

Geri alma: Dosyayı bu blok oluşturduysa sil, `wsl --shutdown` ile yeniden başlat. Senin eski dosyansa yalnız eklediğin satırları çıkar.

## Hız kazandıran kullanım

- `docker system df` imaj, kapsayıcı ve birimlerin diskte tuttuğu yeri gösterir.
- `docker inspect -f '{{.State.OOMKilled}}' ad` kapsayıcının bellekten mi öldüğünü söyler. `--rm` ile başlatılan silindiği için sorulamaz.
- `docker run --rm --user "$(id -u):$(id -g)" ...` Linux'ta çıktı dosyalarının root'a ait olmasını önler.

## Sık karşılaşılan sorunlar

- **Disk doldu:** Önce `docker system df`. `docker system prune` durmuş kapsayıcıları, kullanılmayan ağları, etiketsiz imajları ve yapım önbelleğini siler. `-a --volumes` eklemek kullanılmayan bütün imajları ve adsız birimleri de götürür, geri alınmaz. Listeyi okumadan onaylama.
- **`Cannot connect to the Docker daemon`:** Windows'ta Docker Desktop açık değil, Linux'ta `systemctl status docker` ile bak.
- **Kapsayıcı hemen kapanıyor:** Ana süreç bitince kapsayıcı da biter. `docker ps -a` ve `docker logs ad` ile nedenini oku.
- **Git Bash'te `-w /is` Windows yoluna dönüşüyor:** Komutun başına `MSYS_NO_PATHCONV=1` ekle.

## Kendini dene

1. `systemd-run` örneğinde `MemoryMax` değerini 400M yap. Kod ne oldu, neden?
2. Bir arkadaşın `-p 5432:5432` ile veritabanı açmış. Kim bağlanabilir? Komutu düzelt.
3. Dockerfile'da `COPY` satırını `RUN apt-get` satırının üstüne alırsan her betik değişikliğinde ne yinelenir?

## Betik görevin

- **Görev:** Bir betiği tek kullanımlık temiz kapsayıcıda sına.
- **Dosya:** `scripts/system/clean-room-test.ps1` ve `.sh`
- **Gereksinimler:** Betik yolu ve imaj adı dışarıdan verilir. Klasör salt okunur bağlanır, ağ kapalıdır, bellek, işlemci ve süre sınırlıdır, içeride root kullanılmaz. Ağ yalnız açık bir seçenekle açılır. Prova modu çalışacak `docker` komutunu yazar.
- **Bitti sayılması için:**
  1. Eksik araç kullanan betikte 127 kodu dışarı aynen geliyor.
  2. Kaynak klasörü değiştirmeye çalışan betik başarısız oluyor, dosyaların değişmiyor.
  3. Sonsuz döngüye giren betik süre dolunca durduruluyor, `docker ps -a` listesinde kalıntı yok.
  4. Docker yoksa ya da kapalıysa bunu betiğin hatasından ayrı bir kodla bildiriyor.

<details>
<summary>İpuçları</summary>

- Sıra: girdiyi denetle, `docker version` ile servisi yokla, argümanları dizide topla, provaysa yaz, değilse çalıştır, kodu sakla, temizle.
- Kapsayıcıya benzersiz bir `--name` ver. Süre dolunca adıyla durdurursun, Bash'te `trap`, PowerShell'de `finally` içinde.
- Bak: `--user`, `--read-only`, `--tmpfs`, `--pids-limit`, `--cap-drop`, `timeout`.

</details>

---

- **Önceki:** [Yerel yapay zekâ](43-yerel-yapay-zeka.md)
- **Sonraki:** [Tırnak, kaçış ve genişletme](../6-production/45-tirnak-genisletme.md)
- **Hızlı rehber:** [Donanım](../../reference/hardware.md) · [Terimler](../../reference/terms.md)
- **Tüm konular:** [Harita](../../MAP.md)
