## Özet

Bu PR neyi değiştiriyor ve hangi sorunu çözüyor?

- İlgili Issue / Discussion: #

## Değişiklik Türü

- [ ] Yeni betik (`scripts/<konu>/`)
- [ ] Betik hata düzeltmesi veya iyileştirme
- [ ] Ders / hızlı rehber güncellemesi
- [ ] CI / test / dokümantasyon iyileştirmesi

## Doğrulama ve Kalite Kontrol Listesi

- [ ] `python .github/check_links.py` temiz geçti
- [ ] `python .github/check_lessons.py` temiz geçti
- [ ] `python -m unittest discover -s tests -v` temiz geçti
- [ ] Komutlar gerçek terminalde çalıştırılarak denendi ve ilgili derslerin `guncelleme` tarihi yenilendi
- [ ] Yeni/güncellenen sayfalar `MAP.md` ve ilgili `reference/` / `lessons/` sayfalarıyla çift yönlü bağlandı
- [ ] `.ps1` dosyaları ASCII ve BOM'suz; `.sh` dosyaları LF ve `100755` çalıştırma izinli
- [ ] Sistemi değiştiren betiklerde prova modu (`-DryRun` / `--dry-run`) ve onay var; depoda sır/kişisel veri yok

## Test Kanıtı

Çalıştırdığın komutları ve kısa sonuçlarını buraya yapıştır:

```text
```
