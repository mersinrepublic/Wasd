# Kurulum ve Kaldirma — VELO WASD

## Onkosullar

- Jailbreak'li iPhone (detayi `docs/COMPATIBILITY.md` — iPhone 11 /
  iOS 27.2.1 kombinasyonu icin **dogrulanmis kamuya acik rootless
  jailbreak bulunamadi**; once ortam dogrulanir, sonra kurulur).
- Rootless ortam + ElleKit (tipik kurulum: Dopamine + Sileo) veya
  buna esdeger rootless destekleyen bir ortam.
- iOS 14 veya uzeri.

## A) GitHub Actions artefaktindan kurulum (oneri)

1. Depoda **Actions > Build VELO WASD > (son basarili kosu) >
   Artifacts** altindan `velo-wasd-<sha>` indirilir. Icerik:
   `.deb`, `SHA256SUMS.txt`, `build.log`.
2. SHA256 dogrulayin (macOS/Windows/Linux'ta `shasum -a 256` veya
   esdegeri); uyumsuzsa kurmayin.
3. DEB'i cihazda Sileo ile acin (veya `dpkg`-uyumlu paket yoneticisiyle
   /var/jb ortaminda kurun), **Kur** deyin.
4. Respring yapin ya da hedef uygulamayi tamamen kapatip acin.
5. Uygulamada VELO tutamaci gorunmeli. Durum icin tutamaca dokunun:
   **VELO WASD > Durum** backend prob sonucunu gosterir.

## B) Yerel derleme (macOS + Theos)

```bash
git clone https://github.com/theos/theos.git $THEOS
git clone --recursive $THEOS/vendor/libiphone   # gerekirse Theos belgelerine bakin
# SDK: https://github.com/theos/sdks  -> $THEOS/sdks altina klonlayin
brew install dpkg ldid
export THEOS=$HOME/theos
make clean
make package FINALPACKAGE=1          # varsayilan scheme: rootless
ls packages/
```

Rootful varyant yalnizca ortaminiz rootful ise:
`make package THEOS_PACKAGE_SCHEME=rootful`.

## Ilk kullanim

- **VELO tutamaci:** dokun = ayarlar; **uzun bas (0.5 sn)** = duzen modu ac/kapat.
- **Tus surukleme:** tusu 0.45 sn basili tutup surukleyin (basili tus
  birakilir), ya da duzen modunda dogrudan surukleyin. Konumlar
  aktif profile `com.velo.wasd` CFPreferences alanina kaydedilir.
- **Roblox:** uygulama Roblox ise profil otomatik `roblox`;
  diger uygulamalarda secili profil kullanilir. Genel profile
  donus uygulama kapaninca otomatik degil — panelden profil secimi
  ile olur (kalici secim `veloActiveProfile`).

## Guvenli kaldirma

1. Sileo > Yuklu > **VELO WASD > Kaldir** (veya paket yoneticinizdeki
   esdeger islem).
2. Respring yapin.
3. Kalinti ayari istenmiyor: tercih alanini da sifirlayabilirsiniz
   (Ayarlar > VELO WASD > Varsayilanlara Don — kaldirma oncesi yaparsaniz
   panel daha kolay erisilir).
4. Tweak dosyalarina elle `rm` **yapmayin**; paket yoneticisi
   rootless yollari (`/var/jb/Library/MobileSubstrate/DynamicLibraries/`)
   dogru temizler.

## Cokme / safe-mode senaryolari

- **Uygulama cokerse:** Once DEB'i kaldirip respring yapin ve ayni
  uygulamayi test edin. Sizlanma devam ederse sorun VELO WASD'de
  degildir ya da baska bir tweak'tedir; tek tek devre disi birakin.
- **Safe mode'a duserse (ElleKit):** Bu guvenli modda tweak'ler
  yuklenmez. Kasitli davranistir; cihaz acilista takilmaz. Safe
  mode'dan cikinca VELO WASD tekrar yuklenir. Su gibi bootloop
  riski olan yazimlar (system partition degisikligi, SpringBoard'a
  dokunma) bu projede **yoktur**: tweak system uygulamalarina
  enjekte olmaz ve yalnizca kendi tercih alanini yazar.
- **Bootloop "cihazda kalirsam ne yaparim?"** — Bu paket SpringBoard'a
  dokunmadigi icin bootloop beklenmez. Yine de genel kural: bir
  tweak kurulumu sonrasi cihaz acilmazsa, jailbreak aracinizin
  "tweaksiz mod / safe mode" girisini kullanin ve son kurulan
  DEB'i kaldirin; asagidaki komutlari ezbere uygulamayin,
  once aracinizin belgelerine bakin.

## Bilinen sorunlar

- Backend **PROB GECTI** yazsa bile oyun girdiyi kabul etmeyebilir
  (ayni sorun iki backend icin de olabilir). Cozum icin once
  `docs/COMPATIBILITY.md` test protokolunu izleyin; Roblox ozel
  kabul durumu bilinmiyor.
- PreferenceLoader paneli degisiklikleri bazen uygulama yeniden
  baslatilana kadar gorunmeyebilir; panel uygulama on plana
  gelince tercihleri yeniden okur.
- iOS 27.x'te UIKit davranis degisiklikleri yuzeysel sekilde
  cihaz testinden gecmeden iddia edilemez.
