# Test Raporu — VELO WASD (yerel dogrulama)

Tarih: 2026-12-19 · Ortam: Windows (gelistirme makinesi), Python 3.14.
**Bu ortamda macOS / Xcode / Theos olmadigi icin gercek derleme ve
cihaz testi yapilamadi.** Asagidaki sonuclar yalnizca yerel statik
dogrulama sonucudur; karistirilmamalidir.

## Yapilanlar ve sonuclar

| Kontrol | Yontem | Sonuc |
|---|---|---|
| Dosya envanteri (istenen tum dosyalar) | `tools/validate_project.py` | 31 zorunlu dosya mevcut (bu rapor dahil toplam 35 dosya) |
| Plist gecerliligi (5 dosya) | `plistlib.load` | Gecti: `control.plist`, `VeloWASD.plist`, `preferences/Root.plist`, `preferences/Info.plist`, PreferenceLoader girisi |
| `control.plist` icerigi | Package/Architecture/Version esitlikleri | `com.velo.wasd` / `iphoneos-arm64` / `1.0.0` |
| GitHub Actions workflow YAML | PyYAML `safe_load` | Gecti (`jobs.build` mevcut; `on`→True PyYAML davranisi, GitHub'da sorunsuz) |
| Makefile girinti/tab | satir taramasi | Tarif satiri yok (Theos saglar); sorun bulunamadi |
| ObjC kaynak dengesi | parantez/@end kaba taramasi | FAIL yok; 2 WARN string-ici parantez sayimindan (kod hatasi degil) |
| Durustluk taramasi | yasakli kesin iddialar (`...calisiyor` kalibinda) | Bulunamadi |

Calistirma: `python tools/validate_project.py` → `FAILURES: 0`.

## Yapilamayanlar (acikca)

- **Theos derlemesi:** Windows'ta derlenemez. Ilk kanit GitHub
  Actions kosusudur; basarisizlikta `build.log` artefakti hatayi
  ve satiri gosterir. Beklenebilecek ilk hata adaylari (spekulasyon
  degil, risk listesi): SDK secimi, `sdks` deposu yapisi, brew'de
  `ldid` bulunamamasi (workflow bunu loglayip devam edecek sekilde
  ayarlandi), GCVirtualController dinamik cagrilarinin SDK'ya gore
  farkliligi (kod bunu `@try` + durum metniyle ele alir).
- **DEB paketi:** Henuz uretilmedi. CI basarili kosusunda artefakt
  olarak cikar; `dpkg-deb --info/--contents` ciktisi loglanir.
- **Cihaz testi (iPhone 11 / iOS 27.2.1):** Yapilmadi.
  `docs/COMPATIBILITY.md`'deki 8 soruluk matris ve test protokolu
  gecerlidir; jailbreak ortami dogrulanmadan test edilemez.

## Sonraki adimlar (sirasiyla)

1. Dosyalari `mersinrepublic/Wasd` deposuna gonderin.
2. Actions'ta **Build VELO WASD** kosusunu inceleyin; hata varsa
   gunlugu buraya yapistirin, kod hatasi duzeltilip yeniden kosulur.
3. DEB + SHA256 dogrulamasi sonrasi cihazda test protokolunu uygulayin
   (once GameController destekleyen oyun, sonra Roblox ayri ayri).
4. Test sonuclarini bu raporun "cihaz testi" bolumuna isleyin.
