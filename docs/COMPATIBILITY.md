# Uyumluluk Raporu — VELO WASD

Tarih: 2026-12-19 (gelistirme ortaminin tarihi) · Hedef: iPhone 11
(`iPhone12,1`, A13 Bionic, ARM64) · Hedef iOS surumu: **27.2.1**
· Paketleme: rootless

> Bu rapor "var gibi gosterme" gayreti tasimaz. Her soru icin kanit
> durumu: **Dogrulandi** / **Kod hazir, dogrulanmadi** / **Bilinmiyor**.

## 1. Bu kombinasyon icin uyumlu jailbreak var mi?

- **Dogrulandi:** Hayir — bu ortamda yapilan web aramalari sonuc
  veremedi (arama servisi hata dondu) ve kamuya acik, A13 uzerinde
  calisan **iOS 26/27 surumu rootless jailbreak icin dogrulanabilir
  bir kaynak bulunamadi**.
- Bilinen cerceve (genel bilgi): palera1n checkm8 tabanlidir ve A11
  ve altini hedefler; A13'u kapsamaz. Dopamine gibi rootless araclar
  bilinen surumlerde iOS 15–16 (bazi surumlerde 17) hattindadir;
  2026 guncellemesi bu raporda **dogrulanamadi**.
- **Sonuc: `Bilinmiyor / muhtemelen yok`.** Cihazinizda gercekten
  calisan bir jailbreak (arac adi + surum) varsa raporda adini
  belirterek ilerleyin; aksi halde tweak kurulamaz — bu, tweak'in
  hatasi degil ortam eksikligidir. Gelistirme/derleme yine de
  bagimsiz surer (CI calisir), cihaz testi jailbreak olan bir
  ortamda yapilmalidir.

## 2. Theos bu surum icin derleme yapabiliyor mu?

- **Kod hazir, dogrulanmadi:** Tweak'in deployment hedefi **iOS 14.0**'dir;
  calismak icin iOS 27 SDK'si **gerekmez** (binary iOS 14+ her cihaza
  kurulabilir). GitHub Actions macOS runner'da `theos/theos` +
  `theos/sdks` klonlanir ve en guncel SDK ile `make package` kosulur.
  Ilk CI kosusunun sonucu bu maddenin kanitidir; basarisizsa
  `build.log` artefakti hatayi acikca yazar (hata gizlenmez).

## 3. Kullanilabilir iOS SDK mevcut mu?

- **Kod hazir:** CI, `theos/sdks` deposundaki SDK'larla derler.
  iOS 27'ye ozel API kullanilmaz (en yeni API: `UIWindow(windowScene:)`
  iOS 13, `GCVirtualController` iOS 14, sheet sunumu UIkit tabanli).
  iOS 27'de bu API'lerde davranis degisikligi olup olmadigi
  **cihazda test edilmedi**.

## 4. Rootless paket yapisi dogru mu?

- **Kod hazir, dogrulanmadi:** `THEOS_PACKAGE_SCHEME=rootless`,
  Mimari `iphoneos-arm64`, bagimlilik `mobilesubstrate`
  (ElleKit bunu virtual olarak saglar) + `firmware (>= 14.0)`.
  CI, DEB icerigini `dpkg-deb --contents` ile loglar; hata olursa
  kosu kirmizi biter.
- A13 cihazlarda arm64 dilimi arm64e donanimda da calisir
  (rootless dagitimlarda yaygin pratik budur); arm64e varyanti
  istenirse ayrica uretilmelidir.

## 5. Tweak enjeksiyonu destekleniyor mu?

- **Koda gore evet, cihaza gore bilinmiyor:** Filtre
  `Bundles = (com.apple.UIKit)`; `com.apple.*` uygulamalar ctor'da
  atlanir. Enjeksiyon yalnizca rootless jailbreak ortaminda
  (ElleKit/Substrate) olur; jailbreak yoksa hicbir sey yuklenmez.

## 6. UIKit kontrol arayuzu aciliyor mu?

- **Kod hazir, dogrulanmadi:** Overlay, on plandaki
  `UIWindowScene`'e bagli `UIWindowLevelAlert` seviyesinde ayri
  bir pencere kullanir, `makeKeyWindow` yapmaz (ayarlar acilinca
  gecici yapar). Kok gorunumun `hitTest`'i kendini gecirir; yalnizca
  tuslar/tutamac dokunma alir. Ilk cihaza kurulumda bu sahne
  baglantisinin gercek davranisi gorulmelidir (bkz. test protokolu).

## 7. Girdi motoru gercek klavye girdisi gonderebiliyor mu?

Uc ayri katman, uc ayri gercek durumu vardir:

1. **GameController (`GCVirtualController`)** — kamuya acik gercek
   yoldur. WASD→DPad, SPACE→ButtonA, SHIFT→LeftShoulder,
   E→ButtonX, F→ButtonY. GameController kullanan oyunlar bunu gercek
   girdi gibi okur. **Roblox'un bunu kabul edip etmedigi bilinmiyor.**
2. **HID (`IOHIDEventSystem`)** — ozel API; semboller cozulemzse
   backend kendini kapatir. Cozulurse bile BackBoardServices'in
   uygulama surecinden gelen olayi sessizce dusurmesi muhtemeldir.
   Teslimat **dogrulanamaz**; bu yuzden durum metni "prob gecti"
   der, "calisiyor" demez.
3. **Bluetooth HID** — iOS surec icinden BT klavye taklidi sunmaz.
   Backend bilerek kullanilamaz raporlar; gercek cozum fiziksel
   Bluetooth klavye baglamaktir.

**UIKit dokunmasi donanim klavyesi degildir.** Bu projede sahte
dokunma olayi olusturup "klavye girdisi gonderildi" denmez.

## 8. Roblox bu girdileri kabul ediyor mu?

- **Bilinmiyor — varsayilmiyor.** Roblox iOS istemcisinin
  `GCVirtualController`'i okuduguna dair dogrulanmis bilgi yoktur;
  mobil Roblox oncelikle dokunma denetimi kullanir. Bu sorunun
  cevabi yalnizca cihazda verilebilir (asagidaki protokol).

## Cihaz test protokolu (jailbreak'li ortamda sirayla)

1. DEB'i kurun, uygulamayi yeniden baslatin, VELO tutamacinin
   gorundugunu dogrulayin. Gorunmuyorsa: journal/gunlukte
   `[VELO WASD] UIWindowScene henuz bulunamadi` var mi bakin.
2. Ayarlar > Durum: backend adini ve prob sonucunu not edin.
3. **Once GameController destekleyen baska bir oyun/uygulamayla**
   capraz test: W basili iken DPad-up hissediliyor mu, SPACE
   ButtonA mi? Olcum: oyunun kendi gamepad test ekrani.
4. Sifirlanmis F5 senaryosu: Roblox'ta arabaya binip W'ye basin.
   - Araba hareket ediyorsa: GC yolu Roblox'ta da calisir (kanit).
   - Hareket yoksa: backend probu gecse bile Roblox kabul etmiyor
     demektir; bu sonuc rapora islenir, "calisiyor" denmez.
5. HID modu: ayni testi HID ile tekrarlayin; sonuc yine ayrica
   kaydedilir (iki backend'in sonucu birbirine karistirilmaz).
6. Coklu dokunma: W+D ayni anda basili tutun, birini birakip
   digerini tutmaya devam edin; birakilanin `sendKeyUp`'i
   cagirdigini gunlukten dogrulayin.
7. Surukleme: long-press surukleme sonrasi konumu kaydedip
   uygulamayi kapatin/acın; konum korunuyorsa kalicilik dogrulanmistir.
8. Kaldirma senaryosu: DEB'i kaldirin, respring yapin; kalinti
   pencere/tus olmadigini dogrulayin (ayrica INSTALL.md).

## Bilinen sinirlar

- iOS 27.2.1 + A13 rootless jailbreak **bulunamadigi/doğrulanamadığı**
  surece bu tweak o cihaza kurulamaz; urun "o kombinasyonda calisir"
  diye tantilmamalidir.
- Roblox uyumu bilinmiyor; ilk hedef "GC destekleyen oyunlarda
  calisan panel", Roblox iddiasi kanit sonrasi eklenir.
- PreferenceLoader panelindeki degisiklikler on plana gelince /
  uygulama yeniden baslatilinca etkili olur (Darwin bildirimi de
  gonderilir; kesin garanti cihaz testidir).
