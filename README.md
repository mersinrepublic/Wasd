# VELO WASD

iPhone ekranina sanal WASD oyun kontrol paneli ekleyen, **rootless**
jailbreak tweaki. Tuslari: **W A S D · SPACE · SHIFT · E · F**
(ayni anda birden cok tusa basilabilir; parmak kalkinca tus birakilir).

> **Durustluk notu (once bunu okuyun):** Bu depo gelistirme ortaminda
> (Windows) derlenemez; derleme macOS + Theos ister ve GitHub Actions'ta
> yapilir. Hicbir ozellik "cihazda dogrulandi" diye isaretlenmedi —
> asagidaki tablo gercegi oldugu gibi ayirir. Ozellikle:
> **UIKit dokunmasi gercek donanim klavye girdisi degildir** ve
> Roblox'un sentetik girdiyi kabul edip etmeyecegi **henuz test edilmedi**.

## Ozellik durumu (dogru tablo)

| Ozellik | Kod | Derleme | Cihazda test |
|---|---|---|---|
| Overlay penceresi, tuslar, coklu dokunma, surukleme, edit modu | Var (`control/VeloOverlay.m`) | GitHub Actions (ilk kosu bekleniyor) | **Hayir** |
| Gamepad backend'i (`GCVirtualController`, kamuya acik iOS 14+ API) | Var (`KeyboardEventBackend.m`) | Ayni | **Hayir** — GameController kullanan oyunda calismasi beklenir, Roblox'ta **bilinmiyor** |
| HID backend'i (`IOHIDEventSystem`, ozel API probu) | Var, sembol yoksa kendini kapatir | Ayni | **Hayir** — uygulama surecinden gonderilen HID olayinin BackBoard tarafindan dusurulmesi muhtemeldir |
| Bluetooth HID backend'i | Sinif var, **bilerek kullanilamaz** raporlar | Ayni | iOS surec icinden BT klavye taklidi API'si sunmaz; gercek BT klavye baglayin |
| Uygulama ici ayarlar paneli (backend durumu, tuslar, profiller, JSON aktarim) | Var (`VeloSettingsViewController.m`) | Ayni | **Hayir** |
| PreferenceLoader paneli (Ayarlar > VELO WASD) | Var (`preferences/`) | Ayni | **Hayir** |
| Profil: genel / Roblox (otomatik) / ozel, konumlar kalici | Var (`VeloPrefs`, CFPreferences `com.velo.wasd`) | Ayni | **Hayir** |
| DEB paketi (rootless, arm64) | Yapilandirildi; Actions artefakt uretecek | CI'da uretilecek | Artefakt henuz yok |

## Hizli baslangic

### Derleme (bulut, tercihen)

1. Bu dosyalar GitHub deposuna gonderilir (`mersinrepublic/Wasd`).
2. **Actions > Build VELO WASD > Run workflow** — manuel tetikleme de vardir.
3. Kosu sonunda **Artefakt** bolumunden `velo-wasd-<sha>` indirilir:
   DEB + `SHA256SUMS.txt` + `build.log`.

Yerelde (macOS/Linux + Theos):

```bash
make clean
make package FINALPACKAGE=1   # THEOS_PACKAGE_SCHEME=rootless varsayilan
ls packages/
shasum -a 256 packages/*.deb
```

Rootful varyant yalnizca dogru bagimliliklarla: CI'da `package_scheme=rootful`
secilirse. Elle: `make package THEOS_PACKAGE_SCHEME=rootful`.

### Kurulum / kaldirma

Bkz. **[docs/INSTALL.md](docs/INSTALL.md)** (guvenli kaldirma ve safe-mode
senaryolari dahil). Uyumluluk icin **[docs/COMPATIBILITY.md](docs/COMPATIBILITY.md)**.

## Kullanim

- VELO tutamaci (sol ust) dokununca ayarlar acilir.
- Tusu **0.45 sn basili tutup surukleyin** veya tutamaci uzun basilarak
  **duzen modu** acin; konumlar aktif profile kaydedilir.
- Roblox uygulamasinda profil otomatik `roblox` olur (bundle id / executable
  adi `Roblox` algilanir); diger uygulamalarda secili profil kullanilir.
- Ayarlar paneli **Durum** bolumunde backend'in gercek prob sonucunu gorursunuz.
  `PROB GECTI` ifadesi *girdinin oyunda kabul edildigi* anlamina gelmez.

## Mimari

```
control/
  Tweak.xm                     %ctor; com.apple.* haric uygulamalara, enabled ise
  VeloOverlay.{h,m}            overlay penceresi, tuslar, surukleme/edit, VELO tutamaci
  VeloSettingsViewController.* uygulama ici ayarlar paneli
  VeloKeyEngine.{h,m}          basili tus durumu + backend secimi
  InputBackend.h               VeloInputBackend protokolü + HID usage'lari
  KeyboardEventBackend.*       GC (kamuya acik) + HID probu (ozel, dogrulanmadi)
  BluetoothHIDBackend.*        bilerek kullanilamaz (bkz. sinif yorumu)
  UnsupportedBackend.*         hicbir yol yoksa; no-op + acik hata
  VeloPrefs.{h,m}              CFPreferences com.velo.wasd, profiller, JSON aktarim
preferences/                   PreferenceLoader BUNDLE (UIKit only; PSListController
                               calisma aninda Settings surecinde cozulur)
layout/Library/PreferenceLoader/Preferences/VeloWASDPrefs.plist
Resources/                     ileride ikon icin; Info.plist Theos tarafindan uretilir
VeloWASD.plist                 tweak filter (com.apple.UIKit)
control.plist                  paket bilgisi (Theos control.plist formati)
Makefile                       TARGET iphone:clang:latest:14.0, scheme=rootless
.github/workflows/build.yml    macOS runner, Theos+SDK, DEB + SHA256 + gunluk artefakt
```

Istenen klasor yapisindan bilincli sapmalar (Theos dogrulugu icin):
`control.plist` kok dizindedir (Theos bunu bekler), tweak filter'i
kokte `VeloWASD.plist`'tir, ayarlar hem uygulama ici panel **ve**
PreferenceLoader bundle'i olarak vardir; `layout/Info.plist` yerine
dogru PreferenceLoader yolu kullanildi (kok dizine `Info.plist` kurmak
zararli olurdu).

## Guvenlik

- Ag baglantisi, veri toplama, uzaktan kod calistirma **yok**.
- Oyun koduna/belligine mudahale **yok**; `%hook` kullanilmaz.
- Sistem uygulamalarina enjekte olunmaz; `veloEnabled=NO` ise hic kurulmaz.
- Kaldirma guvenlidir: DEB'i kaldirip respring yeterli (INSTALL.md).

## Lisans

MIT — bkz. [LICENSE](LICENSE).
