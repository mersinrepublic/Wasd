// BluetoothHIDBackend.h
//
// DURUST DURUM: iOS, bir uygulama/tweak sureci icinden Bluetooth HID
// klavye "taklit etmeyi" (host olarak yeni bir HID cihaz gorunmeyi)
// saglayan kamuya acik bir API sunmaz. Bu sinif bu yuzden bilerek
// her zaman "kullanilabilir degil" raporlar ve gercek tus gondermez;
// sahte davranis uretmez.
//
// Desteklenen gercek yol: kullanicinin gercek bir Bluetooth klavyesini
// iPhone'a baglamasi (iOS bunu dogrudan destekler). Bu tweak'in
// gorevi o durumda overlay'i kapatmaktir; klavye zaten calisir.
//
// Gelecekte harici bir HID emulator donanimi (kendi Bluetooth
// cevresel cihazini iceren bir dongle vb.) entegre edilirse, bu
// sinifin -sendKeyDown:/-sendKeyUp: metotlari o donanima kopru
// kuracak sekilde doldurulur ve -isAvailable donanim probuna baglanir.

#import "InputBackend.h"

@interface BluetoothHIDBackend : NSObject <VeloInputBackend>

/// Kullaniciya gosterilecek kurulum aciklamasi.
+ (NSString *)setupInstructions;

@end
